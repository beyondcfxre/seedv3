--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("police")
local CFG = s:Get("cfg")

local worldEditorMod = Modules.Get("world-editor")

local inventory = Modules.Get("inventory")
m:OnNet("radar:closeInventory", function()
    if inventory.IsUiVisible() then
        inventory.ToggleInventoryUi(false)
    end

    m.PickJob(function(job)
        if job == nil then
            return
        end

        local ped = CPlayer().Ped
        m:EmitServer("radar:spawn", job.id, CPlayer().Coords + GetEntityForwardVector(ped) * 2.0, CPlayer().Heading)
    end, s)
end)

local function isVisible(vehicle, coords, destination)
    local shapeTestHandle = StartShapeTestLosProbe(coords.x, coords.y, coords.z, destination.x, destination.y,
        destination.z, 511, 0, 0)

    local shapeTestStatus, _, _, _, entityHit = GetShapeTestResult(shapeTestHandle)
    while shapeTestStatus ~= 0 and shapeTestStatus ~= 2 do
        Wait(0)

        shapeTestStatus, _, _, _, entityHit = GetShapeTestResult(shapeTestHandle)
    end

    return entityHit == vehicle
end

AddStateBagChangeHandler("radarEffect", "", function(bagName, _, value)
    if not value then return end

    local netId = GAME.GetEntityNetIdFromStateBagName(bagName)
    if netId == 0 then
        return
    end

    local entity = NetworkGetEntityFromNetworkId(netId)
    if not DoesEntityExist(entity) then
        return
    end

    local coords = GetEntityCoords(entity) + CFG.RadarFlashOffset
    local freeDict = GAME.RequestStreamedTextureDict("radar")
    local timeUntil = GetGameTimer() + 300
    m:Thread(function()
        while timeUntil > GetGameTimer() do
            SetDrawOrigin(coords.x, coords.y, coords.z, 0)
            DrawSprite("radar", "flash", 0.0, 0.0, 0.5, 0.5, 0.0, 255, 255, 255, 255)
            ClearDrawOrigin()

            Wait(0)
        end

        freeDict()
    end)
end)

local target = Modules.Get("target")
local function isPolice()
    local currentJobs = m.GetCurrentJobs()
    for i = 1, #currentJobs do
        local job = currentJobs[i]
        if s:IsJobActive(job) then
            return true
        end
    end

    return false
end

local function isWhitelisted()
    local currentJobs = m.GetCurrentJobs()
    for i = 1, #currentJobs do
        local schemaName = currentJobs[i].schema?.name
        for _, whitelistedSchema in ipairs(CFG.RadarWhitelistedSchemas or {}) do
            if whitelistedSchema == schemaName then
                return true
            end
        end
    end

    return false
end

local flaggeds = {}
local activeRadars = {}
local radarThreadRunning = false
local radarTarget = nil
local useRadar, retrieveRadar, showRadarHistory

local function ensureRadarThread()
    if radarThreadRunning or #activeRadars == 0 then
        return
    end

    radarThreadRunning = true

    m:Thread(function()
        while #activeRadars > 0 do
            if isWhitelisted() then
                Wait(1000)

                goto endLoop
            end

            local ped = CPlayer().Ped
            local vehicle = GetVehiclePedIsIn(ped, false)
            if CFG.RadarModel and vehicle ~= 0 and flaggeds[vehicle] == nil and GetPedInVehicleSeat(vehicle, -1) == ped and GetEntitySpeed(vehicle) > 33 then
                local vehicleCoords = GetEntityCoords(vehicle)
                local maxDist = CFG.RadarMaxDistance
                local roughDist = maxDist + 10.0
                local radars = activeRadars

                for i = 1, #radars do
                    local radar = radars[i]
                    if radar and #(radar.coords - vehicleCoords) < roughDist then
                        local netId = radar.netId
                        if NetworkDoesEntityExistWithNetworkId(netId) then
                            local object = NetworkGetEntityFromNetworkId(netId)
                            if object ~= 0 and DoesEntityExist(object) then
                                local objectCoords = GetEntityCoords(object)
                                if #(objectCoords - vehicleCoords) < maxDist and isVisible(vehicle, vehicleCoords, objectCoords) then
                                    flaggeds[vehicle] = true

                                    local model = GetEntityModel(vehicle)
                                    local displayName = SEED.GetDisplayNameFromVehicleModel(model, true) or i18nU('unknown')
                                    m:EmitServer("radar:fine", netId, displayName)

                                    Citizen.SetTimeout(5000, function()
                                        flaggeds[vehicle] = nil
                                    end)

                                    break
                                end
                            end
                        end
                    end
                end
            end

            Wait(300)

            ::endLoop::
        end

        radarThreadRunning = false
    end)
