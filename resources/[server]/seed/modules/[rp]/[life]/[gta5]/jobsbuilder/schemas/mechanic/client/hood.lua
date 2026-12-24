--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')

local vehicleMod = Modules.Get('vehicle')
local uiMod = Modules.Get('ui')

local HOOD_DOOR <const> = 4
local HOOD_PROMPT_DISTANCE <const> = 2.0
local HOOD_PROMPT_COOLDOWN <const> = 500
local VEHICLE_SEARCH_DISTANCE <const> = 8.0
local HOOD_SEARCH_DISTANCE <const> = 4.0
local SCAN_INTERVAL <const> = 250
local AIM_POLL_INTERVAL <const> = 50
local MILEAGE_REFRESH_INTERVAL <const> = 10000
local PROMPT_HEIGHT <const> = 0.15
local PANEL_HEIGHT <const> = 0.45
local PANEL_FULL_OPEN_RATIO <const> = 0.6

local PANEL_LAYOUT_REM <const> = 34
local PANEL_WIDTH_PER_DISTANCE <const> = 0.42
local PANEL_MIN_WIDTH <const> = 1.0
local PANEL_MAX_WIDTH <const> = 2.1
local UPDATE_INTERVAL <const> = 200

local TYRES_BY_WHEEL_COUNT <const> = {
    [2] = { 0, 4 },
    [3] = { 0, 4, 5 },
    [4] = { 0, 1, 4, 5 },
    [6] = { 0, 1, 2, 3, 4, 5 },
}

local HOOD_LABEL <const> = i18n('vehicle_door_part_bonnet')
local OPEN_HOOD_LABEL <const> = i18n('vehicle_door_target_open', HOOD_LABEL)
local CLOSE_HOOD_LABEL <const> = i18n('vehicle_door_target_close', HOOD_LABEL)

local function isMechanicInService()
    for job in pairs(s:GetJobsActive()) do
        local society = CPlayer.GetCharacterSociety(job.id)

        if society and society.inService then
            return true
        end
    end

    return false
end

local function isHoodOpen(vehicle)
    return GetVehicleDoorAngleRatio(vehicle, HOOD_DOOR) > 0.0
end

local hoodCenters = {}

local function getHoodCenter(vehicle)
    local model = GetEntityModel(vehicle)
    local center = hoodCenters[model]

    if center ~= nil then
        return center or nil
    end

    local boneIndex = GetEntityBoneIndexByName(vehicle, 'bonnet')

    if boneIndex == -1 or not GetIsDoorValid(vehicle, HOOD_DOOR) then
        hoodCenters[model] = false
        return nil
    end

    local minDim, maxDim = GetModelDimensions(model)
    local bone = GetWorldPositionOfEntityBone(vehicle, boneIndex)
    local hinge = GetOffsetFromEntityGivenWorldCoords(vehicle, bone.x, bone.y, bone.z)
    local edge = hinge.y >= 0.0 and maxDim.y or minDim.y

    center = vec3(0.0, (hinge.y + edge) / 2, hinge.z)
    hoodCenters[model] = center

    return center
end

local function hoodPoint(vehicle, center, height)
    return GetOffsetFromEntityInWorldCoords(vehicle, center.x, center.y, center.z + height)
end

local function findHoodVehicle()
    local player = CPlayer()
    if not player.OnFoot or player.Dead then
        return nil
    end

    local coords = player.Coords
    local vehicles = SEED.GetVehiclesInArea(coords, VEHICLE_SEARCH_DISTANCE)
    local closest, closestCenter, closestDistance = nil, nil, HOOD_SEARCH_DISTANCE

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        local center = getHoodCenter(vehicle)

        if center then
            local distance = #(hoodPoint(vehicle, center, 0.0) - coords)

            if distance < closestDistance then
                closest, closestCenter, closestDistance = vehicle, center, distance
            end
        end
    end

    return closest, closestCenter
end

local hoodPrompt, hoodVehicle = nil, nil
local lastToggleAt = 0

local function releaseHoodPrompt()
    if hoodPrompt then
        hoodPrompt:Remove()
    end

    hoodPrompt, hoodVehicle = nil, nil
end

