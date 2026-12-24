--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local CFG <const> = m:CFG()

function m.AddToFeed(label, delta, item)
    m.SendHud({
        action = "hud_pushItemEvent",
        item = {
            label = label,
            delta = delta,
            currency = item?.currency,
            icon = item?.icon,
            category = item?.category,
            extra = item?.extra,
            duration = CFG.FeedExpireDelay
        }
    })
end
