--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('speedcam')
local CFG = m:CFG()

local jobsbuilder = Modules.Get('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local function haveAuthorizedJob(player, schemaList)
    local schemaManager = jobsbuilder.SchemaManager

    local societies = player.GM.character.societies
    if not societies then
        return false
    end

    for i = 1, #schemaList do
        local name = schemaList[i]
        local schema = schemaManager:Get(name)
        if not schema then goto continue end

        if schema:IsActive() then
            return true
        end

        :: continue ::
    end

    return false
end

local function flashScreen(timeNow)
    m:Thread(function()
        local gameTimer = timeNow

        local tsEndScreenEffect = gameTimer + 500
        while tsEndScreenEffect > gameTimer do
            local alpha = math.ceil(((tsEndScreenEffect - gameTimer) / 500) * 80)
            DrawRect(0.5, 0.5, 1.0, 1.0, 255, 255, 255, alpha)
            Wait(0)

            gameTimer = GetGameTimer()
        end
    end)
end

local function startSpeedCamThread(vehicle)
    local Player = CPlayer()

    if haveAuthorizedJob(Player, CFG.AuthorizedSchemas) then return end

    local vehicleModel = GetEntityModel(vehicle)

    if
        IsThisModelABoat(vehicleModel) or
        IsThisModelAJetski(vehicleModel) or
        IsThisModelAHeli(vehicleModel) or
        IsThisModelAPlane(vehicleModel) or
        IsThisModelATrain(vehicleModel)
    then
        return
    end

    local inVeh = true

    local function onPlayerExitedVehicle()
        inVeh = false
        SEED.RemoveListener('playerExitedVehicle', onPlayerExitedVehicle)
    end

    SEED.On('playerExitedVehicle', onPlayerExitedVehicle)

    local manager = worldEditorMod.GetNodeManager('speedcams')

    while inVeh do
        if not CPlayer().IsDriver then
            goto continue
        end

        do
            local playerCoords = CPlayer().Coords

            local speedKmh = GetEntitySpeed(vehicle) * 3.6
            local timeNow = GetGameTimer()

            for _, speedcam in pairs(manager and manager:GetAllNodes() or {}) do
                if not speedcam.prop.objectHandle or speedKmh < speedcam.speed or timeNow < speedcam.lastFlash + CFG.DelayBetweenFlash or #(playerCoords - speedcam.prop.coords.xyz) >= CFG.MinDistance then
                    goto skip_speedcam
                end

                speedcam.lastFlash = timeNow
                m:EmitServer('flash', speedcam.id, speedKmh - speedcam.speed)
                flashScreen(timeNow)

                :: skip_speedcam ::
            end
        end

        :: continue ::
        Wait(100)
    end
end

SEED.On('playerEnteredVehicle', function(vehicle)
    startSpeedCamThread(vehicle)
end)
