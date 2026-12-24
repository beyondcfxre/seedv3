--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ui')

function m.SendMessage(action, data, page)
    data = data or {}
    data.action = page and ('%s_%s'):format(page, action) or action

    if not m.frame then
        m.pendingMessages[#m.pendingMessages + 1] = data
        return
    end

    m.frame:SendMessage(data)
end

function m.SetCurrentPage(page, dontReplicate)
    local previousPage = m.frameCurrentPage
    m.frameCurrentPage = page

    if not dontReplicate then
        m.frame:SendMessage({ action = 'setCurrentPage', page = page or '' })
    end

    m:Emit('currentPageChanged', page, previousPage)
end

function m.GetCurrentPage()
    return m.frameCurrentPage
end

function m.IsReady()
    return m.ready
end

function m.GetFrame()
    return m.frame
end