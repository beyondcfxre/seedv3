--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not Modules.Get('gifts-system'):CFG().Enabled then
    return
end

local m = iAm('gifts-system')

local rewardItemIcons = {}

function m.GetGiftRewardIcon(giftRewardCfg)
    if giftRewardCfg.rewards then
        return giftRewardCfg.icon or m.GetGiftRewardIcon(giftRewardCfg.rewards[1])
    end

    if giftRewardCfg.type == 'item' then
        local name = giftRewardCfg.info.name
        local giftItem = SEED.GetItem(name)

        return rewardItemIcons[name] or (giftItem and giftItem.icon) or giftRewardCfg.icon or 'package'
    end

    return giftRewardCfg.icon or 'package'
end

m:OnNet('setGiftData', function(giftsClaimedCount, timeRemainingNextGift, itemIcons)
    rewardItemIcons = itemIcons or {}
    m.SetGiftsData(giftsClaimedCount, timeRemainingNextGift)
end)
