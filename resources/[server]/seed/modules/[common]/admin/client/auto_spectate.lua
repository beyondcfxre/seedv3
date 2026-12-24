--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

function m.StartAutoSpectate()
    if m.isInSpectate then
        return
    end

    m:EmitServerCb('getAutoSpectatePlayer', function(errorCode, playerSrc, playerCoords)
        if errorCode then
            GAME.Notification(m.AutoSpectateErrors[errorCode])
            return
        end

        m.SpectatePlayer(playerSrc, playerCoords, true)
    end)
end
