--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('achievements-gta5')

local HOUR <const> = 60 * 60

m:On('loaded', function(player)
    m.Unlock(player, 'new:welcome')
end)

local ITEM_ACHIEVEMENTS <const> = {
    driver_license = 'new:driverLicense',
    weapon_license = 'new:weaponLicense',
}

SEED.On('player:itemAdded', function(player, record, name)
    local key = ITEM_ACHIEVEMENTS[name]

    if key and player and player.source then
        m.Unlock(player, key)
    end
end)

SEED.On('vehicle:sprayUsed', function(_, playerId)
    if playerId then
        m.Unlock(playerId, 'veh:freshPaint')
    end
end)

local dutySince = {}

local function closeDuty(playerId)
    local since = dutySince[playerId]

    if since then
        dutySince[playerId] = nil

        local hours = (os.time() - since) / HOUR

        if hours > 0 then
            m.Add(playerId, 'srv:onDuty', hours)
        end
    end
end

SEED.On('jobsbuilder:serviceChanged', function(player, societyId, inService)
    if not player or not player.source then
        return
    end

    if inService then
        dutySince[player.source] = dutySince[player.source] or os.time()
    else
        closeDuty(player.source)
    end
end)

AddEventHandler('playerDropped', function()
    closeDuty(source)
end)

SEED.On('society:memberAdded', function(society, character)
    if not society or not character then
        return
    end

    local settings = society.settings or {}
    local player = SEED.GetPlayerFromCharacterId and SEED.GetPlayerFromCharacterId(character.id)

    if player and settings.isInterim then
        m.Unlock(player, 'new:interim')
    end
end)

SEED.On('item:consumed', function(player, item)
    if player and item and (item.category == 'food' or item.category == 'meal') then
        m.Add(player, 'exp:bigEater', 1)
    end
end)