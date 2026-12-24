--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")
local CFG = m:CFG()

local isIplActive = IS_RDR3 and IsIplActiveHash or IsIplActive
local requestIpl = IS_RDR3 and RequestIplHash or RequestIpl
local removeIpl = IS_RDR3 and RemoveIplHash or RemoveIpl

local function onInitEntitySetInterior(maps, hash)
    local interiorCoords = CFG.ENTITY_SET_INTERIOR_COORDS[maps][hash]
    if not interiorCoords then
        IO.Warn('abort wrong entity_set_interior_coords configuration. [' .. hash .. ']')
        return
    end

    local interiorId = GetInteriorAtCoords(interiorCoords.x, interiorCoords.y, interiorCoords.z)
    if not interiorId then
        IO.Warn('failed to retrieve interior ID at coords [' .. interiorCoords .. ']')
        return
    end

    if not IsValidInterior(interiorId) then
        IO.Warn('interior is not valid [' .. interiorId .. ']')
        return
    end

    for index, entitySet in pairs(CFG.ENTITY_SET[maps][hash]) do
        if not IsInteriorEntitySetActive(interiorId, entitySet) then
            ActivateInteriorEntitySet(interiorId, entitySet)
        end
    end
end

local function onInitMap(maps)
    for index, ipl in pairs(CFG.REMOVE_IPLS[maps]) do
        if isIplActive(ipl) then
            removeIpl(ipl)
        end
    end

    for index, ipl in pairs(CFG.REQUEST_IPLS[maps]) do
        if not isIplActive(ipl) then
            requestIpl(ipl)
        end

        if CFG.ENTITY_SET[maps][ipl] and CFG.ENTITY_SET_INTERIOR_COORDS[maps][ipl] then
            onInitEntitySetInterior(maps, ipl)
        end
    end
end

m:OnStart(function()
    m:Thread(function()
        if MAP == 'gta5' then
            onInitMap(E.Maps.SanAndreas)
        elseif MAP == 'rdr3' then
            onInitMap(E.Maps.USA)
        elseif MAP == 'ninja' then
            onInitMap(E.Maps.Ninja)
        elseif MAP == 'london' then
            onInitMap(E.Maps.London)
        end
    end)
end)