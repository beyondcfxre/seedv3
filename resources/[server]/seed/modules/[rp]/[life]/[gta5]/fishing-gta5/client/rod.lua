--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")

local ROD_GROUP <const> = `fishing_fishing_rod`
local FIGHT_STATE <const> = 'fishingFight'

local BUTT_TOP <const> = 0.372

local SEGMENTS <const> = {
    { model = `seed_fishing_rod_s01`, length = 0.248 },
    { model = `seed_fishing_rod_s02`, length = 0.230 },
    { model = `seed_fishing_rod_s03`, length = 0.260 },
    { model = `seed_fishing_rod_s04`, length = 0.168 },
    { model = `seed_fishing_rod_s05`, length = 0.192 },
    { model = `seed_fishing_rod_s06`, length = 0.173 },
    { model = `seed_fishing_rod_s07`, length = 0.197 },
    { model = `seed_fishing_rod_s08`, length = 0.156 },
    { model = `seed_fishing_rod_s09`, length = 0.179 },
    { model = `seed_fishing_rod_s10`, length = 0.154 },
    { model = `seed_fishing_rod_s11`, length = 0.1676 },
}

local SEGMENT_COUNT <const> = #SEGMENTS

local BUILD_DISTANCE <const> = 70.0
local DROP_DISTANCE <const> = 80.0

local DEG <const> = 180.0 / math.pi

local MAX_BEND <const> = math.rad(105.0)

local FREQ_BUTT <const> = 6.5
local FREQ_TIP <const> = 2.6
local DAMPING <const> = 0.16

local ANGULAR_INERTIA <const> = 0.40
local LINEAR_INERTIA <const> = 0.45

local ACCEL_SMOOTHING <const> = 0.045

local MAX_JOINT_ANGLE <const> = math.rad(24.0)

local STEP <const> = 1.0 / 120.0
local MAX_STEPS <const> = 8

local LOAD <const> = {
    cast = 0.035,
    bite = 0.38,
    fight = 0.30,
    reel = 0.04,
    reelFish = 0.55,
}

local FIGHT_TENSION_LOAD <const> = 0.72

local TREMBLE <const> = math.rad(1.6)
local TREMBLE_FREQ <const> = { 11.0, 17.5 }

local SHAKES <const> = {
    bite = { every = { min = 110, max = 320 }, kick = 0.55 },
    fight = { every = { min = 220, max = 900 }, kick = 0.30, tensionKick = 0.45 },
    reelFish = { every = { min = 140, max = 420 }, kick = 0.30 },
}

local FIGHT_EASE <const> = 6.0
local FIGHT_PUBLISH_INTERVAL <const> = 200
local FIGHT_STALE <const> = 1500

local rods = {}

local chains = {}

local fights = {}

local running = false

local BEND_SHARE = {}
local OMEGA = {}
local INERTIA_SHARE = {}

do
    local total, along = 0.0, 0.0
    local rodLength = 0.0

    for i = 1, SEGMENT_COUNT do
        rodLength = rodLength + SEGMENTS[i].length
    end

    for i = 1, SEGMENT_COUNT do
        local length <const> = SEGMENTS[i].length
        local mid <const> = (along + length * 0.5) / rodLength

        BEND_SHARE[i] = length * mid ^ 1.7
        total = total + BEND_SHARE[i]
        along = along + length
    end

    for i = 1, SEGMENT_COUNT do
        BEND_SHARE[i] = BEND_SHARE[i] / total

        local u <const> = (i - 1) / (SEGMENT_COUNT - 1)
        OMEGA[i] = 2.0 * math.pi * (FREQ_BUTT + (FREQ_TIP - FREQ_BUTT) * u)

        INERTIA_SHARE[i] = 0.25 + 0.75 * u
    end
end

local function roll(range)
    return range.min + math.random() * (range.max - range.min)
end

local function len(v)
    return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
end

local function cross(a, b)
    return vector3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

local function dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

function m.GetFightState(serverId)
    local fight <const> = fights[serverId]

    if not fight or GetGameTimer() - fight.target.at > FIGHT_STALE then
        return nil
    end

    return fight.shown
end

local function setFight(serverId, value)
    if not value then
        fights[serverId] = nil
        return
    end

    local fight = fights[serverId]

    if not fight then
        fight = { target = value, shown = { cursor = value.cursor, fish = value.fish, tension = value.tension, progress = value.progress, at = value.at } }
        fights[serverId] = fight
        return
    end

    fight.target = value
end

