--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local PropertyPlayerPermission = PropertyPlayerPermission
local PropertyType = PropertyType
local PropertyZone = PropertyZone
local PropertyState = PropertyState

PropertiesBlipScale = 0.65
PropertyDefaultStashMaxWeight = 200
PropertyPrivateStashMaxWeight = 100

PropertyDefaultStashSlots = 50
PropertyPrivateStashSlots = 30

PropertyPinChangeCooldown = 30 * 1000
PropertyPinTryCooldown = 10 * 1000
PropertyDoorBellVolume = 0.25
PropertyDefaultLocationDuration = 24 * 60 * 60
PropertyDefaultFurnitureLimit = 5
PropertyFurnituresLimitPerRank = {
    ['vip'] = 40,
    ['vip+'] = 100,
    ['mvp'] = 140,
    ['elite'] = 200,
    ['prestige'] = 280
}

EmergencyEntryDuration = 30 * 60 * 1000
RentalMinDays = 1
RentalMaxDays = 30
PropertyRentalGracePeriodDays = 7
PropertyRentalReminderInterval = 24 * 60 * 60
PropertyRentalExtensionSocietyShare = 2

CanStealVehiclesToGarage = true
RestartResetStolenVehicles = true
ResetStolenVehiclesToImpound = false

StashesMaxWeightMultiplierPerRank = {
    ['vip'] = 1.5,
    ['vip+'] = 2.0,
    ['mvp'] = 2.0,
    ['elite'] = 2.0,
    ['prestige'] = 2.0
}

BurglaryLockpick = { maxAttempts = 3, baitingChance = 5, gap = 8 }
BurglarySearchDuration = 15 * 1000
BurglaryCooldown = 60 * 60
BurglaryPoliceAmountRequired = 0
BurglaryInfluencePoints = 100
BurglarySearchMaxDistance = 3.0
BurglaryFurnitureClearance = 1.5

BurglaryLoot = {
    { item = "cs_molette", chance = 20, amount = { min = 1, max = 1 }, resalePrice = 800 },
    { item = "cs_paracetamol", chance = 50, amount = { min = 1, max = 1 }, resalePrice = 50 },
    { item = "notepad", chance = 30, amount = { min = 1, max = 1 }, resalePrice = 150 },
    { item = "iphone", chance = 10, amount = { min = 1, max = 1 }, resalePrice = 4000 },
    { item = "radio", chance = 20, amount = { min = 1, max = 1 }, resalePrice = 1000 },
    { item = "binoculars", chance = 10, amount = { min = 1, max = 1 }, resalePrice = 1500 },
    { item = "broken_laptop", chance = 15, amount = { min = 1, max = 1 }, resalePrice = 2000 },
    { item = "cigarette_pack", chance = 25, amount = { min = 1, max = 1 }, resalePrice = 200 },
    { item = "cs_tableau", chance = 8, amount = { min = 1, max = 1 }, resalePrice = 8000 },
    { item = "robbed_gold_necklace", chance = 10, amount = { min = 1, max = 1 }, resalePrice = 30000 },
    { item = "cs_bague", chance = 8, amount = { min = 1, max = 1 }, resalePrice = 15000 },
    { item = "cs_rubis1", chance = 8, amount = { min = 1, max = 1 }, resalePrice = 10000 },
    { item = "cs_rubis", chance = 10, amount = { min = 1, max = 1 }, resalePrice = 6000 },
    { item = "cs_diambrut", chance = 6, amount = { min = 1, max = 1 }, resalePrice = 12000 },
    { item = "diamond_vvs", chance = 4, amount = { min = 1, max = 1 }, resalePrice = 40000 },
    { item = "cs_piecedor", chance = 15, amount = { min = 1, max = 1 }, resalePrice = 3000 },
    { item = "cs_livreanc", chance = 8, amount = { min = 1, max = 1 }, resalePrice = 5000 },
    { item = "minerai_emeraude", chance = 5, amount = { min = 1, max = 1 }, resalePrice = 7000 },
    { item = "robbed_watch", chance = 12, amount = { min = 1, max = 1 }, resalePrice = 18000 },
    { item = "weapon_crowbar", chance = 10, amount = { min = 1, max = 1 }, resalePrice = 450, prop = "w_me_crowbar" },
    { item = "weapon_hammer", chance = 20, amount = { min = 1, max = 1 }, resalePrice = 400, prop = "w_me_hammer" },
    { item = "cs_moulage24k", chance = 5, amount = { min = 1, max = 1 }, resalePrice = 12000 },
    { item = "cs_orfondu24k", chance = 5, amount = { min = 1, max = 1 }, resalePrice = 20000 }
}

