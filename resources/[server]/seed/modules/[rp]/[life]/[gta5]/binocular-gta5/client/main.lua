--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("binocular-gta5")

local CFG = m:CFG()

local ui = Modules.Get('ui')

local isUsingBinoculars = false

local fov = 0.0

local currentZ = 0.0

local inventory = Modules.Get('inventory')

local rageMenu = Modules.Get('rage-menu')

local pauseMenu = Modules.Get('pausemenu')

local ESCAPE <const> = 200

local function handleInputs(cam, zoomvalue, inVehicle, currentVehicleHeading)
    local rightAxisX = GetDisabledControlNormal(0, 220)
    local rightAxisY = GetDisabledControlNormal(0, 221)
    local rotation = GetCamRot(cam, 2)

    local new_x = rotation.x

    if rightAxisX ~= 0.0 or rightAxisY ~= 0.0 then
        currentZ = rotation.z + rightAxisX * -1.0 * CFG.movementSpeed * (zoomvalue + 0.1)
        new_x = math.max(math.min(80.0, rotation.x + rightAxisY * -1.0 * CFG.movementSpeed * (zoomvalue + 0.1)), -89.5)
    else
        currentZ = rotation.z
    end

    if inVehicle then
        local relativeAngle = currentZ - currentVehicleHeading
        while relativeAngle > 180.0 do relativeAngle = relativeAngle - 360.0 end
        while relativeAngle < -180.0 do relativeAngle = relativeAngle + 360.0 end
        relativeAngle = math.max(math.min(relativeAngle, CFG.maxRotationInVehicle), -CFG.maxRotationInVehicle)
        currentZ = currentVehicleHeading + relativeAngle
    end

    SetCamRot(cam, new_x, 0.0, currentZ, 2)
end

local function handleZoom(cam)
    if IsControlJustPressed(0, 17) or IsControlJustPressed(0, 241) then
        fov = math.max(fov - CFG.zoomSpeed, CFG.minZoomLevel)
    end
    if IsControlJustPressed(0, 16) or IsControlJustPressed(0, 242) then
        fov = math.min(fov + CFG.zoomSpeed, CFG.maxZoomLevel)
    end
    local current_fov = GetCamFov(cam)
    if math.abs(fov - current_fov) < 0.1 then
        fov = current_fov
    end
    SetCamFov(cam, current_fov + (fov - current_fov) * 0.05)
end

local function createCameraThread()
    isUsingBinoculars = true
    fov = CFG.defaultZoomLevel
    inventory.CloseInventory()

    m:Thread(function()
        local playerPed = CPlayer().Ped
        local inVehicle = CPlayer().Vehicle ~= 0

        if not inVehicle then
            TaskStartScenarioInPlace(playerPed, "WORLD_HUMAN_BINOCULARS", -1, true)
            Wait(1000)
        end

        local cam = GAME.CreateCam("DEFAULT_SCRIPTED_FLY_CAMERA", true)
        AttachCamToPedBone(cam, playerPed, 0x796E, 0.0, inVehicle and 0.2 or 0.5, 0.1, true)
        SetCamRot(cam, 2.0, 1.0, GetEntityHeading(playerPed), 0)
        SetCamFov(cam, fov)
        RenderScriptCams(true, false, 0, true, false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
        ui.vueUi:SendMessage({
            action = "binocular_setInterfaceData",
            interfaceId = 'binocular',
            name = 'Binocular',
            data = {
                visible = true,
            }
        })

        DisplayRadar(false)

        local hints <const> = rageMenu.InstructionalButton.New()

        hints:Add('Ranger les jumelles', ESCAPE)
        hints:Refresh()
        hints:Visible(true)

        local headingMessage <const> = {
            action = "binocular_setInterfaceData",
            interfaceId = 'binocular',
            data = {
                heading = 0.0,
                pitch = 0.0,
            }
        }

        while isUsingBinoculars do
            GAME.DisableAllAddonControlActions()
            SetPauseMenuActive(false)

            pauseMenu.CaptureEscape()
            hints:Draw()

            local currentVehicleHeading = 0.0
            if inVehicle then
                currentVehicleHeading = GetEntityHeading(playerPed)
            else
                SetEntityHeading(playerPed, currentZ)
            end

            local zoomvalue = (1.0 / (CFG.maxZoomLevel - CFG.minZoomLevel)) * (fov - CFG.minZoomLevel)
            handleInputs(cam, zoomvalue, inVehicle, currentVehicleHeading)
            handleZoom(cam)

            local rot = GetCamRot(cam, 2)
            headingMessage.data.heading = rot.z
            headingMessage.data.pitch = rot.x
            ui.vueUi:SendMessage(headingMessage)

            local camHeading = GetGameplayCamRelativeHeading()
            local camPitch = GetGameplayCamRelativePitch()

            if camPitch < -70.0 then camPitch = -70.0 end
            if camPitch > 42.0 then camPitch = 42.0 end
            camPitch = (camPitch + 70.0) / 112.0

            if camHeading < -180.0 then camHeading = -180.0 end
            if camHeading > 180.0 then camHeading = 180.0 end
            camHeading = (camHeading + 180.0) / 360.0

            if IsControlJustReleased(0, ESCAPE) or IsDisabledControlJustReleased(0, ESCAPE) or CPlayer().Dead then
                hints:Destroy()
                ClearPedTasks(playerPed)
                RenderScriptCams(false, false, 0, true, false)
                DestroyCam(cam, false)
                SetGameplayCamRelativeHeading(camHeading)

                ui.vueUi:SendMessage({
                    action = "binocular_setInterfaceData",
                    interfaceId = 'binocular',
                    name = 'Binocular',
                    data = {
                        visible = false,
                    }
                })

                DisplayRadar(true)

                Wait(1500)

                isUsingBinoculars = false
                ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
            end

            Wait(0)
        end
    end)
end

m:OnNet("use", function()
    if isUsingBinoculars then return end

    createCameraThread()
end)
