--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.WaitAnimationOverTime(ped, dict, anim, animationTime, timeout)
    local started <const> = GetGameTimer()
    local animTimeout <const> = started + (timeout or 5000)

    while GetEntityAnimCurrentTime(ped, dict, anim) < animationTime and GetGameTimer() < animTimeout do
        Wait(100)
    end
end

function SEED.WalkTo(ped, target, heading, options)
    options = options or {}

    local isEntity <const> = type(target) == "number"
    local coords <const> = isEntity and GetEntityCoords(target) + GetEntityForwardVector(target) * (options.distance or 1.0) or target
    local from <const> = GetEntityCoords(ped)
    local timeout <const> = options.timeout or 5000
    local radius <const> = options.radius
    local keepGoing <const> = options.keepGoing
    local target2d <const> = vec2(coords.x, coords.y)
    local z <const> = type(coords) == "vector3" and coords.z or from.z
    local stopAt <const> = GetGameTimer() + timeout

    heading = heading or (isEntity and GetEntityHeading(target) + 180.0) or GetHeadingFromVector_2d(coords.x - from.x, coords.y - from.y)

    TaskGoStraightToCoord(ped, target2d.x, target2d.y, z, 1.0, timeout, heading, options.slide or radius or 0.15)

    while GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= 7 do
        if radius and #(GetEntityCoords(ped).xy - target2d) <= radius then
            return true
        end

        if GetGameTimer() >= stopAt or (keepGoing and not keepGoing()) then
            return false
        end

        Wait(0)
    end

    return true
end

function SEED.TurnTo(ped, heading, options)
    options = options or {}

    if math.type(heading) == "integer" and DoesEntityExist(heading) then
        heading = GetEntityCoords(heading)
    end

    local timeout <const> = options.timeout or 2000
    local tolerance <const> = options.tolerance
    local stopAt <const> = GetGameTimer() + timeout

    if type(heading) ~= "number" then
        local toPoint <const> = heading.xy - GetEntityCoords(ped).xy

        heading = GetHeadingFromVector_2d(toPoint.x, toPoint.y)
    end

    TaskAchieveHeading(ped, heading, 0)

    while GetScriptTaskStatus(ped, `SCRIPT_TASK_ACHIEVE_HEADING`) ~= 7 do
        if tolerance and math.abs(Utils.Math.AngleDelta(GetEntityHeading(ped), heading)) <= tolerance then
            return true
        end

        if GetGameTimer() >= stopAt then
            return false
        end

        Wait(0)
    end

    return true
end

RegisterNetEvent("seed:rpc", function(funcName, argsPayload)
    IO.Debug('rpc:', funcName)
    if argsPayload then
        local args <const> = Utils.UnpackArgs(argsPayload, true)
        IO.Debug('rpc args:', json.encode(args))
        SEED[funcName](table.unpack(args))
    else
        SEED[funcName]()
    end
end)
