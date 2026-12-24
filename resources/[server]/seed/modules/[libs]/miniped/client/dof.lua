--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('miniped')

local NEAR_START <const> = 0.0
local NEAR_END <const> = 0.0
local FAR_NEVER <const> = 10000.0

local FLAT <const> = {}
local applied = nil

function m.UpdateDof(minipeds)
    local wanted = nil

    for _, miniped in pairs(minipeds) do
        if miniped.blur then
            wanted = miniped.blur
            break
        end

        wanted = FLAT
    end

    if wanted ~= applied then
        applied = wanted

        if wanted == nil then
            SetHidofOverride(false, false, NEAR_START, NEAR_END, FAR_NEVER, FAR_NEVER)
        elseif wanted == FLAT then
            SetHidofOverride(true, true, NEAR_START, NEAR_END, FAR_NEVER, FAR_NEVER)
        else
            SetHidofOverride(true, true, NEAR_START, NEAR_END, wanted.focusEnd, wanted.blurFull)
        end
    end

    if applied and applied ~= FLAT then
        SetUseHiDof()
    end
end
