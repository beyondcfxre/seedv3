--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('radio-gta5')

local TABLE <const> = 'radio_frequencies'

local PROP_SLOT <const> = 'netAttachedEntity:0'
local PROP_ID_BASE <const> = 0x52000000
local PROP_GROUP <const> = GetHashKey('radioInHand')

local frequencies = {}

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

local function voice()
    return Modules.Get('voice')
end

function m.PublishFrequencies()
    GlobalState.RadioPrivateFrequencies = frequencies
end

function m.GetPrivateFrequencies()
    return frequencies
end

function m.SaveFrequency(frequency, data)
    frequencies[frequency] = data
    DB.Set(TABLE, data.id, { id = data.id, frequency = frequency, label = data.label, restrictList = data.restrictList, encryption = data.encryption })
    m.PublishFrequencies()
end

function m.DeleteFrequency(frequency)
    local data = frequencies[frequency]

    if not data then
        return false
    end

    frequencies[frequency] = nil
    DB.Delete(TABLE, data.id)
    m.PublishFrequencies()

    return true
end

function m.CanUseFrequency(player, frequency)
    local data = frequencies[frequency]

    if not data then
        return true
    end

    local character = player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        if data.restrictList[entry.id] or data.restrictList[tostring(entry.id)] then
            return true
        end
    end

    return false
end

local function radioRecord(player, uid)
    local S = inventoryInternals()
    local inv = S and S.characterInventory(player)
    local record = inv and type(uid) == 'string' and S.findRecord(inv, uid)

    if record and record.name == 'radio' then
        return record, inv, S
    end

    return nil
end

local function setRadioExtra(inv, S, record, freq, encryption)
    S.syncExtraChanges(inv)
    record.extra = record.extra or {}
    record.extra.freq = freq
    record.extra.encryption = encryption
    S.syncExtraChanges(inv)
    S.save(inv)
end

m:OnNet('joinFrequency', function(playerId, uid, channel)
    local player = SEED.GetPlayer(playerId)
    channel = math.tointeger(tonumber(channel))

    if not player or not channel or channel < 1 or channel > 9999 then
        return
    end

    local record, inv, S = radioRecord(player, uid)

    if not record then
        return
    end

    local frequency = m.FrequencyToString(channel)

    if not m.CanUseFrequency(player, frequency) then
        local v = voice()

        if v and v.RadioLeaveChannel then
            v.RadioLeaveChannel(playerId, true)
        end

        setRadioExtra(inv, S, record, nil, nil)
        m:EmitClient('radio:encryptionKick', playerId)
        return
    end

    local data = frequencies[frequency]

    setRadioExtra(inv, S, record, channel, data and data.encryption or nil)
end)

m:OnNet('leaveFrequency', function(playerId, uid)
    local player = SEED.GetPlayer(playerId)
    local record, inv, S = player and radioRecord(player, uid)

    if record then
        setRadioExtra(inv, S, record, nil, nil)
    end
end)

local function canChangeEncryption(player, frequency)
    local data = frequencies[frequency]
    local jb = Modules.Get('jobsbuilder')

    if not data or not jb then
        return false
    end

    if player:IsOwner() then
        return true
    end

    local character = player:GetCharacter()

    for _, entry in ipairs(character and character.societies or {}) do
        if data.restrictList[entry.id] or data.restrictList[tostring(entry.id)] then
            local schema = jb.GetSocietySchema(entry.id)

            if schema == 'police' and jb.HasJobPermission(player, entry.id, E.SGPG.POLICE.CHANGE_RADIO_ENCRYPTION, 'POLICE') then
                return true
            end

            if schema == 'ambulance' and jb.HasJobPermission(player, entry.id, E.SGPG.AMBULANCE.CHANGE_RADIO_ENCRYPTION, 'AMBULANCE') then
                return true
            end
        end
    end

    return false
end

m:OnNetCb('changeRadioEncryption', function(playerId, reply, frequency)
    local player = SEED.GetPlayer(playerId)

    if not player or type(frequency) ~= 'string' or not canChangeEncryption(player, frequency) then
        return reply('forbidden')
    end

    local data = frequencies[frequency]
    local channel = m.FormatInputFrequency(tonumber(frequency))

    data.encryption = math.random(100000, 999999)
    m.SaveFrequency(frequency, data)

    local v = voice()

    for id, other in pairs(SEED.GetPlayers()) do
        local record, inv, S

        local S2 = inventoryInternals()
        local otherInv = S2 and S2.characterInventory(other)

        for _, candidate in ipairs(otherInv and otherInv.items or {}) do
            if candidate.name == 'radio' and candidate.extra and candidate.extra.freq == channel then
                record, inv, S = candidate, otherInv, S2
                break
            end
        end

        if record then
            if id == playerId then
                setRadioExtra(inv, S, record, channel, data.encryption)
            else
                setRadioExtra(inv, S, record, nil, nil)

                if v and v.RadioLeaveChannel and v.GetRadioChannel and v.GetRadioChannel(id) == channel then
                    v.RadioLeaveChannel(id, true)
                end

                m:EmitClient('radio:encryptionKick', id)
            end
        end
    end

    reply(nil)
end)

m:OnNet('createRadioObject', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or (player:GetItemCount('radio') or 0) < 1 then
        return
    end

    local state = Player(playerId).state

    state:set('radioInHand', true, true)
    state:set(PROP_SLOT, SEED.PackNetAttachedEntity({
        id = PROP_ID_BASE + playerId,
        type = 3,
        group = PROP_GROUP,
        model = GetHashKey('prop_cs_hand_radio'),
        state = 0,
        attach = {
            boneTag = 28422,
            offset = vec3(0.0, 0.0, 0.0),
            rotation = vec3(0.0, 0.0, 0.0),
            rotOrder = 2,
            detachWhenDead = true
        }
    }), true)
end)

m:OnNet('deleteRadioObject', function(playerId)
    if not GetPlayerName(playerId) then
        return
    end

    local state = Player(playerId).state

    if state.radioInHand then
        state:set(PROP_SLOT, nil, true)
        state:set('radioInHand', nil, true)
    end
end)

m:OnStart(function()
    GlobalState.RadioPrivateFrequencies = GlobalState.RadioPrivateFrequencies or {}

    m:Thread(function()
        while not DB.IsReady() do
            Wait(500)
        end

        local count = 0

        for id, record in pairs(DB.All(TABLE) or {}) do
            if type(record) == 'table' and type(record.frequency) == 'string' then
                local restrictList = {}

                for societyId, allowed in pairs(record.restrictList or {}) do
                    if allowed then
                        restrictList[tostring(societyId)] = true
                    end
                end

                frequencies[record.frequency] = {
                    id = tostring(record.id or id),
                    label = record.label or record.frequency,
                    restrictList = restrictList,
                    encryption = tonumber(record.encryption) or math.random(100000, 999999)
                }

                count = count + 1
            end
        end

        m.PublishFrequencies()

        IO.Debug(('radio-gta5: %d reserved frequency(ies)'):format(count))
    end)
end)