end

local function setActiveRadars(value)
    activeRadars = type(value) == "table" and value or {}
    if #activeRadars > 0 then
        ensureRadarThread()
    end
end

AddStateBagChangeHandler("policeRadars", "global", function(_, _, value)
    setActiveRadars(value)
end)

local function refreshRadarTarget()
    if radarTarget then
        radarTarget:Destroy()
        radarTarget = nil
    end

    if not CFG.RadarModel then
        return
    end

    radarTarget = target.Model(CFG.RadarModel, { distance = 2.0 })

    local use = radarTarget:AddOption(i18n("use"), 'radar')

    use:on('select', function(ctx)
        useRadar(ctx.entity)
    end)

    use:ShowWhen(isPolice)

    local pickup = radarTarget:AddOption(i18nU("pickup"), 'hand')

    pickup:on('select', function(ctx)
        retrieveRadar(ctx.entity)
    end)

    pickup:ShowWhen(isPolice)

    local history = radarTarget:AddOption(i18n("history"), 'files')

    history:on('select', function(ctx)
        showRadarHistory(ctx.entity)
    end)

    history:ShowWhen(isPolice)
end

m:OnStart(function()
    refreshRadarTarget()
    setActiveRadars(GlobalState.policeRadars)
end)

s:on('settingsInit', refreshRadarTarget)

s:on('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'RadarModel') then
        refreshRadarTarget()
    end
end)

local COLOR <const> = { 255, 255, 255, 255 }
local INPUT_JUMP <const> = 22
local INPUT_ENTER <const> = 23
local INPUT_ATTACK <const> = 24
local INPUT_AIM <const> = 25
local INPUT_MELEE_ATTACK_LIGHT <const> = 140

local ui = Modules.Get("ui")

