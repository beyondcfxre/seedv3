--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local CANE_CLIPSET = 'move_lester_caneup'

local resetCaneWalkStyle = nil

local function isLocalPlayerCane(netAttachedEntity)
    return netAttachedEntity.group == `cane_item` and netAttachedEntity.toPlayerServerId == CPlayer().ServerID
end

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if not isLocalPlayerCane(netAttachedEntity) or resetCaneWalkStyle then
        return
    end

    resetCaneWalkStyle = SEED.ForcePlayerPedWalkStyle(CANE_CLIPSET)
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if not isLocalPlayerCane(netAttachedEntity) or not resetCaneWalkStyle then
        return
    end

    resetCaneWalkStyle()
    resetCaneWalkStyle = nil
end)
