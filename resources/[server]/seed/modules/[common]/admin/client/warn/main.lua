--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')
local CFG = m:CFG()
local ui = Modules.Get('ui')

m:OnNet('showPopupWarning', function(message, reason)
    ui.ShowPopupWarning(message, reason)
end)

m:OnNet('showWarnUI', function(accountId, accountName, accountWarns)
    m.ShowWarnFrame(accountId, accountName, accountWarns)
end)

m:OnNet('setWarns', function(warns)
    m.warns = {}

    for i = 1, #warns do
        local warn = warns[i]

        m.warns[warn.id] = warn
    end
end)

m:OnNet('warnRemoved', function(warnId)
    if not m.warns[warnId] then
        return
    end

    m.warns[warnId] = nil
end)

m:OnNet('warnAdded', function(warn)
    if m.warns[warn.id] then
        return
    end

    m.warns[warn.id] = warn
end)

m:OnNet('warnUpdated', function(warn)
    if not m.warns[warn.id] then
        return
    end

    m.warns[warn.id] = warn
end)