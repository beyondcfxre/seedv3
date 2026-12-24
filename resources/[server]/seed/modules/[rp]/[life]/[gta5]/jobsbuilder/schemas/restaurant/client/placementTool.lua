--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

if not DEV then
    return
end

local stopGizmo = nil
local coords = nil
local object = nil
local freeCam = SEED.Classes.FreeCamera()

RegisterCommand('restaurant_placement', function()
    if stopGizmo then
        stopGizmo()
        stopGizmo = nil

        SEED.CopyToClipboard(('vec3(%.3f, %.3f, %.3f)'):format(coords.x, coords.y, coords.z))
        coords = nil

        GAME.DeleteEntity(object)
        object = nil

        freeCam:SetActive(false)
        SetEntityVisible(CPlayer().Ped, true)

        return
    end

    freeCam:SetActive(true)

    local startCoords = vec3(1245.110, -353.340, 69.434)
    coords = startCoords
    object = GAME.SpawnObject(`prop_cs_bs_cup`, startCoords, false, false, true)

    FreezeEntityPosition(object, true)
    SetEntityVisible(CPlayer().Ped, false)

    stopGizmo = GAME.StartGizmo(object, function(rt, fw, up, at)
        SetEntityCoordsNoOffset(object, at.x, at.y, at.z)
        coords = GetEntityCoords(object)
    end)
end)

m:OnStart(function()
    freeCam:SetSpeed(0.08)
    freeCam:SetSpeedSettings(0.04, 0.2, 0.005)
end)