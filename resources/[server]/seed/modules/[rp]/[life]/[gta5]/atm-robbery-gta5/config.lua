--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

RewardAmount = { min = 6800, max = 7400 }
InfluencePoints = 50
RobbingDisabledDuration = 1.5 * 60 * 60 * 1000

RobberyPoliceAmountRequired = CHECK_SERVER_ID("unity_legacy") and 2 or 5
AtmUnavailableDuration = 30 * 60 * 1000
EnableCamera = false
EnablePoliceAlert = not CHECK_SERVER_ID("unity")

CashBundlesCount = 6
CashPickupDuration = 2 * 60 * 1000 
