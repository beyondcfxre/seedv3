--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ledge-grab-gta5")

local stamina = Modules.Get("statuses-gta5")

local REACH <const> = 1.0
local LEDGE_MIN <const> = -0.2
local LEDGE_MAX <const> = 1.6
local PROBE_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects

local function probe(from, to, ped)
    local _, hit, coords, normal = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, PROBE_FLAGS, ped, rageE.TraceOptionFlags.OptionDefault))
    return hit, coords, normal
end

local function findLedgeHeading(ped, dir)
    local pos = GetEntityCoords(ped)
    local ahead = pos + dir * REACH
    local hitTop, top, topNormal = probe(vector3(ahead.x, ahead.y, pos.z + LEDGE_MAX), vector3(ahead.x, ahead.y, pos.z + LEDGE_MIN), ped)
    if not hitTop or topNormal.z < 0.7 then return end

    local hitWall, _, wallNormal = probe(vector3(pos.x, pos.y, top.z - 0.3), vector3(ahead.x, ahead.y, top.z - 0.3), ped)
    if not hitWall then return end

    if probe(vector3(pos.x, pos.y, top.z + 0.6), vector3(ahead.x, ahead.y, top.z + 0.6), ped) then return end

    return GetHeadingFromVector_2d(-wallNormal.x, -wallNormal.y)
end

m:Thread(function()
    local wasJumping = false
    local jumpDir

    while true do
        local ped = CPlayer().Ped
        local isJumping = IsPedJumping(ped)

        if IsPedRunning(ped) or IsPedSprinting(ped) then
            SetPedResetFlag(ped, rageE.PedResetFlags.DisableDropDowns, true)
        end

        if isJumping ~= wasJumping then
            wasJumping = isJumping
            jumpDir = nil
        end

        if isJumping then
            local velocity = GetEntityVelocity(ped)
            local flat = vector3(velocity.x, velocity.y, 0.0)

            if not jumpDir and #flat > 0.5 then
                jumpDir = norm(flat)
            end

            if jumpDir and velocity.z < 0.0 and IsControlPressed(0, rageE.Controls.INPUT_JUMP) and not IsPedRagdoll(ped) and not IsPedClimbing(ped) and stamina.CanClimb() then
                local heading = findLedgeHeading(ped, jumpDir)

                if heading then
                    SetEntityHeading(ped, heading)
                    TaskClimb(ped, false)
                end
            end
        end

        Wait(0)
    end
end)
