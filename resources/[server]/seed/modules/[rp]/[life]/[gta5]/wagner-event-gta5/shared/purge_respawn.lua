--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')

local CFG = m:CFG()
local ambulance = Modules.Get('jobsbuilder').Schema('ambulance')

local mode = {
    id = 'purge',
    isActive = function() return GlobalState.PurgeEvent == true end,
    allowRespawn = CFG.PurgeAllowRespawn,
    autoRespawn = 0,
    allowDistress = false,
    persistDeath = false,
    skipRecovery = true,
    preserveInventory = true,
    secondaryAction = { id = 'parachute', label = 'Se parachuter', icon = 'fa-parachute-box' },
}

m.PurgeRespawnMode = mode
ambulance.RegisterRespawnMode(mode)
