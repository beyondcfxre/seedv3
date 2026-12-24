--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local IS_LEGACY <const> = CHECK_SERVER_ID("unity_legacy")
local MINUTE_SECONDS = 60

variables = {
    messageRetentionDays = 3,
    customerRetentionDays = 30,
    cashItem = "black_cash",

    minCopsForDeal = IS_LEGACY and 2 or 3,
    minDealsToCallCopsOnSale = 5,
    maxCustomersPerNetwork = 8,

    drugSaleAlertDuration = 15000,
    territoryPriceMultiplier = 1.2,
    territoryBonusXp = 34,
    territoryInfluencePerSale = 1,
    territoryInfluencePerSample = 1,

    chanceForFirstCustomerToAccept = 0.7,
    chanceForFirstCustomerToCallCops = 0.1,
    chanceForOtherCustomersToAccept = 0.5,
    chanceForOtherCustomersToCallCops = 0.15,
    chanceForCustomerToCallCopsOnSale = 0.05,

    customerSatisfactionPercentIncrease = 18,
    customerSatisfactionPercentDecrease = -12,
    customerSatisfactionPercentDecreaseInactive = -0.8,

    bulkCustomerNoticeIntervalSecs = 24 * 60 * 60,
    bulkCustomerSatisfactionPercentIncrease = 10,
    bulkCustomerSatisfactionPercentDecrease = -20,
    bulkCustomerDealAmountMultiplier = 10,

    timeForBulkCustomerNetworkTimeout = 2 * 60 * MINUTE_SECONDS,
    timeForIntroduction = 15,
    timeForFirstDeal = MINUTE_SECONDS,
    timeToHonorDeal = 6 * MINUTE_SECONDS,
    timeToAnswerDeal = 5 * MINUTE_SECONDS,
    timeBetweenCustomerDeals = {
        min = 11 * MINUTE_SECONDS,
        max = 14 * MINUTE_SECONDS,
    },

    networkDealProposalCooldown = {
        min = 2.0 * MINUTE_SECONDS,
        max = 3.5 * MINUTE_SECONDS,
    },
}

customerNames = {
    femaleNames = {
        "Emma", "Olivia", "Sophia", "Isabella", "Ava",
        "Mia", "Charlotte", "Amelia", "Harper", "Evelyn",
        "Abigail", "Emily", "Elizabeth", "Mila", "Ella",
        "Avery", "Sofia", "Camila", "Aria", "Scarlett",
        "Victoria", "Madison", "Luna", "Grace", "Chloe",
        "Hannah", "Layla", "Lillian", "Addison", "Aubrey",
        "Ellie", "Stella", "Natalie", "Zoe", "Leah",
        "Hazel", "Violet", "Aurora", "Savannah", "Audrey",
        "Brooklyn", "Bella", "Claire", "Skylar", "Lucy",
        "Paisley", "Everly", "Anna", "Caroline", "Nova"
    },
    maleNames = {
        "Liam", "Noah", "Oliver", "Elijah", "William",
        "James", "Benjamin", "Lucas", "Henry", "Alexander",
        "Mason", "Michael", "Ethan", "Daniel", "Jacob",
        "Logan", "Jackson", "Sebastian", "Jack", "Aiden",
        "Owen", "Samuel", "Matthew", "Joseph", "Levi",
        "Mateo", "David", "John", "Wyatt", "Carter",
        "Julian", "Luke", "Grayson", "Isaac", "Jayden",
        "Ryan", "Hunter", "Gabriel", "Nathan", "Lincoln",
        "Christopher", "Joshua", "Andrew", "Theodore", "Charles",
        "Caleb", "Cooper", "Ezra", "Xavier", "Josiah"
    },
    lastNames = {
        "Smith", "Johnson", "Williams", "Brown", "Jones",
        "Miller", "Davis", "Garcia", "Rodriguez", "Wilson",
        "Martinez", "Anderson", "Taylor", "Thomas", "Hernandez",
        "Moore", "Martin", "Jackson", "Thompson", "White",
        "Lopez", "Lee", "Harris", "Clark", "Lewis",
        "Robinson", "Walker", "Perez", "Hall", "Young",
        "Allen", "Sanchez", "Wright", "King", "Scott",
        "Green", "Baker", "Adams", "Nelson", "Hill",
        "Ramirez", "Campbell", "Mitchell", "Roberts", "Carter",
        "Phillips", "Evans", "Turner", "Diaz", "Parker"
    }
}

networkLevels = {
    0,
    100,
    520,
    1517,
    3385,
    6445,
    11048,
    17565,
    26386,
    37922,
    52598,
    70854,
    93144,
    119937,
    151709,
    188950,
    232158,
    281840,
    338513,
    402698,
    474924,
}
