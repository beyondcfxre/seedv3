--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local function ok(_, cb)
    cb('ok')
end

m.UI.On('playSound', ok)
m.UI.On('previewSound', ok)
m.UI.On('stopSound', ok)
m.UI.On('stopPreviewingSound', ok)
