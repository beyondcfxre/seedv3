--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")

local CATCH_STATE <const> = 'fishingCatch'
local ANIM_DICT <const> = 'seed@fishing'
local PH_R_HAND <const> = 28422
local CARRY_CLIP <const> = 'carry'

local DEG <const> = 180.0 / math.pi

local LAND <const> = { clip = 'land', duration = 1467, grabAt = 400, stowAt = 950, endAt = 1050 }
local LAND_GRAB <const> = vector3(0.30, 0.48, 0.28)

local LAND_END_BLEND <const> = 4.0

local FISH <const> = {
    sardine    = { mouth = vector3(0.0, -0.034, -0.004), b = vector3(0.0, -0.0257, 0.0), c = vector3(0.0, -0.0465, 0.0), axis = 'z', amp = 30 },
    herring    = { mouth = vector3(0.0, -0.052, -0.005), b = vector3(0.0, -0.0372, 0.0), c = vector3(0.0, -0.0658, 0.0), axis = 'z', amp = 30 },
    mackerel   = { mouth = vector3(0.0, -0.066, 0.001), b = vector3(0.0, -0.0479, 0.0), c = vector3(0.0, -0.0833, 0.0), axis = 'z', amp = 28 },
    shrimp     = { mouth = vector3(0.0, -0.030, -0.010), b = vector3(0.0, -0.0220, 0.0), c = vector3(0.0, -0.0334, -0.0058), axis = 'x', amp = 22 },
    mullet     = { mouth = vector3(0.0, -0.079, -0.011), b = vector3(0.0, -0.0617, 0.0), c = vector3(0.0, -0.1071, 0.0), axis = 'z', amp = 26 },
    bass       = { mouth = vector3(0.0, -0.101, 0.010), b = vector3(0.0, -0.0754, 0.0), c = vector3(0.0, -0.1308, 0.0), axis = 'z', amp = 24 },
    seabream   = { mouth = vector3(0.0, -0.072, -0.002), b = vector3(0.0, -0.0558, 0.0), c = vector3(0.0, -0.0988, 0.0), axis = 'z', amp = 24 },
    salmon     = { mouth = vector3(0.0, -0.157, 0.003), b = vector3(0.0, -0.1130, 0.0), c = vector3(0.0, -0.1926, 0.0), axis = 'z', amp = 22 },
    catfish    = { mouth = vector3(0.0, -0.145, 0.005), b = vector3(0.0, -0.1028, 0.0), c = vector3(0.0, -0.1784, 0.0), axis = 'z', amp = 22 },
    halibut    = { mouth = vector3(0.0, -0.146, 0.012), b = vector3(0.0, -0.0878, 0.0), c = vector3(0.0, -0.1705, 0.0), axis = 'z', amp = 20 },
    stingray   = { mouth = vector3(0.0, -0.255, -0.017), rot = vector3(0.0, 90.0, 0.0), b = vector3(0.104, 0.0, 0.0), c = vector3(-0.104, 0.0, 0.0), cFromA = true, axis = 'y', amp = 13,
                   swish = { freq = 0.55, share = 0.7 },
                   flop = { every = { min = 1800, max = 3500 }, duration = { min = 700, max = 1200 }, freq = { min = 1.6, max = 2.4 } } },
    tuna       = { mouth = vector3(0.0, -0.200, 0.010), b = vector3(0.0, -0.1773, 0.0), c = vector3(0.0, -0.2649, 0.0), axis = 'z', amp = 14 },
    swordfish  = { mouth = vector3(0.0, -0.450, 0.042), b = vector3(0.0, -0.1114, 0.0), c = vector3(0.0, -0.3942, 0.0), axis = 'z', amp = 12 },
    marlin     = { mouth = vector3(0.0, -0.500, 0.055), b = vector3(0.0, -0.1623, 0.0), c = vector3(0.0, -0.4628, 0.0), axis = 'z', amp = 12 },
    coelacanth = { mouth = vector3(0.0, -0.286, -0.002), b = vector3(0.0, -0.1624, 0.0), c = vector3(0.0, -0.3136, 0.0), axis = 'z', amp = 12 },
}