local cam
local frame
local isAlive
local defaultHeading
local heading
function useRadar(entity)
    m:EmitServerCb("radar:canUse", function(canUse)
        if not canUse then
            GAME.Notification(i18n("mobile_radar_owner"))
            return
        end

        local coords = GetEntityCoords(entity) + vector3(0, 0, 2)
        defaultHeading = GetEntityHeading(entity)
        heading = defaultHeading

        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

        if not frame then
            local p = promise.new()
            frame = SEED.AddFrame("radar-wallpaper", ("%s/ui/radar-wallpaper/index.html"):format(m:GetCfxNuiPath()), false)
            frame:once("load", function()
                p:resolve()
            end)

            frame:on("message", function(message)
                if message.action == "close" then
                    isAlive = false

                    DisplayRadar(true)
                    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

                    frame:Hide()
                    frame:Unfocus()

                    RenderScriptCams(false, true, 1000, true, false)
                    GAME.DestroyCam(cam)
                elseif message.action == "move" then
                    if message.isLeft then
                        heading = math.min(defaultHeading + 60, heading + 3)
                    else
                        heading = math.max(defaultHeading - 60, heading - 3)
                    end

                    SetCamRot(cam, 0, 0, heading, rageE.EulerRotOrder.YXZ)
                end
            end)

            Citizen.Await(p)
        end

        frame:Show()
        frame:Focus(false, false)

        isAlive = true
        cam = GAME.CreateCamWithParams("DEFAULT_SCRIPTED_CAMERA", coords, vector3(0, 0, defaultHeading), 80, true)
        SetCamActive(cam, true)

        RenderScriptCams(true, false, 0, true, true)

        local vehiclesVisible = {}
        local vehiclesScratch = {}
        local candidates = {}
        local hasFindVehicle <const> = type(FindFirstVehicle) == "function"
        m:Thread(function()
            while isAlive do
                table.wipe(vehiclesScratch)
                table.wipe(candidates)

                if hasFindVehicle then
                    local handle, vehicle = FindFirstVehicle()
                    if handle ~= -1 then
                        local ok = true
                        repeat
                            if vehicle ~= 0 and #(coords - GetEntityCoords(vehicle)) < CFG.RadarMaxDistance then
                                candidates[#candidates + 1] = vehicle
                            end
                            ok, vehicle = FindNextVehicle(handle)
                        until not ok
                        EndFindVehicle(handle)
                    end
                else
                    local vehicles = GAME.GetVehicles()
                    for i = 1, #vehicles do
                        local vehicle = vehicles[i]
                        if #(coords - GetEntityCoords(vehicle)) < CFG.RadarMaxDistance then
                            candidates[#candidates + 1] = vehicle
                        end
                    end
                end

                for i = 1, #candidates do
                    local vehicle = candidates[i]
                    if DoesEntityExist(vehicle) and isVisible(vehicle, coords, GetEntityCoords(vehicle)) then
                        vehiclesScratch[#vehiclesScratch + 1] = vehicle
                    end
                end

                vehiclesVisible, vehiclesScratch = vehiclesScratch, vehiclesVisible

                Wait(300)
            end
        end)

        m:Thread(function()
            while isAlive do
                for i = 1, #vehiclesVisible do
                    local vehicle = vehiclesVisible[i]
                    local vehicleCoords = GetEntityCoords(vehicle)
                    local visible, x, y = GetScreenCoordFromWorldCoord(vehicleCoords.x, vehicleCoords.y, vehicleCoords.z)
                    if visible then
                        local model = GetEntityModel(vehicle)
                        local displayName = SEED.GetDisplayNameFromVehicleModel(model, true) or i18nU('unknown')
                        local plate = GetVehicleNumberPlateText(vehicle)
                        GAME.DrawText(displayName .. " - " .. plate, vec2(x, y), 0.35, 0, COLOR, true)

                        local speed = Utils.Math.Round(GetEntitySpeed(vehicle) * 3.6, 1)
                        GAME.DrawText(speed .. "km/h", vec2(x, y + 0.02), 0.35, 0, COLOR, true)
                    end
                end

                DisableControlAction(0, INPUT_JUMP, true)
                DisableControlAction(0, INPUT_ENTER, true)
                DisableControlAction(0, INPUT_ATTACK, true)
                DisableControlAction(0, INPUT_AIM, true)
                DisableControlAction(0, INPUT_MELEE_ATTACK_LIGHT, true)

                Wait(0)
            end
        end)
    end, NetworkGetNetworkIdFromEntity(entity))
end

function retrieveRadar(entity)
    m:EmitServerCb("radar:retrieve", function(errorCode)
        GAME.Notification(i18n(s.Errors[errorCode]))
    end, NetworkGetNetworkIdFromEntity(entity))
end

function showRadarHistory(entity)
    m:EmitServerCb("radar:history", function(errorCode, records)
        if errorCode ~= nil then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        local menu = SEED.Classes.xMenu("radar", i18n("history"), i18n("flashs_history"), true, false, false)
        for i = 1, #records do
            local record = records[i]
            local strSpeed = record.speed .. "km/h"
            local desc = string.format("%s: %s\n%s: %s\n%s: %s\n%s: %s", i18n("vehicle"), record.displayName,
                i18nU("veh_plate"), record.plate, i18nU("speed"), strSpeed, i18n("record"), record.createdAt)

            menu:AddButton(record.plate, desc):SetIcon('car'):SetRightText(strSpeed)
        end

        menu:Show(true)
    end, NetworkGetNetworkIdFromEntity(entity))
end
