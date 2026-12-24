--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')

local purgeKills = 0
local purgeKillsShown = false

function m.RefreshPurgeKills()
    if not m.Frame then
        return
    end

    m.Frame:SendMessage({ action = 'togglePurgeCounter', show = purgeKillsShown and not m.IsPurgeShopOpen() })
    m.Frame:SendMessage({ action = 'setPurgeCounter', kills = purgeKills })
end

function m.ShowPurgeKills(shown)
    purgeKillsShown = shown
    purgeKills = 0
    m.RefreshPurgeKills()
end

local function setPurgeKills(kills)
    purgeKills = kills

    if m.Frame then
        m.Frame:SendMessage({ action = 'setPurgeCounter', kills = purgeKills })
    end
end

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn or not GlobalState.PurgeEvent then
        return
    end

    m.ShowPurgeKills(true)
    m:EmitServerCb('getPurgeKills', setPurgeKills)
end)

m:OnNet('purgeKills', setPurgeKills)