AlarmInstallDuration = 20 * 1000
AlarmPropModel = "prop_ld_alarm_alert"
AlarmBlipRadius = 80.0
AlarmBlipDuration = 5 * 60 * 1000

PropertyIllegalSlots = {
    { type = PropertyType.APARTMENT, slots = 2 },
    { type = PropertyType.HOUSE, slots = 4 },
    { type = PropertyType.FACILITY, slots = 4 }
}

PropertyHQIllegalRadius = 50.0

AttackBlipName = "Attaque en cours"
AttackBlipColour = 33

TerritoryAttackAdvantage = 0.75
AttackInZoneTime = DEV and 30 or 20 * 60
AttackDuration = DEV and 1 * 60 or 40 * 60
CrewAttackCooldown = DEV and 30 or 4 * 60 * 60
AttackCooldown = DEV and 30 or 12 * 60 * 60
AttackersCheckDelay = 5 * 1000
AttackMaxDistanceFromDoor = 5.0
AttackMinDefendersOnline = DEV and 0 or 3

ScriptedProperties = {
    ["new_player_gift_apartment_building"] = {
        type = PropertyType.BUILDING,
        extra = {
            rpId = "Templar Hotel",
            streetPrefix = "Mission Row",
            capacity = -1,
            coords = vector3(290.842, -1095.019, 28.412),
            scriptedProperty = true,
            showOwnedOnly = true
        },
        state = PropertyState.FOR_SALE
    }
}

PropertyFreeRoom = {
    buildingId = "new_player_gift_apartment_building",
    type = PropertyType.APARTMENT,
    interior = "apartment_single_bedroom"
}

Zones = {
    [PropertyZone.DOOR] = {
        interactText = "leave",
        colour = 2,
        blip = {
            name = "property_door_zone",
            sprite = 126,
        },
    },
    [PropertyZone.GARAGE_DOOR] = {
        interactText = "leave",
        colour = 2,
        blip = {
            name = "property_door_zone",
            sprite = 357,
        },
    },
    [PropertyZone.GARAGE_ELEVATOR] = {
        interactText = "use_the_elevator",
        colour = 2,
        blip = {
            name = "property_garage_elevator_zone",
            sprite = 357,
        },
    },
    [PropertyZone.STASH] = {
        interactText = "open_safe",
        colour = 6,
        restrictedTo = {
            PropertyPlayerPermission.GUEST,
            PropertyPlayerPermission.MEMBER,
            PropertyPlayerPermission.EMERGENCY_SERVICE,
            PropertyPlayerPermission.ROOMMATE,
            PropertyPlayerPermission.OWNER,
            PropertyPlayerPermission.STAFF
        },
        blip = {
            name = "safe",
            sprite = 568,
        },
    },
    [PropertyZone.CLOTHES] = {
        interactText = "change_outfit",
        colour = 7,
        restrictedTo = {
            PropertyPlayerPermission.GUEST,
            PropertyPlayerPermission.MEMBER,
            PropertyPlayerPermission.ROOMMATE,
            PropertyPlayerPermission.OWNER,
            PropertyPlayerPermission.STAFF
        },
        blip = {
            name = "property_clothes_zone",
            sprite = 73,
        },
    },
    [PropertyZone.MANAGE] = {
        interactText = "manage_property",
        colour = 5,
        restrictedTo = {
            PropertyPlayerPermission.ROOMMATE,
            PropertyPlayerPermission.OWNER,
            PropertyPlayerPermission.STAFF
        },
        blip = {
            name = "property_management_zone",
            sprite = 606,
        }
    }
}
