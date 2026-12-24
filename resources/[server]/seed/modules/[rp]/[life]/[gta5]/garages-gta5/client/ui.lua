--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')
local CFG = m:CFG()

local ui = Modules.Get('ui')

local eco = Modules.Get('economy')

local govTerritories = Modules.Get('gov-territories')

local paymentGateway = Modules.Get('payment-gateway-gta5')

local vehicleMod = Modules.Get('vehicle')

local rageMenu = Modules.Get('rage-menu')

local CONTROL_FRONTEND_ACCEPT <const> = 191

local GET_VEHICLE_OUT_ERRORS <const> = {
    [0x1] = 'generic_error',
    [0x2] = 'vehicle_already_out',
    [0x3] = 'vehicle_not_allowed_garage',
    [0x4] = 'vehicle_in_impound',
}

local GET_VEHICLE_OUT_PURGE_ERROR <const> = 0x5

local isInstructionalButtonShown = false

local freeDicts = {}

local DEFAULT_FUEL_TANK_VOLUME <const> = 65.0
local fuelTankVolumeByModel = {}

local function getEngineHealthPercentage(vehProps)
    local engineHealth = math.max(300.0, math.min(1000.0, vehProps?.engineHealth or 1000))
    return Utils.Math.Round(((engineHealth - 300) / 700) * 100)
end

local function getVehicleFuelPercentage(vehicle, vehicleFuelLevel)
    local vehicleMaxFuelLevel = vehicleMod.GetVehicleMaxFuelLevel(vehicle)
    if vehicleMaxFuelLevel == 0 then
        return 0
    end

    vehicleFuelLevel = vehicleFuelLevel > vehicleMaxFuelLevel and vehicleMaxFuelLevel or vehicleFuelLevel
    return Utils.Math.Round(((vehicleFuelLevel - 0.1) / vehicleMaxFuelLevel) * 100)
end

function m.GetVehicleUIStats(veh, vehData)
    local vehProps = vehData?.props or {}

    fuelTankVolumeByModel[GetEntityModel(veh)] = vehicleMod.GetVehicleMaxFuelLevel(veh)

    return {
        stats = vehicleMod.GetVehicleModLevels(veh, vehProps),
        fuel = getVehicleFuelPercentage(veh, vehProps?.fuelLevel),
        engineHealth = getEngineHealthPercentage(vehProps)
    }
end

