--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('view-cones')

local viewCones = {}
m.viewConesLen = 0

local function addViewCone(targetPos, maxDistance, options)
    local viewCone = m.ViewCone(targetPos, maxDistance, options)

    viewCone:once('removed', function()
        for i = 1, m.viewConesLen do
            if viewCones[i] == viewCone then
                m.viewConesLen = m.viewConesLen - 1
                table.remove(viewCones, i)
                break
            end
        end
    end)

    m.viewConesLen = m.viewConesLen + 1
    viewCones[m.viewConesLen] = viewCone

    return viewCone
end

m.viewCones = viewCones

m.AddViewCone = addViewCone
