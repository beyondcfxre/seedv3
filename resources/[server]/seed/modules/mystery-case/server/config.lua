--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

MysteryCases = {
    {
        type = 'basic',
        label = 'Caisse mystère',
        price = 2500,
        item = 'mystery_case',
        keyItem = 'mystery_case_key',
        prizes = {
            {
                type = 'currency',
                name = 'cash',
                amount = 2500,
                label = '2 500 $',
                chance = 40,
            },
            {
                type = 'item',
                name = 'lucky_scratch',
                amount = 2,
                label = '2 cartes à gratter',
                chance = 30,
            },
            {
                type = 'item',
                name = 'booster-pack',
                amount = 1,
                label = '1 booster pack',
                chance = 20,
            },
            {
                type = 'token',
                name = 'shop_tokens',
                amount = 50,
                label = '50 jetons',
                chance = 10,
            },
        },
    },
}