local SWISH <const> = { freq = 1.6, share = 0.25 }
local FLOP <const> = { every = { min = 500, max = 1700 }, duration = { min = 300, max = 650 }, freq = { min = 5.0, max = 7.5 } }

local SWING_HAND <const> = 0.3
local SWING_LINE <const> = 0.55

local held = {}

local hooked = {}

local running = false

local function roll(range)
    return range.min + math.random() * (range.max - range.min)
end

function m.GetFishVisual(itemName)
    return FISH[itemName]
end

function m.GetLandGrab()
    return LAND_GRAB
end

function m.GetLand()
    return LAND
end

local function dropFish(fish)
    for i = 1, #fish.parts do
        if DoesEntityExist(fish.parts[i]) then
            GAME.DeleteEntity(fish.parts[i])
        end
    end

    fish.parts = {}
end

local function rotAxes(rx, ry, rz)
    local function rot(v, axis, deg)
        local r <const> = deg / DEG
        local c <const>, s <const> = math.cos(r), math.sin(r)

        if axis == 'x' then
            return vector3(v.x, v.y * c - v.z * s, v.y * s + v.z * c)
        elseif axis == 'y' then
            return vector3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c)
        end

        return vector3(v.x * c - v.y * s, v.x * s + v.y * c, v.z)
    end

    local function apply(v)
        return rot(rot(rot(v, 'y', ry), 'x', rx), 'z', rz)
    end

    return apply(vector3(1.0, 0.0, 0.0)), apply(vector3(0.0, 1.0, 0.0)), apply(vector3(0.0, 0.0, 1.0))
end

local function quatFromAxes(x, y, z)
    local trace <const> = x.x + y.y + z.z

    if trace > 0.0 then
        local s <const> = math.sqrt(trace + 1.0) * 2.0
        return (y.z - z.y) / s, (z.x - x.z) / s, (x.y - y.x) / s, 0.25 * s
    elseif x.x > y.y and x.x > z.z then
        local s <const> = math.sqrt(1.0 + x.x - y.y - z.z) * 2.0
        return 0.25 * s, (y.x + x.y) / s, (z.x + x.z) / s, (y.z - z.y) / s
    elseif y.y > z.z then
        local s <const> = math.sqrt(1.0 + y.y - x.x - z.z) * 2.0
        return (y.x + x.y) / s, 0.25 * s, (z.y + y.z) / s, (z.x - x.z) / s
    end

    local s <const> = math.sqrt(1.0 + z.z - x.x - y.y) * 2.0
    return (z.x + x.z) / s, (z.y + y.z) / s, 0.25 * s, (x.y - y.x) / s
end

local function placeFish(fish, b, c, body)
    local cfg <const> = fish.cfg
    local a <const>, pb <const>, pc <const> = fish.parts[1], fish.parts[2], fish.parts[3]
    local base <const> = cfg.rot or vector3(0.0, 0.0, 0.0)

    local rx, ry, rz = base.x, base.y, base.z

    if cfg.axis == 'z' then
        rz = rz + body
    elseif cfg.axis == 'x' then
        rx = rx + body
    else
        ry = ry + body * 0.3
    end

    local ax <const>, ay <const>, az <const> = rotAxes(rx, ry, rz)
    local mouth <const> = cfg.mouth
    local offset <const> = ax * mouth.x + ay * mouth.y + az * mouth.z

    if fish.onLine then
        local ahead = GetEntityForwardVector(fish.ped)
        ahead = vector3(ahead.x, ahead.y, 0.0)
        local len <const> = #ahead
        local front <const> = len > 0.001 and ahead / len or vector3(0.0, 1.0, 0.0)

        local up <const> = vector3(0.0, 0.0, 1.0)
        local right <const> = vector3(front.y, -front.x, 0.0)

        local function world(v)
            return front * v.x + up * v.y + right * v.z
        end

        local pos <const> = fish.linePos + world(offset)
        SetEntityCoordsNoOffset(a, pos.x, pos.y, pos.z, false, false, false)

        local qx <const>, qy <const>, qz <const>, qw <const> = quatFromAxes(world(ax), world(ay), world(az))
        SetEntityQuaternion(a, qx, qy, qz, qw)
    else
        local bone <const> = GetPedBoneIndex(fish.ped, PH_R_HAND)
        AttachEntityToEntity(a, fish.ped, bone, offset.x, offset.y, offset.z, rx, ry, rz, false, false, false, false, 2, true)
    end

    local function jointRot(angle, mirror)
        if cfg.axis == 'z' then
            return 0.0, 0.0, angle
        elseif cfg.axis == 'x' then
            return angle, 0.0, 0.0
        end

        return 0.0, mirror and -angle or angle, 0.0
    end

    local bx <const>, by <const>, bz <const> = jointRot(b, false)
    AttachEntityToEntity(pb, a, 0, cfg.b.x, cfg.b.y, cfg.b.z, bx, by, bz, false, false, false, false, 2, true)

    local cx <const>, cy <const>, cz <const> = jointRot(c, cfg.cFromA)
    AttachEntityToEntity(pc, cfg.cFromA and a or pb, 0, cfg.c.x, cfg.c.y, cfg.c.z, cx, cy, cz, false, false, false, false, 2, true)
