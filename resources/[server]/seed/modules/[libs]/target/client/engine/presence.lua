--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')

local Registry = m.core.registry
local Resolve = m.core.resolve
local Validate = m.core.validate
Validate.Own()

local Presence = {}
m.core.presence = Presence

local NEAR_MARGIN <const> = 100.0
local REFRESH_MS <const> = 1000
local IDLE_MS <const> = 250

local REFRESH_CHUNK <const> = 500

local near = {}
local backNear = {}

local gateContext = { entity = 0, coords = nil, distance = 0.0, isSelf = false }

local player = CPlayer()

function Presence.Refresh(playerCoords)
    local list, count = backNear, 0
    table.wipe(list)
    local zones = Registry.Zones()
    local x, y, z = playerCoords.x, playerCoords.y, playerCoords.z

    for i = 1, #zones do
        local zone = zones[i]

        if i % REFRESH_CHUNK == 0 then
            Wait(0)
        end

        if zone and not zone.paused then
            local shape = zone.shape
            local range = shape.reach + NEAR_MARGIN
            local dx, dy, dz = x - shape.x, y - shape.y, z - shape.z

            if zone.isIn or (dx * dx) + (dy * dy) + (dz * dz) < range * range then
                count = count + 1
                list[count] = zone
            end
        end
    end

    near, backNear = list, near
end

function Presence.Near()
    return near
end

local function drawMarker(zone, x, y, z)
    local marker, shape = zone.marker, zone.shape
    local dx, dy, dz = x - shape.x, y - shape.y, z - shape.z
    local minDistance = marker.minDistance

    if (dx * dx) + (dy * dy) + (dz * dz) > minDistance * minDistance then
        return
    end

    local rotation, scale, colour = marker.rotation, marker.scale, marker.colour

    DrawMarker(
        marker.type,
        shape.x, shape.y, shape.z,
        0.0, 0.0, 0.0,
        rotation.x, rotation.y, rotation.z,
        scale.x, scale.y, scale.z,
        colour.r, colour.g, colour.b, colour.a,
        false, false, 2, false, nil, nil, false
    )
end

local function tick(zone, playerCoords, x, y, z)
    if zone.destroyed or zone.paused then
        return
    end

    local active = true
    local showFn = zone.showFn

    if showFn then
        gateContext.coords = playerCoords
        active = Resolve.Gate(showFn, zone, 'ShowWhen', gateContext)
    end

    local shape = zone.shape
    local inside = active and shape.test(shape, x, y, z)

    if inside then
        if zone.helpText and not zone.helpPaused then
            GAME.HelpText(zone.helpText)
        end

        local text3D = zone.text3D

        if text3D then
            GAME.DrawText3D(text3D.text, text3D.coords, text3D.size, text3D.font, text3D.colour)
        end

        if not zone.isIn then
            zone.isIn = true
            zone:emit('entered')
        end
    elseif zone.isIn then
        zone.isIn = false
        zone:emit('exited')
    end

    if active and zone.marker then
        drawMarker(zone, x, y, z)
    end
end

function Presence.Tick(zone, playerCoords)
    tick(zone, playerCoords, playerCoords.x, playerCoords.y, playerCoords.z)
end

m:Thread(function()
    while true do
        Presence.Refresh(player.Coords)
        Wait(REFRESH_MS)
    end
end)

m:Thread(function()
    while true do
        local zones = near
        local count = #zones

        if count == 0 then
            Wait(IDLE_MS)
        else
            local playerCoords = player.Coords
            local x, y, z = playerCoords.x, playerCoords.y, playerCoords.z

            for i = 1, count do
                tick(zones[i], playerCoords, x, y, z)
            end

            Wait(0)
        end
    end
end)
