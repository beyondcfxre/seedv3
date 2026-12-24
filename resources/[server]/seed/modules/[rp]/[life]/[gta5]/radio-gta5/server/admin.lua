--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('radio-gta5')

local function isAdmin(player)
    if not player then
        return false
    end

    if player:IsOwner() then
        return true
    end

    local admin = Modules.Get('admin')

    return admin ~= nil and admin.IsStaff ~= nil and admin.IsStaff(player) == true
end

local function normalize(frequency)
    if type(frequency) ~= 'string' or not frequency:match('^%d%d%.%d%d$') then
        return nil
    end

    return frequency
end

m:OnNetCb('addReservedFrequency', function(playerId, reply, label, frequency, societies, isEdit, id)
    local player = SEED.GetPlayer(playerId)

    frequency = normalize(frequency)

    if not isAdmin(player) or not frequency or type(label) ~= 'string' or #label < 1 or type(societies) ~= 'table' then
        return reply('invalid')
    end

    local restrictList = {}

    for key, value in pairs(societies) do
        local societyId = value == true and key or value

        if type(societyId) == 'string' or type(societyId) == 'number' then
            restrictList[tostring(societyId)] = true
        end
    end

    if not next(restrictList) then
        return reply('invalid')
    end

    local current = m.GetPrivateFrequencies()
    local existing = current[frequency]

    if isEdit then
        for oldFrequency, data in pairs(current) do
            if data.id == id and oldFrequency ~= frequency then
                m.DeleteFrequency(oldFrequency)
            end
        end
    elseif existing then
        return reply('exists')
    end

    m.SaveFrequency(frequency, {
        id = (isEdit and type(id) == 'string' and id) or (existing and existing.id) or (DB.GenerateId and DB.GenerateId() or ('%d'):format(os.time())),
        label = label:sub(1, 50),
        restrictList = restrictList,
        encryption = existing and existing.encryption or math.random(100000, 999999)
    })

    reply(nil)
end)

m:OnNetCb('removeReservedFrequency', function(playerId, reply, frequency)
    local player = SEED.GetPlayer(playerId)

    frequency = normalize(frequency)

    if not isAdmin(player) or not frequency then
        return reply('invalid')
    end

    reply(m.DeleteFrequency(frequency) and nil or 'missing')
end)

RegisterCommand('radiolist', function(source, args)
    local player = source > 0 and SEED.GetPlayer(source)

    if not isAdmin(player) then
        return
    end

    local frequency = normalize(args[1])
    local channel = frequency and m.FormatInputFrequency(tonumber(frequency))
    local voice = Modules.Get('voice')
    local list = {}

    for id, other in pairs(SEED.GetPlayers()) do
        local on = voice and voice.GetRadioChannel and voice.GetRadioChannel(id)

        if on and on ~= 0 and (not channel or on == channel) then
            list[#list + 1] = { id = id, name = other:GetName(), playTime = other.GetPlayTime and other:GetPlayTime() or nil }
        end
    end

    m:EmitClient('openRadioList', source, list)
end, false)