local function attachHoodPrompt(vehicle, center)
    releaseHoodPrompt()

    hoodVehicle = vehicle
    hoodPrompt = GAME.AddPrompt3D({
        text = isHoodOpen(vehicle) and CLOSE_HOOD_LABEL or OPEN_HOOD_LABEL,
        entity = vehicle,
        offset = center + vec3(0.0, 0.0, PROMPT_HEIGHT),
        distance = HOOD_PROMPT_DISTANCE,
        requireAim = true,
        enabled = function(prompt)
            if not CPlayer().OnFoot or not vehicleMod.IsVehicleDoorsUnlocked(vehicle) then
                return false
            end

            prompt:SetText(isHoodOpen(vehicle) and CLOSE_HOOD_LABEL or OPEN_HOOD_LABEL)

            return true
        end,
        onInteract = function()
            local now = GetGameTimer()

            if now - lastToggleAt < HOOD_PROMPT_COOLDOWN then
                return
            end

            lastToggleAt = now
            vehicleMod.RequestVehicleDoorOpen(vehicle, HOOD_DOOR, not isHoodOpen(vehicle))
        end
    })
end

local shown = {
    vehicle = nil,
    name = nil,
    plate = nil,
    mileage = nil,
    serviceMileage = nil,
    fetchedAt = 0,
    fetching = false
}

local function showVehicle(vehicle)
    if shown.vehicle == vehicle then
        return
    end

    local displayName = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
    local label = GetLabelText(displayName)

    shown.vehicle = vehicle
    shown.name = label ~= 'NULL' and label or displayName
    shown.plate = Utils.String.Trim(GetVehicleNumberPlateText(vehicle) or '')
    shown.mileage, shown.serviceMileage = nil, nil
    shown.fetchedAt = 0
end

local function refreshMileage(vehicle)
    if shown.fetching or (shown.fetchedAt ~= 0 and GetGameTimer() - shown.fetchedAt < MILEAGE_REFRESH_INTERVAL) then
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        return
    end

    shown.fetching = true
    shown.fetchedAt = GetGameTimer()

    m:TriggerServerCallback('mechanic:getMileage', function(mileage, serviceMileage)
        shown.fetching = false

        if shown.vehicle ~= vehicle then
            return
        end

        if type(mileage) == 'number' then
            shown.mileage, shown.serviceMileage = mileage, serviceMileage
        else
            shown.mileage, shown.serviceMileage = nil, nil
        end
    end, NetworkGetNetworkIdFromEntity(vehicle))
end

local function getTyres(vehicle)
    local tyres = TYRES_BY_WHEEL_COUNT[GetVehicleNumberOfWheels(vehicle)] or TYRES_BY_WHEEL_COUNT[4]
    local intact = 0

    for i = 1, #tyres do
        if not IsVehicleTyreBurst(vehicle, tyres[i], false) then
            intact = intact + 1
        end
    end

    return intact, #tyres
end

local function getPanelState(vehicle)
    local maxFuel = vehicleMod.GetVehicleMaxFuelLevel(vehicle)
    local fuel = math.min(vehicleMod.GetVehicleFuelLevel(vehicle), maxFuel)
    local intactTyres, tyres = getTyres(vehicle)
    local state = {
        name = shown.name,
        plate = shown.plate,
        engine = math.floor(Utils.Math.LimitWithinRange(GetVehicleEngineHealth(vehicle) / 1000.0, 0.0, 1.0) * 100) / 100,
        body = math.floor(Utils.Math.LimitWithinRange(GetVehicleBodyHealth(vehicle) / 1000.0, 0.0, 1.0) * 100) / 100,
        fuel = math.floor(fuel * 10) / 10,
        maxFuel = math.floor(maxFuel * 10) / 10,
        dirt = math.floor(Utils.Math.LimitWithinRange(GetVehicleDirtLevel(vehicle) / 15.0, 0.0, 1.0) * 100) / 100,
        tyres = intactTyres,
        tyresTotal = tyres,
    }

    if shown.mileage then
        state.mileage = math.floor(shown.mileage)
        state.serviceMileage = math.floor(shown.serviceMileage or 0)
        state.wear, state.wearMax = vehicleMod.GetMileageWearTierLevel(shown.serviceMileage)
    end

    return state