end

local function animateFish(fish, now)
    local cfg <const> = fish.cfg
    local t <const> = (now - fish.since) / 1000.0

    local swishCfg <const> = cfg.swish or SWISH
    local flopCfg <const> = cfg.flop or FLOP

    if now >= fish.flopAt then
        fish.flopStart = now
        fish.flopEnd = now + roll(flopCfg.duration)
        fish.flopFreq = roll(flopCfg.freq)
        fish.flopAt = fish.flopEnd + roll(flopCfg.every)
    end

    local swish <const> = math.sin(t * swishCfg.freq * 2.0 * math.pi + fish.phase) * swishCfg.share
    local flop = 0.0

    if now < fish.flopEnd then
        local remaining <const> = fish.flopEnd - now
        local ease <const> = cfg.flop and 300.0 or 100.0
        local envelope <const> = math.min(1.0, remaining / ease) * math.min(1.0, (now - fish.flopStart) / ease)
        flop = math.sin(t * fish.flopFreq * 2.0 * math.pi) * math.max(0.0, math.min(1.0, envelope))
    end

    local wave <const> = swish + flop
    local lag <const> = math.sin(t * (fish.flopFreq or swishCfg.freq) * 2.0 * math.pi - 1.1) * (math.abs(flop) > 0.0 and 1.0 or swishCfg.share)

    local b, c, body

    if cfg.axis == 'y' then
        b = cfg.amp * wave
        c = b
        body = cfg.amp * 0.25 * lag
    else
        b = cfg.amp * wave
        c = cfg.amp * 1.5 * (0.5 * wave + 0.5 * lag)
        body = -cfg.amp * (fish.onLine and SWING_LINE or SWING_HAND) * wave
    end

    placeFish(fish, b, c, body)
end

local function safeAnimate(fish, now)
    local ok <const>, err <const> = pcall(animateFish, fish, now)

    if not ok then
        IO.Warn(("[fishing] poisson '%s' abandonné : %s"):format(fish.key, tostring(err)))
    end

    return ok
end

local function fishLoop()
    if running then
        return
    end

    running = true

    m:Thread(function()
        while next(held) or next(hooked) do
            local now <const> = GetGameTimer()

            for serverId, fish in pairs(held) do
                if now >= fish.untilAt or not DoesEntityExist(fish.ped) or #fish.parts ~= 3 or not safeAnimate(fish, now) then
                    dropFish(fish)
                    held[serverId] = nil
                end
            end

            for serverId, fish in pairs(hooked) do
                if not fish.linePos or not DoesEntityExist(fish.ped) or #fish.parts ~= 3 or not safeAnimate(fish, now) then
                    dropFish(fish)
                    hooked[serverId] = nil
                end
            end

            Wait(0)
        end

        running = false
    end)
end

