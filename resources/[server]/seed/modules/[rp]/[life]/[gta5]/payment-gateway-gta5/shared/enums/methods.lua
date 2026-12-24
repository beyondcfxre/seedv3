--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("payment-gateway-gta5")

local Methods <const> = {
    CASH = 1,
    CREDIT_CARD = 2,
    SOCIETY_ACCOUNT = 3,
    DIRTY = 4
}

m.Methods = Methods