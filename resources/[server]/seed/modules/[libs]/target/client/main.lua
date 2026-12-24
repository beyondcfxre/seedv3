--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')

local Registry = m.core.registry
local Validate = m.core.validate
local Shape = m.core.shape
Validate.Own()

local function register(target)
    Registry.Index(target)

    return target
end

function m.Model(models, options)
    return register(m.ModelTarget.New(models, options))
end

function m.Entity(subject, options)
    return register(m.EntityTarget.New(subject, options))
end

function m.Ped(options)
    return register(m.TypeTarget.New('ped', options))
end

function m.Vehicle(options)
    return register(m.TypeTarget.New('vehicle', options))
end

function m.Object(options)
    return register(m.TypeTarget.New('object', options))
end

function m.Player(options)
    return register(m.TypeTarget.New('player', options))
end

function m.Box(shape, options)
    return register(m.ZoneTarget.New(Shape.Box(shape), options))
end

function m.Circle(shape, options)
    return register(m.ZoneTarget.New(Shape.Circle(shape), options))
end

function m.Sphere(shape, options)
    return register(m.ZoneTarget.New(Shape.Sphere(shape), options))
end

function m.Polygon(shape, options)
    return register(m.ZoneTarget.New(Shape.Polygon(shape), options))
end

local pauseReasons, pauseCount = {}, 0

function m.Pause(reason)
    Validate.Type(reason, 'string', 'Pause: reason')

    if not pauseReasons[reason] then
        pauseReasons[reason] = true
        pauseCount = pauseCount + 1
        Registry.Touch()
    end
end

function m.Resume(reason)
    Validate.Type(reason, 'string', 'Resume: reason')

    if pauseReasons[reason] then
        pauseReasons[reason] = nil
        pauseCount = pauseCount - 1
        Registry.Touch()
    end
end

function m.IsPaused()
    return pauseCount > 0
end
