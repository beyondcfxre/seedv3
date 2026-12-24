--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("car-rental-gta5")

local ui = Modules.Get("ui")

local paymentGateway = Modules.Get("payment-gateway-gta5")

local eco = Modules.Get("economy")

local session = nil

local eVC = rageE.VehicleClass
local classLabels = {
    [eVC.COMPACT] = "compact",
    [eVC.SEDAN] = "sedan",
    [eVC.SUV] = "suv",
    [eVC.COUPE] = "coupe",
    [eVC.MUSCLE] = "muscle",
    [eVC.SPORT_CLASSIC] = "classic",
    [eVC.SPORT] = "sports",
    [eVC.SUPER] = "super",
    [eVC.MOTORCYCLE] = "motorcycle",
    [eVC.OFF_ROAD] = "off_road",
    [eVC.VAN] = "van",
    [eVC.CYCLE] = "bicycle",
    [eVC.BOAT] = "boat",
}

local classDescriptions = {
    [eVC.COMPACT] = "car_rental_class_compact_description",
    [eVC.SEDAN] = "car_rental_class_sedan_description",
    [eVC.SUV] = "car_rental_class_suv_description",
    [eVC.COUPE] = "car_rental_class_coupe_description",
    [eVC.MUSCLE] = "car_rental_class_muscle_description",
    [eVC.SPORT_CLASSIC] = "car_rental_class_sport_classic_description",
    [eVC.SPORT] = "car_rental_class_sport_description",
    [eVC.SUPER] = "car_rental_class_super_description",
    [eVC.MOTORCYCLE] = "car_rental_class_motorcycle_description",
    [eVC.OFF_ROAD] = "car_rental_class_off_road_description",
    [eVC.VAN] = "car_rental_class_van_description",
    [eVC.CYCLE] = "car_rental_class_cycle_description",
    [eVC.BOAT] = "car_rental_class_boat_description",
}

local function buildVehicles(rental)
    local vehicles = {}

    for i = 1, #rental.vehicles do
        local vehicleCfg = rental.vehicles[i]
        local basePrice = eco.SA(vehicleCfg.price, eco.AT.LIFE_COSTS)
        local modelHash = GetHashKey(vehicleCfg.model)
        local classId = GetVehicleClassFromName(modelHash)

        vehicles[i] = {
            id = tostring(i),
            name = GetLabelText(GetDisplayNameFromVehicleModel(modelHash)),
            category = classLabels[classId] and i18n(classLabels[classId]),
            description = classDescriptions[classId] and i18n(classDescriptions[classId]),
            pricePerDay = math.floor(basePrice + 0.5),
            image = ("https://docs-backend.fivem.net/vehicles/%s.webp"):format(vehicleCfg.model),
        }
    end

    return vehicles
end

local function applyVehicleColor(vehicle, hex)
    SetVehicleModKit(vehicle, 0)
    SetVehicleCustomPrimaryColour(vehicle, tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16))
end

function m.OpenCarRentalUI(rental)
    if session then
        return
    end

    rental.npc:SetFocused(true)

    session = { npc = rental.npc, rental = rental }

    ui.vueUi:SendMessage({
        action = "vehicleRental_setInterfaceData",
        data = {
            vehicles = buildVehicles(rental),
        },
    })

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "vehicleRental", data = { visible = true } })

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    ui.vueUi:Focus(true, false)
end

function m.CloseCarRentalUI(rental)
    if not session or (rental and session.rental ~= rental) then
        return
    end

    local npc = session.npc
    session = nil

    npc:SetFocused(false)

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "vehicleRental", data = { visible = false } })
    ui.vueUi:Unfocus()
end

local function rent(data)
    if not session then
        return
    end

    local rental = session.rental
    local paymentMethod = data.paymentMethod or paymentGateway.Methods.CASH
    local vehicleIndex = tonumber(data.vehicleId)
    local npc = session.npc

    m:EmitServerCb("rent", function(errorKey, vehicleNet, vehiclePrice)
        if errorKey then
            GAME.Notification(i18n(errorKey))
            npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")

            return
        end

        local vehicle = GAME.GetEntityFromNetworkId(vehicleNet)
        GAME.TaskWarpPedIntoVehicle(CPlayer().Ped, vehicle, -1)
        applyVehicleColor(vehicle, data.colorHex)

        npc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")

        GAME.Notification(i18n("rented_vehicle_for", SEED.LocalizeCurrency(vehiclePrice, "cash", true)))
        m.CloseCarRentalUI()
    end, paymentMethod, rental.id, vehicleIndex)
end

local UiReceivers = {
    ["vehicleRental_rent"] = function(data, cb)
        rent(data)
        cb({})
    end,

    ["vehicleRental_hideUI"] = function(_, cb)
        m.CloseCarRentalUI()
        cb({})
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
