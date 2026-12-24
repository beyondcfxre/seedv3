--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local BasketIds = BasketIds

if MAP == 'gta5' then
    if CHECK_SERVER(eServerType.HURRICANE) then
        MakeupShop = {
            vec3(-811.563, -181.560, 36.569)
        }
    else
        MakeupShop = {
            vec3(456.009, -1796.805, 27.789)
        }
    end
elseif MAP == 'london' then
    MakeupShop = {
        vec3(1084.988, 370.996, 5.00),
        vec3(-1467.814, 2070.115, 7.70)
    }
elseif MAP == 'ninja' then
    MakeupShop = {
    }
end

MakeupShopPrices = {
    [BasketIds.EYE_COLOR] = 200,
    [BasketIds.EYEBROWS] = 250,
    [BasketIds.EYEBROWS_COLOR] = 275,
    [BasketIds.MAKEUP] = 450,
    [BasketIds.LIPSTICK] = 325,
    [BasketIds.BLUSH] = 400,
}
