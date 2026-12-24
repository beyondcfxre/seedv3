--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

AutoRepairPrice = 5000
AutoRepairTime = 60 * 60
if DEV then
    AutoRepairTime = 5
end

KeyCreationPrice = 250
UpdateLockPrice = 500

ImpoundFeeVehiclePricePercentage = 1
ImpoundFeeMaxPrice = 50000
ImpoundFeeMultipliersPerRank = {
    ['vip'] = 1.0,
    ['vip+'] = 0.9,
    ['mvp'] = 0.7,
    ['elite'] = 0.5,
    ['prestige'] = 0.5
}

Blip = {
    sprite = 50,
    name = i18n('public_garage')
}

ImpoundBlip = {
    sprite = 67,
    name = i18n('vehicles_pound')
}

BoatBlip = {
    sprite = 356,
    name = i18n("public_boat_garage")
}

AircraftBlip = {
    sprite = 359,
    name = i18n("public_aircraft_garage")
}

HelicopterBlip = {
    sprite = 360,
    name = i18n("public_helipad")
}

BoatImpoundBlip = {
    sprite = 410,
    name = i18n("boats_pound")
}

AircraftImpoundBlip = {
    sprite = 90,
    name = i18n("aircrafts_pound")
}

MinVehicleEngineHealthRequireRepair = 301.0

MinGetBackDistance = 100.0

ImpoundWait = 0
