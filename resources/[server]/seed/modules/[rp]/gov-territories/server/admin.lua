--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('gov-territories')

if not m then
    return
end

local MANAGE_PERMISSION <const> = 'gov_territories.manage'

SEED.AddCommand('govterritories', function(playerId, args)
    local reply = function(message)
        if playerId > 0 then
            SEED.SendChatMessage(playerId, message)
        else
            IO.Info(message)
        end
    end

    local territoryId = tonumber(args[1])
    if not territoryId then
        reply('Usage: /govterritories <id> [societyId|none] [percent]')
        return
    end

    if not args[2] then
        local territory = m.GetTerritory(territoryId)

        if not territory then
            reply(('Territory %d has no owner.'):format(territoryId))
            return
        end

        reply(('Territory %d: society=%s percent=%s'):format(
            territoryId,
            territory.societyId or 'none',
            tostring(territory.percentRadarFine or 0)
        ))
        return
    end

    local societyId = args[2]
    if societyId == 'none' then
        societyId = nil
    end

    local percent = tonumber(args[3]) or 0
    local actor = playerId > 0 and SEED.GetPlayer(playerId) or nil

    local saved, err = m.SetTerritory(territoryId, societyId, percent, actor)

    if not saved then
        reply(('Failed: %s'):format(tostring(err)))
        return
    end

    reply(('Territory %d saved.'):format(territoryId))
end, {
    help = 'Assign a government territory to a society',
    params = {
        { name = 'territoryId', optional = false },
        { name = 'societyId', optional = true },
        { name = 'percent', optional = true },
    },
}, {
    permission = MANAGE_PERMISSION,
    noStaffMode = true,
})