end

local sentKey, sentAt = nil, 0

local function sendToPanel(action, data)
    if uiMod.vueUi then
        data.action = 'mechanicHood_' .. action
        uiMod.vueUi:SendMessage(data)
    end
end

local sentPlace = nil

local function sendPanelState(vehicle)
    local now = GetGameTimer()

    if now - sentAt < UPDATE_INTERVAL then
        return
    end

    sentAt = now

    local state = getPanelState(vehicle)
    local key = json.encode(state)

    if key == sentKey then
        return
    end

    sentKey = key
    sendToPanel('state', { state = state })
end

local function sendPlace(x, y, rem, alpha)
    if sentPlace and sentPlace[1] == x and sentPlace[2] == y and sentPlace[3] == rem and sentPlace[4] == alpha then
        return
    end

    sentPlace = { x, y, rem, alpha }
    sendToPanel('place', { x = x, y = y, rem = rem, alpha = alpha })
end

local function hidePanel()
    if sentPlace and sentPlace[4] > 0 then
        sendPlace(0.0, 0.0, 0.0, 0.0)
    end
end

local function clearPanel()
    if sentKey then
        hidePanel()
        sentKey, sentAt, sentPlace = nil, 0, nil
        sendToPanel('state', {})
    end
end

local function placePanel(base, alpha)
    local onScreen, x, y = GetScreenCoordFromWorldCoord(base.x, base.y, base.z)

    if not onScreen then
        hidePanel()
        return
    end

    local distance = #(GetFinalRenderedCamCoord() - base)
    local width = Utils.Math.LimitWithinRange(distance * PANEL_WIDTH_PER_DISTANCE, PANEL_MIN_WIDTH, PANEL_MAX_WIDTH)
    local screenHeight = 2.0 * distance * math.tan(math.rad(GetFinalRenderedCamFov()) / 2.0)
    local screenWidth = screenHeight * GetAspectRatio(false)
    local rem = width / PANEL_LAYOUT_REM / screenWidth

    sendPlace(Utils.Math.Round(x, 4), Utils.Math.Round(y, 4), Utils.Math.Round(rem, 6), Utils.Math.Round(alpha, 2))
end

local function resetPanel()
    shown.vehicle = nil
    clearPanel()
end

local watching = false

local function watchHoods()
    if watching or not isMechanicInService() then
        return
    end

    watching = true

    m:Thread(function()
        local vehicle, center = nil, nil
        local nextScan = 0

        while true do
            local now = GetGameTimer()

            if now >= nextScan then
                if not isMechanicInService() then
                    break
                end

                nextScan = now + SCAN_INTERVAL
                vehicle, center = findHoodVehicle()

                if not vehicle or not center then
                    releaseHoodPrompt()
                elseif vehicle ~= hoodVehicle then
                    attachHoodPrompt(vehicle, center)
                end
            end

            if vehicle and center and hoodPrompt and DoesEntityExist(vehicle) and isHoodOpen(vehicle) then
                local alpha = hoodPrompt.transition * Utils.Math.LimitWithinRange(GetVehicleDoorAngleRatio(vehicle, HOOD_DOOR) / PANEL_FULL_OPEN_RATIO, 0.0, 1.0)

                if alpha > 0.01 then
                    showVehicle(vehicle)
                    refreshMileage(vehicle)
                    sendPanelState(vehicle)
                    placePanel(hoodPoint(vehicle, center, PANEL_HEIGHT), alpha)

                    Wait(0)
                else
                    hidePanel()

                    Wait(AIM_POLL_INTERVAL)
                end
            else
                resetPanel()

                Wait(SCAN_INTERVAL)
            end
        end

        releaseHoodPrompt()
        resetPanel()
        watching = false
    end)
end

s:on('activatedJob', watchHoods)
s:on('reactivatedJob', watchHoods)

SEED.On('gm:data:updated', function(target, data)
    if target == 'society:member:inServiceUpdated' and data.inService then
        watchHoods()
    end
end)

m:OnStart(watchHoods)
m:OnStop(clearPanel)
