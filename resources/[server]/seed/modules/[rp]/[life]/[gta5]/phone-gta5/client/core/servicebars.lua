--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local propertiesMod <const> = Modules.Get('properties-gta5')

local WORLD_CENTRE <const> = vector3(0.0, 0.0, 0.0)
local MAX_BARS <const> = 4

local fixed = false
local current = 0

local sent

local towers

local function computeBars(coords)
    local cellTowers <const> = m:CFG().CellTowers

    if not cellTowers.Enabled then
        local bars = GetZoneScumminess(GetZoneAtCoords(coords.x, coords.y, coords.z)) - 1

        if bars < 0 then
            bars = 0
        end

        local cayoPerico <const> = Modules.Get('cayo-perico')
        local onIsland <const> = cayoPerico and cayoPerico.IsCoordsInIsland(coords)

        if bars < 2 and (#(coords - WORLD_CENTRE) < 3000 or onIsland) then
            bars = 2
        end

        return bars
    end

    towers = towers or m:LoadDataFile('celltowers.lua').CellTowers

    local closest

    for i = 1, #towers do
        local distance <const> = #(coords.xy - towers[i].xy)

        if not closest or distance < closest then
            closest = distance
        end
    end

    if not closest then
        return 3
    end

    for bars = 4, 1, -1 do
        if closest < cellTowers.Range[bars] then
            return bars
        end
    end

    return 0
end

function m.impl.GetServiceBars()
    return fixed or current
end

local function push()
    sent = fixed or current
    m.UI.Send('updateService', sent)
end

function m.impl.SetServiceBars(bars)
    if not bars then
        fixed = false
    elseif type(bars) ~= 'number' or bars < 0 or bars > 4 then
        error('Invalid service bars value, expected number between 0 and 4 or false')
    else
        fixed = bars
    end

    push()
end

m:On('phoneToggled', function(open)
    if open then
        push()
    end
end)

CreateThread(function()
    local lastCoords
    local zoneBars = 0

    while true do
        local coords <const> = GetEntityCoords(PlayerPedId())

        if not lastCoords or #(lastCoords - coords) > 5.0 then
            lastCoords = coords
            zoneBars = math.max(computeBars(coords), m:CFG().CellTowers.MinService or 0)
        end

        if propertiesMod then
            current = propertiesMod and propertiesMod.currentProperty and MAX_BARS or zoneBars
        end
    
        if m.phoneState.number and (fixed or current) ~= sent then
            push()
        end

        Wait(1000)
    end
end)