local function easeFights(dt)
    local k <const> = math.min(1.0, dt * FIGHT_EASE)

    for _, fight in pairs(fights) do
        local shown, target = fight.shown, fight.target

        shown.cursor = shown.cursor + (target.cursor - shown.cursor) * k
        shown.fish = shown.fish + (target.fish - shown.fish) * k
        shown.tension = shown.tension + (target.tension - shown.tension) * k
        shown.progress = shown.progress + (target.progress - shown.progress) * k
        shown.at = target.at
    end
end

local lastPublishedAt = 0
local published = false

function m.OnFightState(state)
    local serverId <const> = CPlayer().ServerID
    local now <const> = GetGameTimer()

    if not state then
        fights[serverId] = nil

        if published then
            published = false
            LocalPlayer.state:set(FIGHT_STATE, nil, true)
        end

        return
    end

    local value <const> = {
        cursor = math.max(-1.0, math.min(1.0, tonumber(state.cursor) or 0.0)),
        fish = math.max(-1.0, math.min(1.0, tonumber(state.fish) or 0.0)),
        tension = math.max(0.0, math.min(1.0, tonumber(state.tension) or 0.0)),
        progress = math.max(0.0, math.min(1.0, tonumber(state.progress) or 0.0)),
        at = now,
    }

    fights[serverId] = { target = value, shown = value }

    if now - lastPublishedAt >= FIGHT_PUBLISH_INTERVAL then
        lastPublishedAt = now
        published = true

        LocalPlayer.state:set(FIGHT_STATE, {
            c = math.floor(value.cursor * 100 + 0.5),
            f = math.floor(value.fish * 100 + 0.5),
            t = math.floor(value.tension * 100 + 0.5),
            p = math.floor(value.progress * 100 + 0.5),
        }, true)
    end
end

AddStateBagChangeHandler(FIGHT_STATE, nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)

    if serverId == 0 or serverId == CPlayer().ServerID then
        return
    end

    if type(value) ~= 'table' then
        setFight(serverId, nil)
        return
    end

    setFight(serverId, {
        cursor = (tonumber(value.c) or 0) / 100,
        fish = (tonumber(value.f) or 0) / 100,
        tension = (tonumber(value.t) or 0) / 100,
        progress = (tonumber(value.p) or 0) / 100,
        at = GetGameTimer(),
    })
end)

local function hasSegmentModels()
    return IsModelInCdimage(SEGMENTS[1].model) and IsModelInCdimage(SEGMENTS[SEGMENT_COUNT].model)
end

local function dropChain(chain)
    for i = 1, #chain.segments do
        if DoesEntityExist(chain.segments[i]) then
            GAME.DeleteEntity(chain.segments[i])
        end
    end

    chain.segments = {}
end

local function attachChain(chain)
    local parent = chain.butt
    local offset = BUTT_TOP

    for i = 1, SEGMENT_COUNT do
        local joint <const> = chain.joints[i]
        local segment <const> = chain.segments[i]

        AttachEntityToEntity(segment, parent, 0, 0.0, 0.0, offset, -joint.y * DEG, joint.x * DEG, 0.0, false, false, false, false, 2, true)

        parent = segment
        offset = SEGMENTS[i].length
    end
end

local function buildChain(butt)
    local pos <const> = GetEntityCoords(butt)
    local segments = {}

    for i = 1, SEGMENT_COUNT do
        local segment <const> = GAME.SpawnObject(SEGMENTS[i].model, pos, false, false, true, true)

        if not segment or segment == 0 then
            for j = 1, #segments do
                GAME.DeleteEntity(segments[j])
            end

            return nil
        end

        SetEntityCollision(segment, false, false)
        SetEntityCanBeDamaged(segment, false)
        segments[i] = segment
    end

    local joints = {}

    for i = 1, SEGMENT_COUNT do
        joints[i] = { x = 0.0, y = 0.0, vx = 0.0, vy = 0.0 }
    end

    local chain <const> = {
        butt = butt,
        segments = segments,
        joints = joints,
        alpha = vector3(0.0, 0.0, 0.0),
        accel = vector3(0.0, 0.0, 0.0),
        nextShakeAt = 0,
        phase = math.random() * 100.0,
    }

    attachChain(chain)

    return chain
end

function m.GetRodTip(serverId)
    local chain <const> = chains[serverId]

    if not chain or #chain.segments ~= SEGMENT_COUNT then
        return nil
    end

    return GetOffsetFromEntityInWorldCoords(chain.segments[SEGMENT_COUNT], 0.0, 0.0, SEGMENTS[SEGMENT_COUNT].length)
end

function m.GetRodHandle(serverId)
    local rod <const> = rods[serverId]

    if rod and DoesEntityExist(rod) then
        return rod
    end

    return nil
end

