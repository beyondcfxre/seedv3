--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local voice <const> = Modules.Get('voice')

function m.impl.CalculateSpatialAudio(camCoords, camRot, sourceCoords, maxDistance, volume)
    return voice.CalculateSpatialAudio(camCoords, camRot, sourceCoords, maxDistance, volume)
end
