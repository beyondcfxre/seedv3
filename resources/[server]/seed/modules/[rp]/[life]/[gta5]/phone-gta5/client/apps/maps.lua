--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local tracker

local function sendCoords(coords)
    m.UI.Send('maps:updateCoords', { x = math.floor(coords.x + 0.5), y = math.floor(coords.y + 0.5) })
end

local function trackCoords(run)
    local last = GetEntityCoords(PlayerPedId())
    sendCoords(last)

    while tracker == run do
        local coords = GetEntityCoords(PlayerPedId())

        if m.phoneState.open and #(last - coords) > 1 then
            last = coords
            sendCoords(coords)
        end

        Wait(250)
    end
end

local function indexOf(id)
    local locations = m.phoneState.savedLocations

    for i = 1, #locations do
        if locations[i].id == id then
            return i
        end
    end
end

local function addLocation(name, position)
    if type(name) ~= 'string' then
        return false
    end

    local x, y

    if type(position) == 'table' and tonumber(position[1]) and tonumber(position[2]) then
        x, y = tonumber(position[2]), tonumber(position[1])
    else
        local coords = GetEntityCoords(PlayerPedId())
        x, y = coords.x, coords.y
    end

    local id = m.AwaitCallback('maps:addLocation', name, x, y)
    if not id then
        return false
    end

    local location = { id = id, name = name, position = { y, x } }
    local locations = m.phoneState.savedLocations
    locations[#locations + 1] = location

    return location
end

m.UI.On('Maps', function(data, cb)
    if type(data) ~= 'table' then
        return
    end

    local action = data.action

    if action == 'getCurrentLocation' then
        local coords = GetEntityCoords(PlayerPedId())
        cb({ x = coords.x, y = coords.y })
    elseif action == 'toggleUpdateCoords' then
        cb('ok')

        if data.toggle == true then
            if not tracker then
                local run = {}
                tracker = run
                CreateThread(function() trackCoords(run) end)
            end
        else
            tracker = nil
        end
    elseif action == 'setWaypoint' then
        cb('ok')

        local point = type(data.data) == 'table' and data.data or {}
        local x, y = tonumber(point.x), tonumber(point.y)

        if x and y then
            SetNewWaypoint(x + 0.0, y + 0.0)
        end
    elseif action == 'getLocations' then
        cb(m.phoneState.savedLocations)
    elseif action == 'addLocation' then
        cb(addLocation(data.name, data.location))
    elseif action == 'renameLocation' then
        if type(data.name) ~= 'string' or not m.AwaitCallback('maps:renameLocation', data.id, data.name) then
            return cb(false)
        end

        local index = indexOf(data.id)
        if index then
            m.phoneState.savedLocations[index].name = data.name
        end

        cb(true)
    elseif action == 'removeLocation' then
        if not m.AwaitCallback('maps:removeLocation', data.id) then
            return cb(false)
        end

        local index = indexOf(data.id)
        if index then
            table.remove(m.phoneState.savedLocations, index)
        end

        cb(true)
    end
end)
