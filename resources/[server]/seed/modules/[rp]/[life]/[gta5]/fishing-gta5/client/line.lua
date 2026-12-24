--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")

local LINE_STATE <const> = 'fishingLine'
local ROD_GROUP <const> = `fishing_fishing_rod`

local FLOAT_MODEL <const> = `prop_golf_ball`

local LINE_COLOUR <const> = { 150, 158, 154 }
local LINE_ALPHA_DAY <const> = 175
local LINE_ALPHA_NIGHT <const> = 60

local LINE_SEGMENTS <const> = 16

local SAG <const> = { cast = 0.05, bite = 0.0, fight = 0.0, reel = 0.015 }

local FLIGHT_SAG <const> = 0.015

local TREMBLE <const> = { bite = 0.02, fight = 0.012 }

local DRAW_DISTANCE <const> = 80.0

local CAST_RELEASE_CLIP <const> = 1530
local CAST_RELEASE_FALLBACK <const> = 450
local CAST_SOUND_PEAK <const> = 450
local CAST_FLIGHT <const> = 900

local castRelease = nil

local function getCastRelease()
    if not castRelease then
        castRelease = DoesAnimDictExist('seed@fishing') and CAST_RELEASE_CLIP or CAST_RELEASE_FALLBACK
    end

    return castRelease
end

local CAST_ARC_SHARE <const> = 0.15
local CAST_ARC_MAX <const> = 2.0
local REEL_DURATION <const> = 900
local REEL_FISH_DURATION <const> = 1300
local REEL_FISH_LIFT <const> = 0.8
local TWITCH_DURATION <const> = 450

local PTFX_ASSET <const> = 'core'
local SPLASH_LIFT <const> = 0.05
local SPLASHES <const> = {
    bite = {
        layers = {
            { effect = 'water_splash_obj_in', scale = { min = 2.2, max = 2.6 } },
            { effect = 'water_splash_ped', scale = { min = 1.6, max = 2.0 } },
        },
    },
    struggle = {
        layers = {
            { effect = 'water_splash_obj_in', scale = { min = 1.2, max = 1.6 } },
        },
        every = { min = 250, max = 600 },
    },
    thrash = {
        layers = {
            { effect = 'water_splash_ped', scale = { min = 1.5, max = 2.2 } },
            { effect = 'water_splash_obj_in', scale = { min = 1.3, max = 1.9 } },
        },
        every = { min = 350, max = 1000 },
    },
    catch = {
        layers = {
            { effect = 'water_splash_ped_out', scale = { min = 2.0, max = 2.4 } },
            { effect = 'water_splash_obj_in', scale = { min = 1.6, max = 2.0 } },
        },
    },
}

local THRASH_OF_MODE <const> = { bite = 'struggle', fight = 'thrash' }

local LATE_SPLASH <const> = 300

local STALE_STATE <const> = 3

local CAST_DISTANCES <const> = { 12.0, 9.0, 6.0, 4.0 }
local CAST_SPREAD <const> = 1.5
local CAST_MAX_DROP <const> = 15.0

local FIGHT_RUN <const> = 3.5
local FIGHT_REEL_IN <const> = 6.0
local FIGHT_MIN_DISTANCE <const> = 2.5
local FIGHT_SWIM <const> = 1.6

local fightPosition

local lines = {}

local rods = {}

local tipOffsets = {}

local drawing = false

function m.GetCastTarget(playerPed)
    local headZ <const> = GetPedBoneCoords(playerPed, 31086, 0.0, 0.0, 0.0).z
    local ahead <const> = (math.random() * 2 - 1) * CAST_SPREAD
    local aside <const> = (math.random() * 2 - 1) * CAST_SPREAD

    for i = 1, #CAST_DISTANCES do
        local point <const> = GetOffsetFromEntityInWorldCoords(playerPed, aside, CAST_DISTANCES[i] + ahead, 0.0)
        local result, waterZ = TestVerticalProbeAgainstAllWater(point.x, point.y, headZ, rageE.TraceFlags.IntersectWorld)

        if result == rageE.WaterTestResult.SCRIPT_WATER_TEST_RESULT_WATER and headZ - waterZ <= CAST_MAX_DROP then
            return vector3(point.x, point.y, waterZ)
        end
    end

    local _, waterCoords = m.WaterCheck(playerPed)

    return waterCoords
