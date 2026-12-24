--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('megaphone-gta5')

local CFG = m:CFG()

local PROP_STATE_KEY <const> = 'netAttachedEntity:4'
local PROP_ID_BASE <const> = 0x4D000000
local PROP_GROUP <const> = GetHashKey('megaphoneProp')

local active = {}

local function voice()
    return Modules.Get('voice')
end

local function stop(playerId)
    if not active[playerId] then
        return
    end

    active[playerId] = nil

    local v = voice()

    if v and v.SetMegaphone then
        v.SetMegaphone(playerId, false)
    end

    if GetPlayerName(playerId) then
        Player(playerId).state:set(PROP_STATE_KEY, nil, true)
        m:EmitClient('setActive', playerId, false)
    end
end

local function start(playerId)
    if active[playerId] then
        return stop(playerId)
    end

    active[playerId] = true

    Player(playerId).state:set(PROP_STATE_KEY, SEED.PackNetAttachedEntity({
        id = PROP_ID_BASE + playerId,
        type = 3,
        group = PROP_GROUP,
        model = CFG.Prop.model,
        state = 0,
        attach = {
            boneTag = CFG.Prop.boneTag,
            offset = CFG.Prop.offset,
            rotation = CFG.Prop.rotation,
            detachWhenDead = true,
            rotOrder = CFG.Prop.rotOrder,
        },
    }), true)

    local v = voice()

    if v and v.SetMegaphone then
        v.SetMegaphone(playerId, true)
    end

    m:EmitClient('setActive', playerId, true)
end

m:OnStart(function()
    local item = SEED.GetItem(CFG.Item)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(CFG.Item, i18n('megaphone'), {
            category = 'tool',
            icon = 'megaphone',
            weight = 0.8,
        })
    end

    if item and item.Action then
        item:Action('use', i18n('use'), nil, function(player)
            if player and player.source then
                start(player.source)
            end
        end)
    end
end)

m:OnNet('stop', function(playerId)
    stop(playerId)
end)

SEED.On('player:itemRemoved', function(player, name)
    if name == CFG.Item and player and active[player.source] and not player:HasItem(CFG.Item) then
        stop(player.source)
    end
end)

SEED.On('player:characterUnloaded', function(player)
    if player then
        stop(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    active[source] = nil
end)