local function spawnFish(ped, itemName)
    local cfg <const> = FISH[itemName]

    if not cfg or not DoesEntityExist(ped) then
        return nil
    end

    local base <const> = 'seed_fish_' .. itemName

    if not IsModelInCdimage(GetHashKey(base .. '_a')) then
        return nil
    end

    local pos <const> = GetEntityCoords(ped)
    local parts = {}

    for _, suffix in ipairs({ '_a', '_b', '_c' }) do
        local part <const> = GAME.SpawnObject(GetHashKey(base .. suffix), pos, false, false, true, true)

        if not part or part == 0 then
            for i = 1, #parts do
                GAME.DeleteEntity(parts[i])
            end

            return nil
        end

        SetEntityCollision(part, false, false)
        parts[#parts + 1] = part
    end

    local now <const> = GetGameTimer()

    return {
        key = itemName,
        cfg = cfg,
        ped = ped,
        parts = parts,
        since = now,
        untilAt = 0,
        onLine = false,
        flopAt = now + 150,
        flopStart = 0,
        flopEnd = 0,
        flopFreq = SWISH.freq,
        phase = math.random() * 6.28,
    }
end

function m.HoldFish(serverId, ped, itemName, duration)
    m.DropHeldFish(serverId)

    local fish = hooked[serverId]
    hooked[serverId] = nil

    if fish and fish.key ~= itemName then
        dropFish(fish)
        fish = nil
    end

    fish = fish or spawnFish(ped, itemName)

    if not fish then
        return false
    end

    fish.onLine = false
    fish.ped = ped
    fish.untilAt = GetGameTimer() + duration

    FreezeEntityPosition(fish.parts[1], false)

    held[serverId] = fish
    animateFish(fish, GetGameTimer())
    fishLoop()

    return true
end

function m.DropHeldFish(serverId)
    local fish <const> = held[serverId]

    if fish then
        dropFish(fish)
        held[serverId] = nil
    end
end

function m.LineFishAt(serverId, ped, itemName, pos)
    local fish = hooked[serverId]

    if fish and fish.key ~= itemName then
        dropFish(fish)
        hooked[serverId] = nil
        fish = nil
    end

    if not fish then
        fish = spawnFish(ped, itemName)

        if not fish then
            return
        end

        fish.onLine = true
        fish.linePos = pos
        FreezeEntityPosition(fish.parts[1], true)
        hooked[serverId] = fish
        fishLoop()
    end

    fish.ped = ped
    fish.linePos = pos
end

function m.LineFishDone(serverId)
    local fish <const> = hooked[serverId]

    if fish then
        dropFish(fish)
        hooked[serverId] = nil
    end
end

function m.LandCatch(itemName)
    local ped <const> = CPlayer().Ped
    local serverId <const> = CPlayer().ServerID

    if DoesAnimDictExist(ANIM_DICT) then
        StopAnimTask(ped, ANIM_DICT, CARRY_CLIP, 1000.0)
        m.PlayFishingAnim(ped, ANIM_DICT, LAND.clip, LAND.duration, 0, LAND_END_BLEND, 4.0)
    end

    LocalPlayer.state:set(CATCH_STATE, { f = itemName, at = GetCloudTimeAsInt() }, true)

    Wait(LAND.grabAt)
    m.HoldFish(serverId, ped, itemName, LAND.stowAt - LAND.grabAt)

    if m.EmitSound then
        m.EmitSound('unhook')
    end
    Wait(LAND.stowAt - LAND.grabAt)
    m.DropHeldFish(serverId)
    LocalPlayer.state:set(CATCH_STATE, nil, true)
    Wait(LAND.endAt - LAND.stowAt)

    StopAnimTask(ped, ANIM_DICT, LAND.clip, LAND_END_BLEND)
end

AddStateBagChangeHandler(CATCH_STATE, nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)

    if serverId == 0 or serverId == CPlayer().ServerID then
        return
    end

    if type(value) ~= 'table' or not value.f then
        m.DropHeldFish(serverId)
        return
    end

    local age <const> = GetCloudTimeAsInt() - (tonumber(value.at) or 0)

    if age > 1 then
        return
    end

    local left <const> = LAND.stowAt - LAND.grabAt

    local player <const> = GetPlayerFromServerId(serverId)

    if player == -1 then
        return
    end

    local ped <const> = GetPlayerPed(player)

    m:Thread(function()
        Wait(LAND.grabAt)
        m.HoldFish(serverId, ped, value.f, left)
    end)
end)

m:OnStop(function()
    for _, fish in pairs(held) do
        dropFish(fish)
    end

    for _, fish in pairs(hooked) do
        dropFish(fish)
    end

    LocalPlayer.state:set(CATCH_STATE, nil, true)
end)
