--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local s = iAm('jobsbuilder').Schema('ambulance')

local respawnModes = {}

function s.RegisterRespawnMode(mode)
    assert(type(mode.id) == 'string' and type(mode.isActive) == 'function', 'Invalid respawn mode')
    for i = #respawnModes, 1, -1 do
        if respawnModes[i].id == mode.id then table.remove(respawnModes, i) end
    end
    respawnModes[#respawnModes + 1] = mode
end

function s.GetRespawnMode()
    for i = #respawnModes, 1, -1 do
        if respawnModes[i].isActive() then return respawnModes[i] end
    end
end

function s.IsDistressAllowed()
    local mode = s.GetRespawnMode()
    return not mode or mode.allowDistress ~= false
end

function s.ShouldSkipRecovery()
    local mode = s.GetRespawnMode()
    return mode ~= nil and mode.skipRecovery == true
end