end

local function rodTip(rod)
    local model <const> = GetEntityModel(rod)
    local offset = tipOffsets[model]

    if not offset then
        local min, max = GetModelDimensions(model)
        local axis, extent = 'x', -1.0

        for _, a in ipairs({ 'x', 'y', 'z' }) do
            if max[a] - min[a] > extent then
                axis, extent = a, max[a] - min[a]
            end
        end

        local far <const> = math.abs(max[axis]) >= math.abs(min[axis]) and max[axis] or min[axis]

        offset = vector3(axis == 'x' and far or 0.0, axis == 'y' and far or 0.0, axis == 'z' and far or 0.0)
        tipOffsets[model] = offset
    end

    return GetOffsetFromEntityInWorldCoords(rod, offset.x, offset.y, offset.z)
end

local function surfaceZ(target)
    local found, height = GetWaterHeight(target.x, target.y, target.z + 1.0)

    if found and math.abs(height - target.z) < 1.0 then
        return height
    end

    return target.z
end

local function isInFlight(line, now)
    local flight <const> = now - line.since - getCastRelease()
    return line.mode == 'cast' and flight >= 0 and flight < CAST_FLIGHT
end

fightPosition = function(line, tip, now, elapsed)
    local target <const> = line.target
    local t <const> = elapsed / 1000
    local fight <const> = m.GetFightState and m.GetFightState(line.serverId)

    local wanted

    if fight then
        local out = vector3(target.x - tip.x, target.y - tip.y, 0.0)
        local outLength <const> = #out

        out = outLength > 0.01 and out / outLength or vector3(0.0, 1.0, 0.0)

        local right <const> = vector3(out.y, -out.x, 0.0)
        local inward <const> = math.min(fight.progress * FIGHT_REEL_IN, math.max(0.0, outLength - FIGHT_MIN_DISTANCE))

        wanted = target - out * inward + right * (fight.fish * FIGHT_RUN)
            + vector3(math.sin(t * 1.7) * 0.25, math.sin(t * 1.3) * 0.25, 0.0)
        wanted = vector3(wanted.x, wanted.y, surfaceZ(target) - 0.25 - 0.35 * fight.tension - math.abs(math.sin(t * 3.1)) * 0.08)
    else
        local x <const> = math.sin(t * 0.9) * 1.4 + math.sin(t * 2.3) * 0.3
        local y <const> = math.sin(t * 0.7) * 0.9
        wanted = vector3(target.x + x, target.y + y, surfaceZ(target) - 0.3 - math.abs(math.sin(t * 3.1)) * 0.1)
    end

    if not line.fightPos then
        line.fightPos = line.floatPos or target
    end

    local dt <const> = math.min(0.1, (now - (line.fightAt or now)) / 1000)
    line.fightAt = now
    line.fightPos = line.fightPos + (wanted - line.fightPos) * math.min(1.0, dt * FIGHT_SWIM)

    return line.fightPos
end

local function bringsFish(line)
    return line.mode == 'reel' and line.fish == true and line.f ~= nil
end

local function pedOf(serverId)
    local player <const> = GetPlayerFromServerId(serverId)
    return player ~= -1 and GetPlayerPed(player) or nil
end

