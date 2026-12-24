--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local shop = Modules.Get("shop")
local CFG <const> = shop:CFG() or {}

CFG.PlayTimeToUnlockCases = 1 * 60 * 60 * 1000

CFG.Notifications = {
    CloseWithoutPurchaseDelay = 10 * 60 * 1000,

    FirstNotificationDelay = 20 * 60 * 1000,

    NotificationCooldown = 2 * 60 * 60 * 1000,

}

shop:CFG(CFG)
