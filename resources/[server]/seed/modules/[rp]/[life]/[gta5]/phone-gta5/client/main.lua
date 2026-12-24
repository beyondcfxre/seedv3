--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local function getPhoneItemFromPhoneNumber(inventory, phoneNumber)
    local invItems = inventory.items

    for i = 1, #invItems do
        local invItem = invItems[i]

        if invItem.name == 'iphone' and invItem.extra.n == phoneNumber then
            return invItem
        end
    end

    return nil
end

m.GetPhoneItemFromPhoneNumber = getPhoneItemFromPhoneNumber
