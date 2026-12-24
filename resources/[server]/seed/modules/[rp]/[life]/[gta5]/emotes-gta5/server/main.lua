--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')
local CFG = m:CFG()

local PROP_GROUP <const> = GetHashKey('propEmotes')
local PROP_SLOTS <const> = { 'netAttachedEntity:0', 'netAttachedEntity:1' }
local PROP_ID_BASE <const> = 0x45000000

local PROP_OPTIONS <const> = {
    { model = 'propModel', bone = 'propBone', placement = 'propPlacement' },
    { model = 'secondPropModel', bone = 'secondPropBone', placement = 'secondPropPlacement' }
}

local currentEmotes = {}

local smoking = {}

local CATEGORIES <const> = { 'Emotes', 'PropEmotes', 'SharedEmotes', 'Dances', 'Poses', 'SmokingEmotes' }

function m.GetEmote(emoteId)
    if type(emoteId) ~= 'string' then
        return nil
    end

    for i = 1, #CATEGORIES do
        local category = CFG[CATEGORIES[i]]
        local emote = type(category) == 'table' and category[emoteId]

        if emote then
            return emote
        end
    end

    return nil
end

m:OnNet('syncEmote', function(playerId, emoteId)
    if emoteId == nil or m.GetEmote(emoteId) then
        currentEmotes[playerId] = emoteId
    end
end)

m:OnNetCb('getTargetPlayerCurrentEmote', function(playerId, reply, targetId)
    reply(currentEmotes[tonumber(targetId) or -1])
end)

local function destroyProps(playerId)
    if not GetPlayerName(playerId) then
        return
    end

    local state = Player(playerId).state

    for i = 1, #PROP_SLOTS do
        if state[PROP_SLOTS[i]] ~= nil then
            state:set(PROP_SLOTS[i], nil, true)
        end
    end
end

m.DestroyProps = destroyProps

m:OnNet('destroyAllProps', function(playerId)
    destroyProps(playerId)
end)

m:OnNet('spawnAnimProps', function(playerId, emoteId)
    local emote = m.GetEmote(emoteId)
    local options = emote and emote.options

    destroyProps(playerId)

    if not options or not options.propModel then
        return
    end

    local state = Player(playerId).state

    for i = 1, #PROP_OPTIONS do
        local keys = PROP_OPTIONS[i]
        local model = options[keys.model]

        if model then
            local offset, rotation = m.GetPropPlacement(options[keys.placement] or {})

            state:set(PROP_SLOTS[i], SEED.PackNetAttachedEntity({
                id = PROP_ID_BASE + playerId * 2 + (i - 1),
                type = 3,
                group = PROP_GROUP,
                model = type(model) == 'string' and GetHashKey(model) or model,
                state = 0,
                attach = {
                    boneTag = options[keys.bone] or 0x49D9,
                    offset = offset,
                    rotation = rotation,
                    rotOrder = 2,
                    detachWhenDead = true
                }
            }), true)
        end
    end
end)

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

function m.StartSmoking(player, smokingId, invItem, keptItemName)
    if not player or not CFG.SmokingEmotes or not CFG.SmokingEmotes[smokingId] or not invItem then
        return
    end

    local playerId = player.source

    if smoking[playerId] then
        return
    end

    local extra = invItem.extra or {}
    local remaining = tonumber(extra.remaining)

    smoking[playerId] = {
        smokingId = smokingId,
        itemName = invItem.name,
        uid = invItem.uid or invItem.uniqueId or invItem.id,
        keptItemName = keptItemName,
        started = false
    }

    m:EmitClient('startSmoking', playerId, smokingId, remaining)

    SetTimeout(10000, function()
        local s = smoking[playerId]

        if s and not s.started then
            smoking[playerId] = nil
        end
    end)
end

m:OnNet('smokingStarted', function(playerId)
    local s = smoking[playerId]
    local player = SEED.GetPlayer(playerId)

    if not s or s.started or not player then
        return
    end

    s.started = true

    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)
    local record = inv and s.uid and S.findRecord(inv, s.uid)

    if record and record.name == s.itemName then
        S.removeAmount(inv, record, 1)
    else
        player:RemoveItem(s.itemName, 1)
    end
end)

m:OnNet('smokingEnded', function(playerId, remaining)
    local s = smoking[playerId]
    local player = SEED.GetPlayer(playerId)

    smoking[playerId] = nil

    if not s or not s.started or not player then
        return
    end

    destroyProps(playerId)

    remaining = tonumber(remaining)

    local emote = CFG.SmokingEmotes[s.smokingId]
    local lifetime = emote and emote.smoking and tonumber(emote.smoking.lifetime) or 0

    if not remaining or remaining <= 0 or not s.keptItemName or not SEED.GetItem(s.keptItemName) then
        return
    end

    if lifetime > 0 then
        remaining = math.min(remaining, lifetime)
    end

    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)

    if inv and S.canHold(inv, s.keptItemName, 1, { remaining = remaining }, nil, nil) then
        S.addItem(inv, s.keptItemName, 1, { remaining = remaining }, nil, nil, nil)
    end
end)

m:OnNet('smokingExhale', function(playerId, variant)
    local s = smoking[playerId]

    if not s or not s.started then
        return
    end

    Player(playerId).state:set(m.SMOKE_EXHALE_STATE, { id = s.smokingId, variant = math.tointeger(tonumber(variant)) or 1, at = GetGameTimer() }, true)
end)

m:OnNet('setVehicleBlacklisted', function(playerId, emoteId, blacklisted)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:IsOwner() or not m.GetEmote(emoteId) then
        return
    end

    m.VehicleBlacklist[emoteId] = blacklisted and true or nil

    SaveResourceFile(CURRENT_RESOURCE, m.GetVehicleBlacklistFilePath(), json.encode(m.GetVehicleBlacklistIds(), { indent = true }), -1)

    m:EmitClient('setVehicleBlacklisted', -1, emoteId, blacklisted and true or nil)
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    currentEmotes[playerId] = nil
    smoking[playerId] = nil
end)

m:OnStart(function()
    IO.Debug('emotes-gta5: server ready')
end)
