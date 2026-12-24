--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gifts-system')

local CFG <const> = {}

CFG.Enabled = true

CFG.GiftCooldown = DEV and 1 or 24 * 60 * 60

CFG.GiftMax = 7

CFG.GiftRewards = {
    [1] = { type = 'currency', info = { name = 'cash', amount = 15000 }, icon = 'https://cdn.slanting.io/global/unityrp/inventory-items/gta5/cash.png' },
    [2] = { type = 'item', info = { name = 'lucky_scratch', amount = 2 } },
    [3] = { type = 'item', info = { name = 'booster-pack', amount = 1 } },
    [4] = {
        rewards = {
            { type = 'item', info = { name = 'weapon_petrolcan', amount = 1, options = { extra = { litters = 20 } } } },
            { type = 'item', info = { name = 'repairkit', amount = 2 } },
        }
    },
    [5] = {
        rewards = {
            { type = 'item', info = { name = 'farm_boost_potion_t1', amount = 1 } },
            { type = 'currency', info = { name = 'cash', amount = 20000 }, icon = 'https://cdn.slanting.io/global/unityrp/inventory-items/gta5/cash.png' },
        }
    },
    [6] = { type = 'server_rank.add', info = { name = 'vip_limited', duration = 2 * 24 * 60 * 60 }, icon = 'https://cdn.slanting.io/global/unityrp/misc/gifts/gift_vip_limited.png' },
    [7] = { type = 'item', info = { name = 'farm_boost_potion_t2', amount = 1 } },
}

CFG.AlreadyOwnAddonGroupCompensation = 200

m:CFG(CFG)