local function lineLoad(serverId, now)
    local line <const> = m.GetLine and m.GetLine(serverId)

    if not line or line.done or not line.floatPos then
        return 0.0, nil, nil, 0.0
    end

    local weight <const> = 0.75 + 0.25 * (line.weight or 1.0)
    local mode <const> = line.mode

    if mode == 'cast' then
        return line.landed and LOAD.cast or 0.0, line.floatPos, nil, 0.0
    end

    if mode == 'bite' then
        return LOAD.bite * weight, line.floatPos, 'bite', 0.3
    end

    if mode == 'fight' then
        local fight <const> = m.GetFightState(serverId)
        local tension <const> = fight and fight.tension or 0.35

        return (LOAD.fight + FIGHT_TENSION_LOAD * tension) * weight, line.floatPos, 'fight', tension
    end

    if mode == 'reel' then
        if line.fish then
            return LOAD.reelFish * weight, line.floatPos, 'reelFish', 0.2
        end

        return LOAD.reel, line.floatPos, nil, 0.0
    end

    return 0.0, nil, nil, 0.0
end

local function stepChain(chain, serverId, now, dt)
    local butt <const> = chain.butt

    local pos <const> = GetEntityCoords(butt)
    local right <const> = GetOffsetFromEntityInWorldCoords(butt, 1.0, 0.0, 0.0) - pos
    local forward <const> = GetOffsetFromEntityInWorldCoords(butt, 0.0, 1.0, 0.0) - pos
    local axis <const> = GetOffsetFromEntityInWorldCoords(butt, 0.0, 0.0, 1.0) - pos

    local smoothing <const> = math.min(1.0, dt / ACCEL_SMOOTHING)
    local omega = vector3(0.0, 0.0, 0.0)

    if chain.prevAxis then
        omega = cross(chain.prevAxis, axis) / dt
    end

    if chain.prevOmega then
        chain.alpha = chain.alpha + ((omega - chain.prevOmega) / dt - chain.alpha) * smoothing
    end

    local vel = vector3(0.0, 0.0, 0.0)

    if chain.prevPos then
        vel = (pos - chain.prevPos) / dt
    end

    if chain.prevVel then
        chain.accel = chain.accel + ((vel - chain.prevVel) / dt - chain.accel) * smoothing
    end

    if len(vel) > 30.0 or len(omega) > 60.0 then
        chain.alpha = vector3(0.0, 0.0, 0.0)
        chain.accel = vector3(0.0, 0.0, 0.0)
    end

    chain.prevAxis, chain.prevOmega, chain.prevPos, chain.prevVel = axis, omega, pos, vel

    local alphaLocal <const> = vector3(dot(chain.alpha, right), dot(chain.alpha, forward), 0.0)
    local tiltAccel <const> = vector3(alphaLocal.y, -alphaLocal.x, 0.0)

    local gravity <const> = vector3(0.0, 0.0, -9.81)
    local linear <const> = chain.accel - gravity
    local linearLocal <const> = vector3(dot(linear, right), dot(linear, forward), 0.0)

    local load, toward, shakeMode, tension = lineLoad(serverId, now)

    local targetX, targetY = 0.0, 0.0

    if toward and load > 0.0 then
        local tip <const> = m.GetRodTip(serverId) or (pos + axis * 2.5)
        local dir = toward - tip
        local dist <const> = len(dir)

        if dist > 0.05 then
            dir = dir / dist

            local px <const> = dot(dir, right)
            local py <const> = dot(dir, forward)
            local pz <const> = dot(dir, axis)
            local perp <const> = math.sqrt(px * px + py * py)

            if perp > 1e-4 then
                local towardLine <const> = math.atan(perp, pz)
                local bend <const> = math.min(towardLine * 0.92, load * MAX_BEND)

                targetX, targetY = bend * px / perp, bend * py / perp
            end
        end
    end

    if tension > 0.0 and (targetX ~= 0.0 or targetY ~= 0.0) then
        local t <const> = now / 1000.0 + chain.phase
        local wobble <const> = TREMBLE * (0.25 + tension) * (math.sin(t * TREMBLE_FREQ[1] * 2.0 * math.pi) + 0.5 * math.sin(t * TREMBLE_FREQ[2] * 2.0 * math.pi + 1.3))
        local norm <const> = math.sqrt(targetX * targetX + targetY * targetY)

        targetX = targetX + wobble * targetX / norm
        targetY = targetY + wobble * targetY / norm
    end

    local kickX, kickY = 0.0, 0.0

    if shakeMode ~= chain.shakeMode then
        chain.shakeMode = shakeMode
        chain.nextShakeAt = now + 150
    end

    if shakeMode and now >= chain.nextShakeAt then
        local shake <const> = SHAKES[shakeMode]
        local kick = shake.kick + (shake.tensionKick or 0.0) * tension
        local norm <const> = math.sqrt(targetX * targetX + targetY * targetY)

        if norm > 1e-4 then
            local side <const> = (math.random() * 2.0 - 1.0) * 0.6
            local ux, uy = targetX / norm, targetY / norm
            kickX = (ux - uy * side) * kick
            kickY = (uy + ux * side) * kick
        end

        chain.nextShakeAt = now + roll(shake.every)
    end

    local steps <const> = math.min(MAX_STEPS, math.max(1, math.ceil(dt / STEP)))
    local h <const> = dt / steps
    local joints <const> = chain.joints

    for i = 1, SEGMENT_COUNT do
        local share <const> = BEND_SHARE[i]
        local joint <const> = joints[i]
        local w <const> = OMEGA[i]
        local k <const> = w * w
        local c <const> = 2.0 * DAMPING * w

        local tx <const> = targetX * share
        local ty <const> = targetY * share

        local inertia <const> = INERTIA_SHARE[i] * share * SEGMENT_COUNT
        local ix <const> = -(tiltAccel.x * ANGULAR_INERTIA + linearLocal.x * LINEAR_INERTIA) * inertia
        local iy <const> = -(tiltAccel.y * ANGULAR_INERTIA + linearLocal.y * LINEAR_INERTIA) * inertia

        joint.vx = joint.vx + kickX * share * SEGMENT_COUNT * INERTIA_SHARE[i]
        joint.vy = joint.vy + kickY * share * SEGMENT_COUNT * INERTIA_SHARE[i]

        for _ = 1, steps do
            local ax <const> = k * (tx - joint.x) - c * joint.vx + ix
            local ay <const> = k * (ty - joint.y) - c * joint.vy + iy

            joint.vx = joint.vx + ax * h
            joint.vy = joint.vy + ay * h
            joint.x = joint.x + joint.vx * h
            joint.y = joint.y + joint.vy * h
        end

        local angle <const> = math.sqrt(joint.x * joint.x + joint.y * joint.y)

        if angle > MAX_JOINT_ANGLE then
            local s <const> = MAX_JOINT_ANGLE / angle
            joint.x, joint.y = joint.x * s, joint.y * s
            joint.vx, joint.vy = joint.vx * 0.5, joint.vy * 0.5
        end
    end

    attachChain(chain)
