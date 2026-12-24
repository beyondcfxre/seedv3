--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()
local Fuel = m.Fuel

local vehicleMod = Modules.Get('vehicle')

local HOSE_STATE <const> = 'fuelHose'
local NOZZLE_GROUP <const> = `fuel_nozzle`
local TICK_MS <const> = 150

local ROPE_SLACK <const> = 0.15
local ROPE_MIN <const> = 0.8
local ROPE_RETUNE <const> = 0.2

local FALLBACK_ROPE_TYPE <const> = 4

local hoses = {}

local handNozzles = {}

local running = false

function m.IsSlotHosed(key)
    for _, hose in pairs(hoses) do
        if Fuel.SlotKey(hose.pump, hose.side) == key then
            return true
        end
    end

    return false
end

local function ensureRopeTextures()
    if RopeAreTexturesLoaded() then
        return
    end

    RopeLoadTextures()

    local giveUpAt <const> = GetGameTimer() + 3000

    while not RopeAreTexturesLoaded() and GetGameTimer() < giveUpAt do
        Wait(0)
    end
end

local ropeType

local function hoseRopeType()
    if ropeType then
        return ropeType
    end

    local c <const> = CFG.HoseRope
    local key <const> = ('fuelRope:%d'):format(GetHashKey(json.encode({ c.sections, c.radius, c.texture, c.normalMap, c.uvScale.x, c.uvScale.y, c.specular, c.bumpiness, c.colour })))
    local known <const> = LocalPlayer.state[key]

    if known then
        ropeType = known
        return ropeType
    end

    ropeType = RegisterRopeData(c.sections, c.radius, c.texture, c.normalMap, 1.0, c.uvScale.x, c.uvScale.y, c.specular.fresnel, c.specular.falloff, c.specular.intensity, c.bumpiness, c.colour)

    if ropeType < 0 then
        IO.Warn('[gas-stations-gta5] the rope data of the hose could not be registered, a rope of the game is used')
        ropeType = FALLBACK_ROPE_TYPE
    else
        LocalPlayer.state:set(key, ropeType, false)
    end

    return ropeType
end

local function dropRope(hose)
    if hose.rope then
        DeleteRope(hose.rope)
        hose.rope, hose.ropeEnd = nil, nil
    end
end

local function dropHose(hose)
    dropRope(hose)

    if hose.plug then
        GAME.DeleteEntity(hose.plug)
        hose.plug = nil
    end
end

function m.GetNozzleOffset(vehicle, near)
    local point <const> = vehicleMod.GetVehicleFuelPoint(vehicle, near)

    return GetOffsetFromEntityGivenWorldCoords(vehicle, point.x, point.y, point.z) + CFG.NozzleOnVehicle.offset
end

function m.GetNozzlePromptAnchor(vehicle, near)
    local bone <const>, lift <const> = vehicleMod.GetVehicleFuelBone(vehicle)

    if not bone then
        return nil, m.GetNozzleOffset(vehicle, near)
    end

    return bone, lift and lift + CFG.NozzleOnVehicle.offset or CFG.NozzleOnVehicle.offset
end

function m.AttachNozzle(vehicle, near)
    local offset <const> = m.GetNozzleOffset(vehicle, near)
    local rotation <const> = CFG.NozzleOnVehicle.rotation
    local point <const> = GetOffsetFromEntityInWorldCoords(vehicle, offset.x, offset.y, offset.z)
    local plug <const> = GAME.SpawnObject(CFG.NozzleModel, point, false, nil, true, true)

    SetEntityCompletelyDisableCollision(plug, false, true)

    AttachEntityToEntity(plug, vehicle, 0, offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, false, false, false, false, 2, true)

    return plug
end

local function plugPistol(hose)
    local vehicle <const> = NetworkGetEntityFromNetworkId(hose.veh)

    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    hose.plug = m.AttachNozzle(vehicle, hose.pump)
end

