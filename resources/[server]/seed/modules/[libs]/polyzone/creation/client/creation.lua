--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("polyzone")

m.lastCreatedZoneType = nil
m.lastCreatedZone = nil
m.createdZoneType = nil
m.createdZone = nil
m.drawZone = false
m.createdZoneCb = nil

m:On('pzcreate', function(zoneType, name, args, cb)
    if m.createdZone ~= nil then
        TriggerEvent('chat:addMessage', {
            color = { 255, 0, 0 },
            multiline = true,
            args = { "Me", "A shape is already being created!" }
        })
        return
    end

    if zoneType == 'poly' then
        m.PolyStart(name)
    elseif zoneType == "circle" then
        local radius = nil
        if #args >= 3 then
            radius = tonumber(args[3])
        else
            radius = tonumber(m.GetUserInput("Radius :"))
        end
        if radius == nil then
            TriggerEvent('chat:addMessage', {
                color = { 255, 0, 0 },
                multiline = true,
                args = { "Me", "CircleZone requires a radius (must be a number)!" }
            })
            return
        end
        m.CircleStart(name, radius)
    elseif zoneType == "box" then
        local length = nil
        if #args >= 3 then
            length = tonumber(args[3])
        else
            length = tonumber(m.GetUserInput("Longueur :"))
        end
        if length == nil or length < 0.0 then
            TriggerEvent('chat:addMessage', {
                color = { 255, 0, 0 },
                multiline = true,
                args = { "Me", "BoxZone requires a length (must be a positive number)!" }
            })
            return
        end
        local width = nil
        if #args >= 4 then
            width = tonumber(args[4])
        else
            width = tonumber(m.GetUserInput("Largeur :"))
        end
        if width == nil or width < 0.0 then
            TriggerEvent('chat:addMessage', {
                color = { 255, 0, 0 },
                multiline = true,
                args = { "Me", "BoxZone requires a width (must be a positive number)!" }
            })
            return
        end
        m.BoxStart(name, 0, length, width)
    elseif zoneType == "sphere" then
        local radius = nil
        if #args >= 3 then
            radius = tonumber(args[3])
        else
            radius = tonumber(m.GetUserInput("Radius :"))
        end
        if radius == nil then
            TriggerEvent('chat:addMessage', {
                color = { 255, 0, 0 },
                multiline = true,
                args = { "Me", "SphereZone requires a radius (must be a number)!" }
            })
            return
        end
        m.SphereStart(name, radius)
    else
        return
    end

    m.createdZoneType = zoneType
    m.drawZone = true
    m.DrawThread()

    if cb then
        m.createdZoneCb = cb
    end
end)

m:On('pzfinish', function()
    if m.createdZone == nil then
        return
    end

    if m.createdZoneCb then
        m.createdZoneCb(m.createdZone)
        m.createdZoneCb = nil
    else
        if m.createdZoneType == 'poly' then
            m.PolyFinish()
        elseif m.createdZoneType == "circle" then
            m.CircleFinish()
        elseif m.createdZoneType == "box" then
            m.BoxFinish()
        elseif m.createdZoneType == "sphere" then
            m.SphereFinish()
        end

        TriggerEvent('chat:addMessage', {
            color = { 0, 255, 0 },
            multiline = true,
            args = { "Me", "Check your server root folder for polyzone_created_zones.txt to get the zone!" }
        })
    end

    m.lastCreatedZoneType = m.createdZoneType
    m.lastCreatedZone = m.createdZone

    m.drawZone = false
    m.createdZone = nil
    m.createdZoneType = nil
end)

m:On('pzlast', function()
    if m.createdZone ~= nil or m.lastCreatedZone == nil then
        return
    end
    if m.lastCreatedZoneType == 'poly' then
        TriggerEvent('chat:addMessage', {
            color = { 0, 255, 0 },
            multiline = true,
            args = { "Me", "The command pzlast only supports BoxZone, CircleZone and SphereZone for now" }
        })
        return
    end

    local name = m.GetUserInput("Enter name (or leave empty to reuse last zone's name):")
    if name == nil then
        return
    elseif name == "" then
        name = m.lastCreatedZone.name
    end
    m.createdZoneType = m.lastCreatedZoneType
    if m.createdZoneType == 'box' then
        local minHeight, maxHeight
        if m.lastCreatedZone.minZ then
            minHeight = m.lastCreatedZone.center.z - m.lastCreatedZone.minZ
        end
        if m.lastCreatedZone.maxZ then
            maxHeight = m.lastCreatedZone.maxZ - m.lastCreatedZone.center.z
        end
        m.BoxStart(name, m.lastCreatedZone.offsetRot, m.lastCreatedZone.length, m.lastCreatedZone.width, minHeight, maxHeight)
    elseif m.createdZoneType == 'circle' then
        m.CircleStart(name, m.lastCreatedZone.radius, m.lastCreatedZone.useZ)
    elseif m.createdZoneType == 'sphere' then
        m.SphereStart(name, m.lastCreatedZone.radius)
    end
    m.drawZone = true
    m.DrawThread()
end)

m:On('pzcancel', function()
    if m.createdZone == nil then
        return
    end

    TriggerEvent('chat:addMessage', {
        color = { 255, 0, 0 },
        multiline = true,
        args = { "Me", "Zone creation canceled!" }
    })

    m.drawZone = false
    m.createdZone = nil
    m.createdZoneType = nil
end)

function m.DrawThread()
    m:Thread(function()
        while m.drawZone do
            if m.createdZone then
                m.createdZone:draw()
            end

            if IsControlJustReleased(0, 191) then
                m:Emit('pzfinish')
            end

            Wait(0)
        end
    end)
end