local function getCharacterVehicles()
    local GM_DATA = CPlayer.Get('GM')
    local characterVehicles = GM_DATA.character.vehicles
    local characterVehiclesIds = {}

    for i = 1, #characterVehicles do
        characterVehiclesIds[#characterVehiclesIds + 1] = characterVehicles[i].id
    end

    return { characterVehicles, characterVehiclesIds }
end

local function getSocietyVehicles(societyId)
    local p = promise.new()

    m:TriggerServerCallback('getSocietyVehicles', function(societyVehicles)
        local societyVehiclesIds = {}
        for i = 1, #societyVehicles do
            societyVehiclesIds[#societyVehiclesIds + 1] = societyVehicles[i].id
        end

        p:resolve({ societyVehicles, societyVehiclesIds })
    end, societyId)

    return Citizen.Await(p)
end

local function getVehicleBrandUrl(vehicleModel)
    local vehicleBrandLogoTextureDict = GAME.GetVehicleModelBrandTextureDict(vehicleModel)
    local vehicleBrandLogoTextureName = GAME.GetVehicleModelBrandTextureName(vehicleModel)

    freeDicts[#freeDicts + 1] = GAME.RequestStreamedTextureDict(vehicleBrandLogoTextureDict)

    return ('https://nui-img/%s/%s'):format(vehicleBrandLogoTextureDict, vehicleBrandLogoTextureName)
end

local function showGarageInstructionalButton()
    if isInstructionalButtonShown then
        return
    end

    isInstructionalButtonShown = true

    CreateThread(function()
        local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()
        instructionalButtonsMgr:Add(i18n('garages.vehicle_out'), CONTROL_FRONTEND_ACCEPT)
        instructionalButtonsMgr:Refresh()
        instructionalButtonsMgr:Visible(true)

        while isInstructionalButtonShown do
            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)
end

local function hideGarageInstructionalButton()
    isInstructionalButtonShown = false
end

local function getRepairTimeLeft(startTimeRepair)
    if not startTimeRepair or startTimeRepair == 0 then
        return nil, ""
    end

    local currentTime = SEED.GetSvTime()
    local timeLeft = CFG.AutoRepairTime - (currentTime - startTimeRepair)
    if timeLeft < 0 then
        timeLeft = 0
    end

    return timeLeft, SEED.SecondsToLocalizedString(timeLeft)
end

local favoriteVehicles = {}

local function parseVehicleUIData(vehicleData, garageVehicleTypeId, vehicleState, isImpound, impoundFee, startTimeRepair)
    local vehicleModelKey = vehicleData.model
    local vehicleModel = type(vehicleModelKey) == 'number' and vehicleModelKey or GetHashKey(vehicleModelKey)

    local vehicleProps = vehicleData.props

    local vehicleGarageType = m.GetVehicleModelType(vehicleModel)

    local displayName = SEED.GetDisplayNameFromVehicleModel(vehicleModel, true) or "Véhicule inconnu"

    local vehicleRepairTimeLeft = getRepairTimeLeft(startTimeRepair)
    local wasRepaired = (startTimeRepair and startTimeRepair > 0) and (vehicleRepairTimeLeft and vehicleRepairTimeLeft == 0)
    local engineHealth = vehicleProps?.engineHealth or 1000
    local needRepair = not wasRepaired and (engineHealth < CFG.MinVehicleEngineHealthRequireRepair)

    local fuelTankVolume = fuelTankVolumeByModel[vehicleModel] or DEFAULT_FUEL_TANK_VOLUME
    local fuelLevel = math.max(0.0, math.min(fuelTankVolume, vehicleProps.fuelLevel or fuelTankVolume))

    local repairFee = needRepair and eco.SA(CFG.AutoRepairPrice, eco.AT.LIFE_COSTS)
    impoundFee = isImpound and vehicleState ~= 'available' and impoundFee or nil

    local vehicleUiData = {
        id = vehicleData.id,
        name = vehicleData.name or displayName,
        displayName = displayName,
        model = vehicleModelKey,
        plate = vehicleProps.plate,
        vehicleType = vehicleGarageType,
        category = m.GetVehicleModelTypeLabel(vehicleModel),
        isFavorite = favoriteVehicles[vehicleData.id] == true,
        state = vehicleState,
        needRepair = needRepair,
        repairFee = repairFee,
        brandUrl = getVehicleBrandUrl(vehicleModel),
        props = vehicleProps,
        impoundFee = impoundFee,
        mileage = vehicleProps.mileage and math.floor(vehicleProps.mileage),
        engineHealth = getEngineHealthPercentage(vehicleProps),
        fuel = Utils.Math.Round((fuelLevel / fuelTankVolume) * 100),
        impoundTime = vehicleRepairTimeLeft or -1
    }

    return vehicleUiData
end

local function getVehicleDataFromCache(vehicleId)
    for i = 1, #m.garageVehiclesCache do
        if m.garageVehiclesCache[i].id == vehicleId then
            return m.garageVehiclesCache[i]
        end
    end

    return nil
end

function m.GetFreeOutIndex(outCoordsList)
    for i = 1, #outCoordsList do
        local coords = outCoordsList[i].xyz

        if not IsAnyPedNearPoint(coords.x, coords.y, coords.z, 2.0) and not IsAnyVehicleNearPoint(coords.x, coords.y, coords.z, 2.0) then
            return i
        end
    end

    return -1
end

function m.GetGarageVehicles(garageType, impoundOnly, societyId, isCayo, onlyHelicopter)
    local vehiclesData = (not societyId or societyId == "character") and getCharacterVehicles() or getSocietyVehicles(societyId)

    local vehicles = vehiclesData[1]
    local vehiclesIds = vehiclesData[2]

    local vehiclesInPound = m.GetUnavailableVehicles(vehiclesIds, societyId ~= nil and societyId ~= "character")
    local garageVehiclesList = {}

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        local vehicleModel = type(vehicle.model) == 'number' and vehicle.model or GetHashKey(vehicle.model)

        if not IsModelInCdimage(vehicleModel) then
            IO.Debug(('garages: vehicle model %s not in cdimage'):format(vehicle.model))
            goto skip
        end

        local vehicleGarageType = m.GetVehicleModelGarageType(vehicleModel)

        if garageType ~= vehicleGarageType then
            goto skip
        end

        if onlyHelicopter and not IsThisModelAHeli(vehicleModel) then
            goto skip
        end

        if vehicleGarageType == m.GARAGES_TYPES.CAR and isCayo ~= nil then
            if isCayo then
                if vehicle.territory ~= govTerritories.GovTerritory.CAYO_PERICO then
                    goto skip
                end
            else
                if vehicle.territory == govTerritories.GovTerritory.CAYO_PERICO then
                    goto skip
                end
            end
        end

        local charImpOwnedVehicle = vehiclesInPound[vehicle.id]
        local vehicleState = charImpOwnedVehicle?.state or 'available'
        local isVehicleInPound = vehicleState ~= 'available'

        if vehicleState == 'hidden' then
            goto skip
        end

        local vehicleImpoundFee = isVehicleInPound and charImpOwnedVehicle?.impoundFee
        local vehicleRepairStartTime = charImpOwnedVehicle?.startTimeRepair

        if impoundOnly and not isVehicleInPound then
            goto skip
        end

        local garageVehicle = parseVehicleUIData(vehicle, garageType, vehicleState, isVehicleInPound, vehicleImpoundFee, vehicleRepairStartTime)
        garageVehiclesList[#garageVehiclesList + 1] = garageVehicle

        if societyId == '677153f341ed60ed4d0c4c9a' then
            print(Utils.StringSerializer(garageVehicle))
            local packedDebug = msgpack.pack(garageVehicle)
            print('packed')
            msgpack.unpack(packedDebug)
        end

        :: skip ::
    end

    return garageVehiclesList
end

function m.UnloadDicts()
    for i = 1, #freeDicts do
        freeDicts[i]()
    end

    table.wipe(freeDicts)
end

function m.GetCharacterAvailableGarages(garageType, isCayo, isImpound)
    if not isCayo and not isImpound and garageType == m.GARAGES_TYPES.CAR then
        return {}
    end

    local garagesList = {
        {
            id = 'character',
            label = "Garage Personnel"
        }
    }

    local GM_DATA = CPlayer.Get('GM')
    for i = 1, #GM_DATA.character.societies do
        local nIndex = #garagesList + 1
        local society = GM_DATA.character.societies[i]

        garagesList[nIndex] = {
            id = society.id,
            label = society.name
        }
    end

    return garagesList
end

function m.CanPlayerManageGarageVehicles(societyId)
    local p = promise.new()

    m:TriggerServerCallback('canPlayerManageGarageVehicles', function(isBoss)
        p:resolve(isBoss)
    end, societyId)

    return Citizen.Await(p)
end

function m.GetCreateVehicleKeyPrice()
    return eco.SLA(CFG.KeyCreationPrice, eco.AT.LIFE_COSTS, 'cash', true)
end

function m.GetChangeVehicleLockPrice()
    return eco.SLA(CFG.UpdateLockPrice, eco.AT.LIFE_COSTS, 'cash', true)
end

function m.SetGarageDisplay(state, vehicles, isRefresh, isImpound)
    if not ui.vueUi then
        return
    end

    if state then
        local garage = isImpound and m.currentPound or m.currentGarage

        if not vehicles then
            vehicles = m.GetGarageVehicles(garage.type, isImpound, nil, garage.isCayo, garage.onlyHelicopter)
        end

        if m.garageVehiclesCache ~= vehicles then
            m.garageVehiclesCache = vehicles
        end

        m.currentGaragesList = m.GetCharacterAvailableGarages(garage.type, garage.isCayo, isImpound)

        if not m.currentSelectedGarageId then
            m.currentSelectedGarageId = m.currentGaragesList[1]?.id or "character"
        end

        local canManageGarage = nil

        if not isImpound then
            m.createKeyPrice = m.GetCreateVehicleKeyPrice()
            m.changeLockPrice = m.GetChangeVehicleLockPrice()
            canManageGarage = m.currentSelectedGarageId == "character" or m.CanPlayerManageGarageVehicles(m.currentSelectedGarageId)
        end

        if not ui.vueUi.visible then
            ui.vueUi:Show()
        end

        ui.vueUi:Focus(true, false)
        ui.SetHudHiddenBy('garage', true)
        ui.ChangeHudComponentVisibility(ui.HudComponent.HELP_CONTROLS, true)
        showGarageInstructionalButton()
        ui.vueUi:SendMessage({
            action = "garage_setInterfaceData",
            interfaceId = 'garage',
            name = isImpound and 'Fourrière' or 'Garage',
            data = {
                visible = state,
                type = isImpound and m.IMPOUNDS_TYPES_LIST[garage.type] or m.GARAGES_TYPES_LIST[garage.type],
                vehicles = m.garageVehiclesCache,
                canManageGarage = canManageGarage,
                garages = m.currentGaragesList,
                selectedGarageId = m.currentSelectedGarageId,
                createKeyPrice = not isImpound and m.createKeyPrice or nil,
                changeLockPrice = not isImpound and m.changeLockPrice or nil
            }
        })
    else
        ui.vueUi:Unfocus()
        ui.SetHudHiddenBy('garage', false)
        hideGarageInstructionalButton()

        m.ExitGarage()
        m.UnloadDicts()

        if not isRefresh then
            if isImpound then
                m.currentPound = nil
            else
                m.currentGarage = nil
            end

            m.currentSelectedGarageId = nil
            m.currentGaragesList = nil
        end

        ui.vueUi:SendMessage({
            action = "garage_setInterfaceData",
            interfaceId = 'garage',
            name = isImpound and 'Fourrière' or 'Garage',
            data = {
                visible = state
            }
        })
    end
end

m.UiReceivers = {
    ['garage_hideUI'] = function(data, cb)
        if m.currentGarage then
            m:EmitServer("leaveGarage")
        end

        m.SetGarageDisplay(false, {}, false, m.currentPound ~= nil)
        cb({ success = true })
    end,
    ['garage_getVehicleOut'] = function(data, cb)
        if m.currentPound then
            return
        end

        m.HideVehiclePreview()

        local outIndex = m.GetFreeOutIndex(m.currentGarage.outCoords)
        if outIndex == -1 then
            GAME.Notification(i18n('no_free_out_spot'))
            return
        end

        m:EmitServerCb('getVehicle', function(err, vehicleNetId)
            if err or not vehicleNetId then
                if err ~= GET_VEHICLE_OUT_PURGE_ERROR then
                    GAME.Notification(i18nU(GET_VEHICLE_OUT_ERRORS[err] or 'generic_error'))
                end

                return
            end

            local vehicle = GAME.GetEntityFromNetworkId(vehicleNetId)
            if vehicle == 0 then
                GAME.Notification(i18nU('generic_error'))
                return
            end

            SetPedIntoVehicle(CPlayer().Ped, vehicle, -1)
        end, m.currentGarage.id, data.id, outIndex)

        m.SetGarageDisplay(false, {})

        cb('ok')
    end,
    ['garage_toggleVehicleFavorite'] = function(data, cb)
        favoriteVehicles[data.id] = data.isFavorite or nil
        getVehicleDataFromCache(data.id).isFavorite = data.isFavorite

        local favoriteIds = {}
        for id in pairs(favoriteVehicles) do
            favoriteIds[#favoriteIds + 1] = id
        end

        SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('garageFavoriteVehicles'), json.encode(favoriteIds))

        cb({ success = true })
    end,
    ['garage_renameVehicle'] = function(data, cb)
        if m.currentPound then
            return
        end

        local vehicleId = data.id
        local newName = data.newName

        m:EmitServer('updateVehicleName', vehicleId, newName)

        cb({
            id = vehicleId,
            newName = newName
        })
    end,
    ['garage_showVehiclePreview'] = function(data, cb)
        if m.currentPound then
            return
        end

        local garage = m.currentPound or m.currentGarage
        if not garage then
            return
        end

        local vehicleData = getVehicleDataFromCache(data.id)
        if not vehicleData then
            return
        end

        local previewCoords = garage.vehiclePreviewCoords
        local previewVehicle = m.PreviewVehicle(vehicleData.model, previewCoords, vehicleData.props)
        local vehicleStats = m.GetVehicleUIStats(previewVehicle, vehicleData)

        cb({
            success = true,
            vehicleData = {
                engineHealth = vehicleStats.engineHealth,
                fuel = vehicleStats.fuel,
                statistics = garage.type == (m.currentPound and m.IMPOUNDS_TYPES.CAR or m.GARAGES_TYPES.CAR) and vehicleStats.stats or {},
            },
        })
    end,
    ['garage_repairVehicle'] = function(data, cb)
        m.SetGarageDisplay(false, nil, true, true)

        paymentGateway.OpenPaymentMenu(CFG.AutoRepairPrice, true, nil, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:TriggerServerCallback('autoRepairVehicle', function(paymentSuccess, waitTime)
                if paymentSuccess then
                    local vehicleData = getVehicleDataFromCache(data.id)
                    vehicleData.needRepair = false
                end

                m.SetGarageDisplay(true, nil, true, true)

                cb({
                    sucess = paymentSuccess,
                    cooldown = waitTime or 0
                })
            end, data.id, paymentMethod, false)
        end, true, true)
    end,
    ["garage_impoundPaid"] = function(data, cb)
        local vehId = data.id
        local outIndex = m.GetFreeOutIndex(m.currentPound.outCoords)
        if outIndex == -1 then
            GAME.Notification("Aucun emplacement de sortie disponible")
            cb({ success = false })
            return
        end

        local vehicleData = getVehicleDataFromCache(vehId)

        m.SetGarageDisplay(false, nil, true, true)

        paymentGateway.OpenPaymentMenu(vehicleData.impoundFee, true, nil, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:EmitServer('getVehicleBack', paymentMethod, data.id, outIndex, m.currentPound.type, m.currentSelectedGarageId == "character", m.currentPound.id)

            cb({ sucess = true })
            m.SetGarageDisplay(true, nil, true, true)
        end, true, true)
    end,
    ['garage_selectVehicleList'] = function(data, cb)
        m.HideVehiclePreview()

        local garage = m.currentPound or m.currentGarage
        m.currentSelectedGarageId = data.garageId
        local garageTypeName = m.currentPound and m.IMPOUNDS_TYPES_LIST[garage.type] or m.GARAGES_TYPES_LIST[garage.type]

        m.currentGaragesList = m.GetCharacterAvailableGarages(garage.type, garage.isCayo, m.currentPound ~= nil)
        m.garageVehiclesCache = m.GetGarageVehicles(garage.type, m.currentPound ~= nil, m.currentSelectedGarageId, garage.isCayo, garage.onlyHelicopter)

        local canManageGarage = nil

        if m.currentPound == nil then
            canManageGarage = m.currentSelectedGarageId == "character" or m.CanPlayerManageGarageVehicles(m.currentSelectedGarageId)
        end

        cb({
            type = garageTypeName,
            selectedGarageId = m.currentSelectedGarageId,
            garages = m.currentGaragesList,
            vehicles = m.garageVehiclesCache,
            canManageGarage = canManageGarage,
            createKeyPrice = m.currentPound == nil and m.createKeyPrice or nil,
            changeLockPrice = m.currentPound == nil and m.changeLockPrice or nil
        })
    end,
    ['garage_createNewKey'] = function(data, cb)
        if m.currentPound then
            return
        end

        local vehId = data.id
        m:EmitServer('createVehicleKey', nil, vehId, true)
        cb({ success = true })
    end,
    ['garage_changeVehicleLock'] = function(data, cb)
        if m.currentPound then
            return
        end

        local vehId = data.id
        m:EmitServer('updateVehicleLock', nil, vehId, true)
        cb({ success = true })
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.UiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)

SEED.On('playerSpawned', function()
    local savedIds = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey('garageFavoriteVehicles'))

    for _, id in pairs(savedIds and json.decode(savedIds) or {}) do
        favoriteVehicles[id] = true
    end
end)
