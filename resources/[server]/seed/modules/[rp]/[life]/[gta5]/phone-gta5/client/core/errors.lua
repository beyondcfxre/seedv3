--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('logError', function(_, cb)
    local wasOpen = m.phoneState.open

    m.impl.OnDeath()

    if wasOpen then
        m.impl.ToggleOpen(true)
    end

    Wait(5000)

    local sendNotification = m.impl.SendNotification
    if sendNotification then
        sendNotification({
            app = 'Settings',
            title = i18n("phone_crash_title"),
            content = i18n("phone_crash_content"),
        })
    end

    cb('ok')
end)