local function floatPosition(line, tip, now)
    local elapsed <const> = now - line.since
    local target <const> = line.target

    if line.mode == 'cast' then
        local flight <const> = elapsed - getCastRelease()

        if flight < 0 then
            return nil
        end

        if flight < CAST_FLIGHT then
            line.releasePos = line.releasePos or tip

            local from <const> = line.releasePos
            local u <const> = flight / CAST_FLIGHT

            local ahead <const> = 1.0 - (1.0 - u) ^ 1.5
            local height <const> = math.min(CAST_ARC_MAX, #(target - from) * CAST_ARC_SHARE)
            local flat <const> = from + (target - from) * ahead

            return vector3(flat.x, flat.y, from.z + (target.z - from.z) * u + height * 4.0 * u * (1.0 - u))
        end

        local z = surfaceZ(target) + 0.01 + math.sin(now / 600) * 0.012

        if line.twitchAt then
            local u <const> = (now - line.twitchAt) / TWITCH_DURATION

            if u < 1.0 then
                z = z - math.abs(math.sin(u * math.pi * 3.0)) * (1.0 - u) * 0.07
            end
        end

        return vector3(target.x, target.y, z)
    end

    if line.mode == 'bite' then
        local dip <const> = math.min(elapsed / 150, 1.0) * 0.18 + math.abs(math.sin(elapsed / 90)) * 0.08
        return vector3(target.x + math.sin(elapsed / 130) * 0.05, target.y + math.sin(elapsed / 170) * 0.05, surfaceZ(target) - dip)
    end

    if line.mode == 'fight' then
        return fightPosition(line, tip, now, elapsed)
    end

    local from <const> = line.reelFrom or target

    if bringsFish(line) then
        local ped <const> = pedOf(line.serverId)

        if ped then
            local grab <const> = m.GetLandGrab()
            local to <const> = GetOffsetFromEntityInWorldCoords(ped, grab.x, grab.y, grab.z)
            local u <const> = math.min(elapsed / REEL_FISH_DURATION, 1.0)
            local e <const> = u * u * (3.0 - 2.0 * u)

            return from + (to - from) * e + vector3(0.0, 0.0, math.sin(u * math.pi) * REEL_FISH_LIFT)
        end
    end

    local u <const> = math.min(elapsed / REEL_DURATION, 1.0)
    local lift <const> = line.fish and 0.8 or 0.3

    return from + (tip - from) * (u * u) + vector3(0.0, 0.0, math.sin(u * math.pi) * lift)
end

local function roll(range)
    return range.min + math.random() * (range.max - range.min)
end

local function splash(kind, x, y, z)
    local layers <const> = SPLASHES[kind].layers

    GAME.RequestNamedPtfxAsset(PTFX_ASSET)

    for i = 1, #layers do
        UseParticleFxAsset(PTFX_ASSET)
        StartParticleFxNonLoopedAtCoord(layers[i].effect, x, y, z + SPLASH_LIFT, 0.0, 0.0, math.random() * 360.0, roll(layers[i].scale), false, false, false)
    end
end

local function thrash(line, pos, now)
    local kind <const> = THRASH_OF_MODE[line.mode]

    if not kind then
        line.nextThrashAt = nil
        return
    end

    if line.nextThrashAt and now < line.nextThrashAt then
        return
    end

    if line.nextThrashAt then
        splash(kind, pos.x, pos.y, surfaceZ(line.target))
    end

    line.nextThrashAt = now + roll(SPLASHES[kind].every)
end

local function dropFloat(line)
    if line.float then
        GAME.DeleteEntity(line.float)
        line.float = nil
    end

    if m.LineFishDone then
        m.LineFishDone(line.serverId)
    end
end


local function spawnFloat(line, pos)
    local float <const> = GAME.SpawnObject(FLOAT_MODEL, pos, false, false, true, true)

    if not float or float == 0 then
        return
    end

    SetEntityCollision(float, false, false)
    FreezeEntityPosition(float, true)

    line.float = float
end

local function daylight()
    local hour <const> = GetClockHours() + GetClockMinutes() / 60

    return math.max(0.0, math.min(1.0, math.min(hour - 5.0, 21.0 - hour) / 3.0))
end

local function drawCurve(tip, pos, sag, tremble, waterZ, now, alpha)
    local way <const> = pos - tip
    local dip <const> = #way * sag
    local quiver <const> = tremble * math.sin(now / 11)

    local prev = tip

    for i = 1, LINE_SEGMENTS do
        local u <const> = i / LINE_SEGMENTS
        local bow <const> = 4.0 * u * (1.0 - u)
        local point = tip + way * u
        local z = point.z - (dip - quiver) * bow

        if waterZ and z < waterZ then
            z = waterZ
        end

        point = vector3(point.x, point.y, z)

        DrawLine(prev.x, prev.y, prev.z, point.x, point.y, point.z, LINE_COLOUR[1], LINE_COLOUR[2], LINE_COLOUR[3], alpha)
        prev = point
    end
end

local function drawLine(line, rod, now, alpha)
    if line.mode == 'reel' and now - line.since >= (bringsFish(line) and REEL_FISH_DURATION or REEL_DURATION) then
        line.done = true
        dropFloat(line)
        return
    end

    local tip <const> = m.GetRodTip and m.GetRodTip(line.serverId) or rodTip(rod)
    local pos <const> = floatPosition(line, tip, now)

    if not pos then
        dropFloat(line)
        return
    end

    if line.mode == 'cast' and not line.landed then
        local landedFor <const> = now - line.since - getCastRelease() - CAST_FLIGHT

        if landedFor >= 0 then
            line.landed = true

            if landedFor <= LATE_SPLASH then
                m.PlaySoundAt('splash', pos)
            end
        end
    end

    if bringsFish(line) then
        if line.float then
            GAME.DeleteEntity(line.float)
            line.float = nil
        end

        local ped <const> = pedOf(line.serverId)

        if ped and m.LineFishAt then
            m.LineFishAt(line.serverId, ped, line.f, pos)
        end
    else
        if not line.float then
            spawnFloat(line, pos)
        end

        if line.float then
            SetEntityCoordsNoOffset(line.float, pos.x, pos.y, pos.z, false, false, false)
        end
    end

    line.floatPos = pos

    thrash(line, pos, now)

    local floating <const> = line.mode == 'cast' and line.landed
    local sag <const> = isInFlight(line, now) and FLIGHT_SAG or SAG[line.mode] or 0.0

    drawCurve(tip, pos, sag, TREMBLE[line.mode] or 0.0, floating and surfaceZ(line.target) or nil, now, alpha)
end

local function startDrawing()
    if drawing then
        return
    end

    drawing = true

    m:Thread(function()
        while next(lines) do
            local now <const> = GetGameTimer()
            local camCoords <const> = GetFinalRenderedCamCoord()
            local alpha <const> = math.floor(LINE_ALPHA_NIGHT + (LINE_ALPHA_DAY - LINE_ALPHA_NIGHT) * daylight())
            local anyDrawn = false

            for serverId, line in pairs(lines) do
                local rod <const> = rods[serverId]

                if not line.done and rod and DoesEntityExist(rod) and #(GetEntityCoords(rod) - camCoords) <= DRAW_DISTANCE then
                    local ok <const>, err <const> = pcall(drawLine, line, rod, now, alpha)

                    if not ok then
                        IO.Warn(("[fishing] ligne de %d abandonnée : %s"):format(serverId, tostring(err)))
                        line.done = true
                        dropFloat(line)
                    end

                    anyDrawn = anyDrawn or line.floatPos ~= nil
                else
                    dropFloat(line)
                end
            end

            Wait(anyDrawn and 0 or 250)
        end

        drawing = false
    end)
end

local function playOnPed(serverId, kind)
    local player <const> = GetPlayerFromServerId(serverId)

    if player ~= -1 then
        m.PlaySoundAt(kind, GetEntityCoords(GetPlayerPed(player)))
    end
end

local function applyLine(serverId, value)
    local line = lines[serverId]

    if type(value) ~= 'table' then
        if line then
            dropFloat(line)
            lines[serverId] = nil
        end

        return
    end

    local now <const> = GetGameTimer()
    local fresh <const> = GetCloudTimeAsInt() - (value.at or 0) <= STALE_STATE

    local since <const> = fresh and now or now - 60000

    if not line or line.cast ~= value.cast then
        if line then
            dropFloat(line)
        end

        line = {
            serverId = serverId,
            cast = value.cast,
            target = vector3(value.x, value.y, value.z),
            mode = 'cast',
            nib = value.nib or 0,
            since = since,
            landed = not fresh,
        }

        lines[serverId] = line

        if fresh and value.mode == 'cast' then
            local delay <const> = getCastRelease() - CAST_SOUND_PEAK

            m:Thread(function()
                Wait(math.max(0, delay))
                playOnPed(serverId, 'cast')
            end)
        end
    end

    line.weight = tonumber(value.w) or line.weight

    if value.nib and value.nib ~= line.nib then
        line.nib = value.nib

        if fresh and line.mode == 'cast' and line.landed then
            line.twitchAt = now
            m.PlaySoundAt('nibble', line.floatPos or line.target)
        end
    end

    if value.mode ~= line.mode then
        local floatPos <const> = line.floatPos or line.target

        line.mode, line.since, line.fish, line.f = value.mode, since, value.fish, value.f
        line.landed = true

        if value.mode == 'reel' then
            line.reelFrom = floatPos
        elseif value.mode == 'snap' then
            line.done = true
            dropFloat(line)
        end

        if fresh then
            if value.mode == 'bite' then
                m.PlaySoundAt('bite', floatPos)
                splash('bite', floatPos.x, floatPos.y, surfaceZ(line.target))
            elseif value.mode == 'fight' then
                playOnPed(serverId, 'hookset')
            elseif value.mode == 'snap' then
                playOnPed(serverId, 'snap')
            elseif value.mode == 'reel' then
                playOnPed(serverId, 'reel_in')

                if value.fish == true then
                    m.PlaySoundAt('catch', floatPos)
                    splash('catch', floatPos.x, floatPos.y, surfaceZ(line.target))
                elseif value.fish == false then
                    m.PlaySoundAt('escape', floatPos)
                end
            end
        end
    end

    startDrawing()
end

function m.GetLine(serverId)
    return lines[serverId]
end

local ownLine = nil
local castCount = 0

local function setOwnLine(value)
    if value then
        value.at = GetCloudTimeAsInt()
    end

    ownLine = value

    LocalPlayer.state:set(LINE_STATE, value, true)
    applyLine(CPlayer().ServerID, value)
end

local function updateOwnLine(changes)
    if not ownLine then
        return
    end

    local value = {}

    for k, v in pairs(ownLine) do
        value[k] = v
    end

    for k, v in pairs(changes) do
        value[k] = v
    end

    setOwnLine(value)
end

function m.LineCast(target)
    castCount = castCount + 1
    setOwnLine({ cast = castCount, x = target.x, y = target.y, z = target.z, mode = 'cast', nib = 0 })
end

function m.LineNibble()
    if ownLine and ownLine.mode == 'cast' then
        updateOwnLine({ nib = ownLine.nib + 1 })
    end
end

function m.LineBite(weight)
    updateOwnLine({ mode = 'bite', w = weight })
end

function m.LineHooked()
    updateOwnLine({ mode = 'fight' })
end

function m.LineReel(fish, species)
    if ownLine and ownLine.mode ~= 'reel' and ownLine.mode ~= 'snap' then
        updateOwnLine({ mode = 'reel', fish = fish, f = species })
    end
end

function m.GetReelFishDuration()
    return REEL_FISH_DURATION
end

function m.LineSnap()
    updateOwnLine({ mode = 'snap' })
end

function m.LineClear()
    if ownLine then
        setOwnLine(nil)
    end
end

AddStateBagChangeHandler(LINE_STATE, nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)

    if serverId == 0 or serverId == CPlayer().ServerID then
        return
    end

    applyLine(serverId, value)
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= ROD_GROUP then
        return
    end

    rods[netAttachedEntity.toPlayerServerId] = netAttachedEntity.handle
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= ROD_GROUP then
        return
    end

    if rods[netAttachedEntity.toPlayerServerId] == netAttachedEntity.handle then
        rods[netAttachedEntity.toPlayerServerId] = nil
    end
end)

m:OnStop(function()
    for _, line in pairs(lines) do
        dropFloat(line)
    end

    if ownLine then
        LocalPlayer.state:set(LINE_STATE, nil, true)
    end
end)
