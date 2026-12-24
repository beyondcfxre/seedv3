--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('mystery-case')
local CFG = m:CFG()

m:Thread(function()
    AddTextEntry('MODEL_LOADING', i18n('loading'))
end)

local function drawLoadingText(textEntry, red, green, blue, alpha)
    SetTextFont(4)
    SetTextScale(0.0, 0.5)
    SetTextColour(red, green, blue, alpha)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextDropShadow()
    SetTextOutline()
    SetTextCentre(true)

    BeginTextCommandDisplayText(textEntry)
    EndTextCommandDisplayText(0.5, 0.5)
end

local function waitForModelToLoad(modelHash, isWeaponAsset)
    local function requestingTick()
        DisableControlAction(0, 172, true)
        DisableControlAction(0, 173, true)
        DisableControlAction(0, 174, true)
        DisableControlAction(0, 175, true)
        DisableControlAction(0, 176, true)
        DisableControlAction(0, 177, true)

        drawLoadingText('MODEL_LOADING', 255, 255, 255, 255)
    end

    if isWeaponAsset then
        GAME.RequestWeaponAsset(modelHash, nil, nil, 0, requestingTick)
    else
        GAME.RequestModel(modelHash, 0, requestingTick)
    end
end

function m.GetCamFovByEntityType(type)
    if type == 'vehicle' then
        return 25.0
    elseif type == 'item' then
        return 25.0
    elseif type == 'weapon' then
        return 12.0
    end

    return 20.0
end

function m.SpawnEntityModel(_type, model, extra, coords)
    waitForModelToLoad(model, _type == 'weapon')

    local entity = nil
    if _type == 'vehicle' then
        local vehicle = GAME.SpawnVehicle(model, coords, 0.0, false)
        GAME.SetEntityProperties(vehicle, { dirtLevel = 0.0 })

        if extra then
            local vehiclesColoursNum = GAME.GetVehiclesColoursNum()
            local color = extra + vehiclesColoursNum
            SetVehicleColours(vehicle, color, color)
        end

        entity = vehicle
    elseif _type == 'weapon' then
        local weapon = CreateWeaponObject(model, 500, coords.x, coords.y, coords.z, true, 1.0, nil)
        entity = weapon
    else
        local object = GAME.SpawnObject(model, coords, false, false, true)
        entity = object
    end

    SetEntityCollision(entity, false, false)
    FreezeEntityPosition(entity, true)

    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    if _type == 'vehicle' then
        SetVehicleOnGroundProperly(entity)
    else
        PlaceObjectOnGroundProperly_2(entity)
    end

    return entity
end