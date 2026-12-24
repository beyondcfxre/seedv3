--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

StatusesConsumption = {
    ['hunger'] = 0.6,
    ['thirst'] = 1.2,
    ['alcohol'] = 18,
    ['chakra'] = 0,
    ['stamina'] = 0,
    ['life'] = 0
}

StatusesConsumptionBoostLevelPercentages = {
    ['hunger'] = { level1 = 75, level2 = 50, level3 = 25 },
    ['thirst'] = { level1 = 75, level2 = 50, level3 = 25 }
}

MinAlcoholEffectValue = 30

MinFirstFoodEffectValue = 20
FirstEffectCamShakeIntensity = 2.0

MinSecondFoodEffectValue = 0

if CHECK_SERVER_ID("hurricane") then
    VendingMachineSodaPrice = 1300
else
    VendingMachineSodaPrice = 400
end

VendingMachineSodaThirst = 40

SprintDrainMs = 10000
SprintRefillMs = 18000
SprintRefillDelayMs = 800
SprintUnlockLevel = 25
ClimbCost = 15
JumpCost = 15
BreathDrainMs = 10000
BreathRefillMs = 18000
PunchCost = 15
SprintPunchCost = 45
MeleeRefillDelayMs = 1500
MeleeRefillMs = 5000