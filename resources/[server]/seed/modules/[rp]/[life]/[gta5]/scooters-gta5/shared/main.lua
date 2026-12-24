--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.UNITY) then
    return
end

local m = iAm('scooters-gta5')

local CFG <const> = m:CFG()

local rad <const> = math.rad
local cos <const> = math.cos
local sin <const> = math.sin

function m.GetPropHeading(heading)
    return heading - 90.0
end

function m.ToWorld(spot, lx, ly, lz)
    local yaw <const> = rad(m.GetPropHeading(spot.w))
    local c <const>, s <const> = cos(yaw), sin(yaw)

    return spot.x + lx * c - ly * s, spot.y + lx * s + ly * c, spot.z + lz
end

local function clamp01(x)
    return x < 0.0 and 0.0 or (x > 1.0 and 1.0 or x)
end

local function ease(t, from, length)
    local x <const> = clamp01((t - from) / length)

    return x * x * (3.0 - 2.0 * x)
end

function m.GetTimes()
    local anim <const> = CFG.Anim
    local door <const> = anim.Rise
    local approach <const> = door + anim.Door
    local push <const> = approach + anim.Approach
    local back <const> = push + anim.Push
    local doorClose <const> = back + anim.Back
    local sink <const> = doorClose + anim.DoorClose

    return { rise = 0.0, door = door, approach = approach, push = push, back = back, doorClose = doorClose, sink = sink, total = sink + anim.Sink }
end

function m.GetScooterEndX()
    return CFG.Anim.ScooterStartX - CFG.Anim.PushDistance
end

function m.GetPose(t)
    local anim <const> = CFG.Anim
    local at <const> = m.GetTimes()

    local up <const> = ease(t, at.rise, anim.Rise)
    local down <const> = ease(t, at.sink, anim.Sink)
    local open <const> = ease(t, at.door, anim.Door) - ease(t, at.doorClose, anim.DoorClose)

    local approach <const> = ease(t, at.approach, anim.Approach)
    local push <const> = ease(t, at.push, anim.Push)
    local back <const> = ease(t, at.back, anim.Back)

    return {
        body = -anim.BodyHeight * ((1.0 - up) + down),
        door = -anim.DoorTravel * open,
        arm = (anim.Contact * approach + anim.PushDistance * push) * (1.0 - back),
        scooter = anim.ScooterStartX - anim.PushDistance * push,
        pushing = push > 0.0 and push < 1.0
    }
end

function m.GetPickupError(q)
    if q.inVehicle then
        return 'in_vehicle'
    elseif not q.spot then
        return 'unknown_spot'
    elseif q.distance > CFG.PickupDistance + 2.0 then
        return 'too_far'
    elseif q.busy then
        return 'busy'
    elseif q.owned >= CFG.MaxPerCharacter then
        return 'limit'
    elseif q.nearest and q.nearest <= CFG.NearbyRange then
        return 'nearby'
    end

    return nil
end
