--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('photomatons-gta5')
local CFG = m:CFG()

local REACH <const> = 4.0

local occupants = {}
local seats = {}
local lastPhoto = {}

local function getBooth(id)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode and editor.GetNode(id)

    if not node or node.nodeDisabled or (node.nodeType and node.nodeType ~= 'photomatons') then
        return nil
    end

    return node
end

local function isNear(playerId, node)
    local c = node.coords
    local ped = GetPlayerPed(playerId)

    if not c or not c.x then
        return true
    end

    return ped ~= 0 and #(GetEntityCoords(ped) - vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0)) <= REACH
end

local function leave(playerId)
    local nodeId = seats[playerId]

    if nodeId then
        seats[playerId] = nil

        if occupants[nodeId] == playerId then
            occupants[nodeId] = nil
        end
    end
end

m:OnNetCb('enterBooth', function(playerId, reply, boothId)
    local player = SEED.GetPlayer(playerId)
    local node = player and getBooth(boothId)

    if not node then
        return reply(i18n('generic_error'))
    end

    if not isNear(playerId, node) then
        return reply(i18n('too_far'))
    end

    local occupant = occupants[node.nodeId or boothId]

    if occupant and occupant ~= playerId and GetPlayerName(occupant) then
        return reply(i18n('photomatons_occupied') ~= 'photomatons_occupied' and i18n('photomatons_occupied') or 'Le photomaton est occupé.')
    end

    local charId = player:GetCharacterId()
    local last = charId and lastPhoto[charId]

    if last and GetGameTimer() - last < (CFG.Cooldown or 0) then
        local secs = math.ceil(((CFG.Cooldown or 0) - (GetGameTimer() - last)) / 1000)
        return reply(('Patientez encore %d s avant une nouvelle photo.'):format(secs))
    end

    leave(playerId)
    occupants[node.nodeId or boothId] = playerId
    seats[playerId] = node.nodeId or boothId
    reply(nil)
end)

m:OnNet('leaveBooth', function(playerId)
    leave(playerId)
end)

local function documentNames()
    local names = {}

    for _, doc in ipairs((GlobalCFG and GlobalCFG.Documents) or {}) do
        names[doc.name] = true
    end

    return names
end

m:OnNetCb('updatePhoto', function(playerId, reply, boothId, url)
    local player = SEED.GetPlayer(playerId)
    local node = player and getBooth(boothId)

    if not node or type(url) ~= 'string' or #url > 500 or not url:match('^https://') or url:find('[%s%c<>"\'`\\]') then
        return reply(i18n('photomatons_photo_failed'))
    end

    if not isNear(playerId, node) then
        return reply(i18n('too_far'))
    end

    local charId = player:GetCharacterId()
    local last = charId and lastPhoto[charId]

    if not charId or (last and GetGameTimer() - last < (CFG.Cooldown or 0)) then
        return reply(i18n('generic_error'))
    end

    lastPhoto[charId] = GetGameTimer()

    local character = player.GetCharacter and player:GetCharacter()

    if character then
        character.photoUrl = url
    end

    local names = documentNames()
    local updated, seen = {}, {}
    local ok, items = pcall(player.GetInventoryItems, player)

    for _, item in ipairs(ok and items or {}) do
        local extra = item.extra

        if names[item.name] and type(extra) == 'table'
            and (extra.characterId == nil or extra.characterId == charId)
            and (not character or (extra.firstname == character.firstname and extra.lastname == character.lastname)) then
            if type(item.SetExtra) == 'function' then
                item:SetExtra('photo', url)
            else
                extra.photo = url
            end

            if not seen[item.name] then
                seen[item.name] = true
                updated[#updated + 1] = item.name
            end
        end
    end

    pcall(player.SaveCharacter, player)
    reply(nil, updated)
end)

AddEventHandler('playerDropped', function()
    leave(source)
end)
