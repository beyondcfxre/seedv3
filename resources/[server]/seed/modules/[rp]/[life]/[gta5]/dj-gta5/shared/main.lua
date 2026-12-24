--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('dj-gta5')

local WorldSync = Modules.Get('world-sync')

m.BoomboxSync = WorldSync.RegisterChannel('boomboxes', {
    priority = WorldSync.Priority.P0,
    idType = 'u32',
    spatial = true,
    posField = 'coords',
    bucketed = true,
    codec = {
        { 'coords', 'vec3_q' },
        { 'heading', 'u16_s', 100 },
        { 'ownerId', 'u16' },
    },
})

m.BoomboxItemName = 'boombox'

m.BoomboxControlRange = 15.0
m.TurntableControlRange = 5.0
m.VehicleRadioLinkRange = 20.0

function m.GetForwardCoords(playerPed, forwardVector)
    local coords = GetEntityCoords(playerPed)
    forwardVector = forwardVector or GetEntityForwardVector(playerPed)
    return coords + (forwardVector * 0.5), forwardVector
end
