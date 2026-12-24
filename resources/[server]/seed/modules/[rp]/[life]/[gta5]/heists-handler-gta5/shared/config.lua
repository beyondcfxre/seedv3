--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.RegenerationDelay = 1000 * 60 * 30
CFG.RewardedCurrency = IS_PROJECT_ATTRIBUTE('wl') and 'cash' or 'black_cash'

Modules.Get('heists-handler-gta5'):CFG(CFG)