local function endOf(serverId, hose)
    if hose.veh then
        return hose.plug
    end

    local nozzle <const> = handNozzles[serverId]

    if nozzle and DoesEntityExist(nozzle.handle) then
        return nozzle.handle
    end

    local player <const> = GetPlayerFromServerId(serverId)

    return player ~= -1 and GetPlayerPed(player) or nil
end

local function endPoint(hose, ending)
    if ending == hose.plug or (hose.veh == nil and GetEntityType(ending) == 3) then
        return GetOffsetFromEntityInWorldCoords(ending, CFG.NozzleHosePoint.x, CFG.NozzleHosePoint.y, CFG.NozzleHosePoint.z)
    end

    return GetEntityCoords(ending)
end

local function wayLength(from, to)
    return math.max(ROPE_MIN, #(from - to) + ROPE_SLACK)
end

local function tieRope(serverId, hose)
    local pump <const> = m.FindPump(hose.pump)
    local ending <const> = endOf(serverId, hose)

    if not pump or not pump.entity or not DoesEntityExist(pump.entity) or not ending or not DoesEntityExist(ending) then
        dropRope(hose)
        return
    end

    if hose.rope and hose.ropeEnd == ending then
        return
    end

    dropRope(hose)

    local kind <const> = hoseRopeType()
    ensureRopeTextures()

    local from <const> = m.GetPumpHoseAnchor(pump, hose.side)
    local to <const> = endPoint(hose, ending)
    local length <const> = wayLength(from, to)

    local rope <const> = AddRope(from.x, from.y, from.z, 0.0, 0.0, 0.0, length, kind, CFG.HoseMaxLength + 1.0, 0.0, 1.0, false, false, false, 1.0, false)
    ActivatePhysics(rope)
    AttachEntitiesToRope(rope, pump.entity, ending, from.x, from.y, from.z, to.x, to.y, to.z, length, false, false, nil, nil)

    hose.rope, hose.ropeEnd, hose.ropeLength = rope, ending, length
end

local function followWay(hose)
    local pump <const> = m.FindPump(hose.pump)

    if not hose.rope or not hose.ropeEnd or not DoesEntityExist(hose.ropeEnd) or not pump or not DoesEntityExist(pump.entity) then
        return
    end

    local wanted <const> = wayLength(m.GetPumpHoseAnchor(pump, hose.side), endPoint(hose, hose.ropeEnd))

    if math.abs(wanted - hose.ropeLength) > ROPE_RETUNE then
        hose.ropeLength = hose.ropeLength + (wanted - hose.ropeLength) * 0.5
        RopeForceLength(hose.rope, hose.ropeLength)
    end
end

local function run()
    if running then
        return
    end

    running = true

    m:Thread(function()
        while next(hoses) do
            for serverId, hose in pairs(hoses) do
                if GetPlayerFromServerId(serverId) == -1 then
                    dropHose(hose)
                    hoses[serverId] = nil
                else
                    if hose.veh and not hose.plug then
                        plugPistol(hose)
                    end

                    tieRope(serverId, hose)
                    followWay(hose)
                end
            end

            Wait(TICK_MS)
        end

        running = false
    end)
end

AddStateBagChangeHandler(HOSE_STATE, nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)

    if serverId == 0 then
        return
    end

    local hose = hoses[serverId]

    if not value then
        if hose then
            dropHose(hose)
            hoses[serverId] = nil
        end

        return
    end

    if hose and hose.veh ~= value.veh then
        dropHose(hose)
    end

    hose = hose or {}
    hose.pump, hose.side, hose.veh = value.pump, value.side, value.veh
    hoses[serverId] = hose

    run()
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= NOZZLE_GROUP then
        return
    end

    SetEntityCompletelyDisableCollision(netAttachedEntity.handle, false, true)
    handNozzles[netAttachedEntity.toPlayerServerId] = netAttachedEntity
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= NOZZLE_GROUP then
        return
    end

    handNozzles[netAttachedEntity.toPlayerServerId] = nil
end)

m:OnStop(function()
    for _, hose in pairs(hoses) do
        dropHose(hose)
    end
end)