end

local function rodLoop()
    if running then
        return
    end

    running = true

    m:Thread(function()
        local last = GetGameTimer()
        local modelsChecked, modelsPresent = false, false

        while next(rods) or next(chains) do
            local now <const> = GetGameTimer()
            local dt <const> = math.max(0.001, math.min(0.1, (now - last) / 1000.0))
            last = now

            if not modelsChecked then
                modelsChecked, modelsPresent = true, hasSegmentModels()
            end

            easeFights(dt)

            local camCoords <const> = GetFinalRenderedCamCoord()
            local anyBuilt = false

            for serverId, chain in pairs(chains) do
                local butt <const> = rods[serverId]

                if butt ~= chain.butt or not DoesEntityExist(chain.butt) or #(GetEntityCoords(chain.butt) - camCoords) > DROP_DISTANCE then
                    dropChain(chain)
                    chains[serverId] = nil
                end
            end

            for serverId, butt in pairs(rods) do
                if not DoesEntityExist(butt) then
                    rods[serverId] = nil
                elseif modelsPresent then
                    local chain = chains[serverId]

                    if not chain and #(GetEntityCoords(butt) - camCoords) <= BUILD_DISTANCE then
                        chain = buildChain(butt)
                        chains[serverId] = chain
                    end

                    if chain then
                        anyBuilt = true

                        local visible <const> = IsEntityVisible(butt)

                        for i = 1, SEGMENT_COUNT do
                            if IsEntityVisible(chain.segments[i]) ~= visible then
                                SetEntityVisible(chain.segments[i], visible, false)
                            end
                        end

                        stepChain(chain, serverId, now, dt)
                    end
                end
            end

            Wait(anyBuilt and 0 or 250)
        end

        running = false
    end)
end

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= ROD_GROUP then
        return
    end

    rods[netAttachedEntity.toPlayerServerId] = netAttachedEntity.handle
    rodLoop()
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= ROD_GROUP then
        return
    end

    local serverId <const> = netAttachedEntity.toPlayerServerId

    if rods[serverId] == netAttachedEntity.handle then
        rods[serverId] = nil
    end

    local chain <const> = chains[serverId]

    if chain and chain.butt == netAttachedEntity.handle then
        dropChain(chain)
        chains[serverId] = nil
    end
end)

m:OnStop(function()
    for _, chain in pairs(chains) do
        dropChain(chain)
    end

    if published then
        LocalPlayer.state:set(FIGHT_STATE, nil, true)
    end
end)
