--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SaveInterval = 60 * 1000
HoldersRefreshInterval = 10 * 60 * 1000
SceneRadius = 150.0
SceneDuration = 10
MaxCrowd = 150
TruckerMinLoad = 900.0
TruckerModels = {
    [`pounder`] = true,
    [`pounder2`] = true,
    [`mule`] = true,
    [`mule2`] = true,
    [`mule3`] = true,
    [`mule4`] = true,
    [`benson`] = true,
    [`hauler`] = true,
    [`hauler2`] = true,
    [`phantom`] = true,
    [`phantom3`] = true,
    [`packer`] = true
}
PointOfInterestRadius = 30.0
AlertRadius = 150.0
MazeBankRoof = vec3(-75.0, -818.0, 326.0)

Rarity = {
    COMMON = 1,
    UNCOMMON = 2,
    RARE = 3,
    EPIC = 4,
    LEGENDARY = 5
}

Categories = {
    {
        id = "new",
        achievements = {
            { id = "welcome", icon = "hand", rarity = Rarity.COMMON },
            { id = "interim", icon = "briefcase", rarity = Rarity.COMMON },
            { id = "driverLicense", icon = "id-card", rarity = Rarity.COMMON },
            { id = "fuel", icon = "fuel", rarity = Rarity.COMMON },
            { id = "firstVehicle", icon = "car-front", rarity = Rarity.UNCOMMON },
            { id = "homeowner", icon = "house", rarity = Rarity.UNCOMMON },
            { id = "weaponLicense", icon = "badge-check", rarity = Rarity.UNCOMMON },
            { id = "firstFine", icon = "receipt", rarity = Rarity.COMMON },
            { id = "firstCarry", icon = "hand-helping", rarity = Rarity.COMMON },
            { id = "firstFish", icon = "fish-symbol", rarity = Rarity.COMMON }
        }
    },
    {
        id = "par",
        achievements = {
            { id = "seniority", icon = "hourglass", rarity = Rarity.LEGENDARY, tiers = { 10, 50, 150, 400, 1000 }, unit = "hours", scope = "account" },
            { id = "loyal", icon = "calendar-check", rarity = Rarity.LEGENDARY, tiers = { 3, 7, 14, 30, 60 }, unit = "days", scope = "account" },
            { id = "survivor", icon = "shield-plus", rarity = Rarity.EPIC, tiers = { 5, 12, 24, 48 }, unit = "hours" },
            { id = "legend", icon = "award", rarity = Rarity.LEGENDARY, tiers = { 10, 25, 50, 75, 100 }, unit = "percent", scope = "account" }
        }
    },
    {
        id = "veh",
        achievements = {
            { id = "mileage", icon = "gauge", rarity = Rarity.LEGENDARY, tiers = { 100, 500, 1500, 5000, 10000 }, unit = "km" },
            { id = "collector", icon = "warehouse", rarity = Rarity.LEGENDARY, tiers = { 2, 5, 15, 30, 50 } },
            { id = "speed", icon = "zap", rarity = Rarity.EPIC, tiers = { 150, 200, 250, 300 }, unit = "kmh" },
            { id = "cleanDriving", icon = "shield-check", rarity = Rarity.RARE, tiers = { 50 }, unit = "km" },
            { id = "stationsTour", icon = "map-pinned", rarity = Rarity.UNCOMMON, tiers = { 10 } },
            { id = "carpool", icon = "users", rarity = Rarity.RARE, tiers = { 10 } },
            { id = "freshPaint", icon = "paint-bucket", rarity = Rarity.COMMON },
            { id = "fullOptions", icon = "cog", rarity = Rarity.RARE },
            { id = "daredevil", icon = "flame", rarity = Rarity.COMMON },
            { id = "trucker", icon = "truck", rarity = Rarity.EPIC, tiers = { 1000 }, unit = "km" },
            { id = "carDealer", icon = "handshake", rarity = Rarity.UNCOMMON }
        }
    },
    {
        id = "srv",
        achievements = {
            { id = "onDuty", icon = "clock", rarity = Rarity.LEGENDARY, tiers = { 10, 50, 150, 400, 1000 }, unit = "hours" },
            { id = "busyWeek", icon = "calendar-days", rarity = Rarity.RARE, tiers = { 10, 20, 35 }, unit = "hours" },
            { id = "firstAid", icon = "briefcase-medical", rarity = Rarity.LEGENDARY, tiers = { 5, 25, 100, 250, 500 } },
            { id = "reviver", icon = "heart-pulse", rarity = Rarity.LEGENDARY, tiers = { 1, 10, 50, 150, 300 } },
            { id = "robberyAlert", icon = "siren", rarity = Rarity.LEGENDARY, tiers = { 5, 15, 30, 60, 100 } },
            { id = "seizures", icon = "package", rarity = Rarity.EPIC, tiers = { 1, 10, 50, 150 } },
            { id = "bigOperation", icon = "radio", rarity = Rarity.LEGENDARY, tiers = { 10, 20, 30 }, unit = "officers" },
            { id = "regularPatient", icon = "stethoscope", rarity = Rarity.EPIC, tiers = { 1, 5, 15, 30 } },
            { id = "closeCall", icon = "timer", rarity = Rarity.RARE, secret = true },
            { id = "mechanic", icon = "wrench", rarity = Rarity.LEGENDARY, tiers = { 10, 50, 150, 300, 600 } },
            { id = "cleaner", icon = "spray-can", rarity = Rarity.RARE, tiers = { 200 } },
            { id = "taxi", icon = "car-taxi-front", rarity = Rarity.LEGENDARY, tiers = { 10, 25, 75, 150, 300 } }
        }
    },
    {
        id = "eco",
        achievements = {
            { id = "firstSalary", icon = "money", rarity = Rarity.LEGENDARY, tiers = { 10000, 100000, 1000000, 5000000, 20000000 }, unit = "money" },
            { id = "wealth", icon = "landmark", rarity = Rarity.LEGENDARY, tiers = { 100000, 500000, 1500000, 5000000, 25000000 }, unit = "money" },
            { id = "spender", icon = "shopping-cart", rarity = Rarity.EPIC, tiers = { 1000000, 5000000, 20000000 }, unit = "money" },
            { id = "bigPurchase", icon = "shopping-bag", rarity = Rarity.UNCOMMON },
            { id = "jobless", icon = "clipboard-list", rarity = Rarity.LEGENDARY, tiers = { 10000, 50000, 150000, 500000, 1000000 }, unit = "money" },
            { id = "jackOfAllTrades", icon = "shuffle", rarity = Rarity.RARE, tiers = { 1, 2, 4 } },
            { id = "versatile", icon = "layers", rarity = Rarity.EPIC, tiers = { 3 } },
            { id = "firstEmployee", icon = "user-plus", rarity = Rarity.LEGENDARY, tiers = { 1, 5, 15, 30, 50 } },
            { id = "hive", icon = "building", rarity = Rarity.LEGENDARY, tiers = { 5, 10, 15, 20 } },
            { id = "tradeKing", icon = "arrow-left-right", rarity = Rarity.EPIC, tiers = { 10, 50, 150, 500 } },
            { id = "businessman", icon = "briefcase-business", rarity = Rarity.LEGENDARY },
            { id = "generous", icon = "gift", rarity = Rarity.UNCOMMON },
            { id = "godfather", icon = "hand-coins", rarity = Rarity.EPIC, tiers = { 10 } },
            { id = "shopsTour", icon = "store", rarity = Rarity.UNCOMMON, tiers = { 10 } },
            { id = "droneDelivery", icon = "drone", rarity = Rarity.RARE, tiers = { 1, 10, 50 } },
            { id = "decorator", icon = "sofa", rarity = Rarity.EPIC, tiers = { 10, 25, 50, 100 } },
            { id = "bigEater", icon = "utensils", rarity = Rarity.EPIC, tiers = { 1, 5, 10, 25 } }
        }
    },
    {
        id = "ill",
        achievements = {
            { id = "lockpicker", icon = "key-round", rarity = Rarity.LEGENDARY, tiers = { 5, 15, 40, 75, 150 } },
            { id = "teamHeist", icon = "drama", rarity = Rarity.LEGENDARY, tiers = { 1, 5, 15, 30, 60 } },
            { id = "heistOfTheCentury", icon = "vault", rarity = Rarity.LEGENDARY, tiers = { 6 } },
            { id = "allTheWay", icon = "flag", rarity = Rarity.LEGENDARY, tiers = { 10, 25, 50, 100, 200 } },
            { id = "dealer", icon = "pill", rarity = Rarity.LEGENDARY, tiers = { 25, 100, 300, 600, 1000 } },
            { id = "trusted", icon = "user-check", rarity = Rarity.EPIC, tiers = { 5, 15, 30, 50 } },
            { id = "persistent", icon = "rotate-ccw", rarity = Rarity.RARE },
            { id = "threeInARow", icon = "repeat", rarity = Rarity.RARE },
            { id = "groceryStores", icon = "shopping-basket", rarity = Rarity.EPIC, tiers = { 1, 5, 25, 50 } },
            { id = "cleanJob", icon = "feather", rarity = Rarity.RARE },
            { id = "noOneLeftBehind", icon = "heart-handshake", rarity = Rarity.EPIC },
            { id = "bigScore", icon = "coins", rarity = Rarity.EPIC },
            { id = "elusive", icon = "ghost", rarity = Rarity.RARE },
            { id = "atmBreaker", icon = "credit-card", rarity = Rarity.EPIC, tiers = { 5, 25, 50, 100 } },
            { id = "diamondKing", icon = "diamond", rarity = Rarity.LEGENDARY, tiers = { 1, 5, 15, 30 } },
            { id = "launderer", icon = "washing-machine", rarity = Rarity.EPIC, tiers = { 100000, 500000, 1000000, 5000000 }, unit = "money" },
            { id = "containerLooter", icon = "container", rarity = Rarity.EPIC, tiers = { 5, 25, 50, 100 } }
        }
    },
    {
        id = "ter",
        achievements = {
            { id = "crewLeader", icon = "megaphone", rarity = Rarity.EPIC, tiers = { 7, 30, 60 }, unit = "days" },
            { id = "territoryWar", icon = "combat", rarity = Rarity.EPIC, tiers = { 1, 5, 15, 30 } },
            { id = "conqueror", icon = "castle", rarity = Rarity.LEGENDARY, tiers = { 1, 5, 15 } },
            { id = "baron", icon = "map", rarity = Rarity.LEGENDARY, tiers = { 2, 3, 5 } },
            { id = "reign", icon = "crown", rarity = Rarity.LEGENDARY, tiers = { 7, 14, 30 }, unit = "days" }
        }
    },
    {
        id = "lab",
        achievements = {
            { id = "firstLab", icon = "flask-conical", rarity = Rarity.COMMON },
            { id = "chemist", icon = "test-tube", rarity = Rarity.LEGENDARY, tiers = { 1, 50, 100, 200, 500 } },
            { id = "allRecipes", icon = "book-open", rarity = Rarity.EPIC, tiers = { 4 } },
            { id = "assault", icon = "bomb", rarity = Rarity.EPIC, tiers = { 1, 5, 10, 25 } },
            { id = "labsTour", icon = "route", rarity = Rarity.RARE, tiers = { 5 } },
            { id = "cleanOperation", icon = "sparkles", rarity = Rarity.EPIC },
            { id = "bastion", icon = "shield", rarity = Rarity.EPIC, tiers = { 1, 5, 15 } }
        }
    },
    {
        id = "soc",
        achievements = {
            { id = "addressBook", icon = "book-user", rarity = Rarity.EPIC, tiers = { 10, 50, 150 } },
            { id = "partyGoer", icon = "party-popper", rarity = Rarity.LEGENDARY, tiers = { 1, 3, 10, 20, 40 } },
            { id = "alwaysRp", icon = "theater", rarity = Rarity.LEGENDARY },
            { id = "organizer", icon = "clipboard-check", rarity = Rarity.LEGENDARY, tiers = { 25, 50, 100 }, unit = "players" },
            { id = "bigScene", icon = "clapperboard", rarity = Rarity.LEGENDARY, tiers = { 30, 60, 100 }, unit = "players" },
            { id = "undefeated", icon = "trophy", rarity = Rarity.LEGENDARY },
            { id = "photographer", icon = "camera", rarity = Rarity.EPIC, tiers = { 5, 25, 75, 150 } },
            { id = "armWrestling", icon = "biceps-flexed", rarity = Rarity.EPIC, tiers = { 1, 5, 15, 40 } }
        }
    },
    {
        id = "cas",
        achievements = {
            { id = "regular", icon = "spade", rarity = Rarity.RARE, tiers = { 3, 10, 25 }, unit = "days" },
            { id = "lucky", icon = "clover", rarity = Rarity.RARE, tiers = { 5, 25, 100 } },
            { id = "jackpot", icon = "cherry", rarity = Rarity.EPIC, tiers = { 100000, 250000, 500000, 1000000 }, unit = "chips" },
            { id = "masterStroke", icon = "dices", rarity = Rarity.EPIC },
            { id = "highRoller", icon = "trending-up", rarity = Rarity.RARE, secret = true },
            { id = "badLuck", icon = "trending-down", rarity = Rarity.EPIC, secret = true }
        }
    },
    {
        id = "exp",
        achievements = {
            { id = "angler", icon = "fish", rarity = Rarity.RARE, tiers = { 25, 100, 300 } },
            { id = "masterAngler", icon = "shell", rarity = Rarity.LEGENDARY, tiers = { 15 } },
            { id = "hunter", icon = "rabbit", rarity = Rarity.LEGENDARY, tiers = { 5, 20, 50, 100, 200 } },
            { id = "treasureHunter", icon = "gem", rarity = Rarity.EPIC, tiers = { 1, 5, 15 } },
            { id = "globetrotter", icon = "globe", rarity = Rarity.RARE, tiers = { 25 } },
            { id = "hiker", icon = "footprints", rarity = Rarity.LEGENDARY, tiers = { 1, 5, 15, 30, 50 }, unit = "km" },
            { id = "unitySecret", icon = "egg", rarity = Rarity.LEGENDARY, tiers = { 1, 3, 5, 6 }, secret = true },
            { id = "notSupposedToBeHere", icon = "eye-off", rarity = Rarity.EPIC, secret = true },
            { id = "perfectLanding", icon = "plane-landing", rarity = Rarity.RARE, secret = true }
        }
    },
    {
        id = "evt",
        achievements = {
            { id = "orbis", icon = "orbit", rarity = Rarity.LEGENDARY, tiers = { 1, 3, 5, 6 }, legacy = true },
            { id = "sixYears", icon = "cake", rarity = Rarity.EPIC, legacy = true }
        }
    }
}

LegacyItems = {
    orbis_genese = "evt:orbis",
    orbis_lueur = "evt:orbis",
    orbis_braise = "evt:orbis",
    orbis_mue = "evt:orbis",
    orbis_zenith = "evt:orbis",
    orbis_augure = "evt:orbis",
    weapon_6yearbat = "evt:sixYears"
}
