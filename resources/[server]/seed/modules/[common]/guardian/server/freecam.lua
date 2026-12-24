--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

m.RawOn('fc', function(playerId, camCoords, worldCoords)
    if not m.Allow(('fc:%d'):format(playerId), 4, 60000) then
        return
    end

    local ok, reason, distance = m.ValidateFreecam(camCoords, worldCoords)

    if ok then
        return
    end

    m.Report(playerId, 'freecam.' .. (reason or 'mismatch'), ('cam to world %.1f m'):format(tonumber(distance) or 0.0), 3)
end)

m.RawOn('rcm', function(playerId, cameraHandle)
    if not m.Allow(('rcm:%d'):format(playerId), 4, 60000) then
        return
    end

    local ok, reason = m.ValidateRenderingCam(cameraHandle)

    if not ok then
        m.Report(playerId, 'freecam.' .. (reason or 'invalidCamera'), tostring(cameraHandle), 2)
    end
end)
