--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()

local vehicleMod = Modules.Get('vehicle')

local RANGE <const> = 80.0

local PTFX_KEEP_MS <const> = 3000

local function playEffects(effects, point)
    for i = 1, #effects do
        local effect <const> = effects[i]
        local freeAsset <const> = GAME.RequestNamedPtfxAsset(effect.asset)

        UseParticleFxAsset(effect.asset)

        if effect.colour then
            SetParticleFxNonLoopedColour(effect.colour.x, effect.colour.y, effect.colour.z)
        end

        StartParticleFxNonLoopedAtCoord(effect.name, point.x, point.y, point.z, 0.0, 0.0, 0.0, effect.scale or 1.0, false, false, false)

        m:Thread(function()
            Wait(PTFX_KEEP_MS)
            freeAsset()
        end)
    end
end

function m.PlayRip(flow, vehicleNetId)
    local points <const> = {}
    local pump <const> = m.FindPump(flow.pump)

    if pump and DoesEntityExist(pump.entity) then
        points.pump = m.GetPumpHoseAnchor(pump, flow.side)
    end

    local vehicle <const> = vehicleNetId and NetworkGetEntityFromNetworkId(vehicleNetId) or 0

    if vehicle ~= 0 and DoesEntityExist(vehicle) then
        points.vehicle = vehicleMod.GetVehicleFuelPoint(vehicle, flow.pump)
    end

    local origin <const> = points.pump or points.vehicle

    if not origin or #(CPlayer().Coords - origin) > RANGE then
        return
    end

    m:Thread(function()
        for place, point in pairs(points) do
            playEffects(CFG.RipEffects[place] or {}, point)
        end

        for i = 1, #CFG.RipSounds do
            local sound <const> = CFG.RipSounds[i]

            PlaySoundFromCoord(-1, sound.name, origin.x, origin.y, origin.z, sound.set, false, sound.range or 40, false)
        end
    end)
end

if DEV then
    RegisterCommand('pumprip', function()
        local pump <const> = m.GetNearestPump(CPlayer().Coords)

        if not pump then
            IO.Warn('[gas-stations-gta5] no pump near you')
            return
        end

        local vehicle <const>, distance <const> = GAME.GetClosestVehicle(pump.coords)
        local netId <const> = vehicle ~= -1 and distance < 15.0 and NetworkGetEntityIsNetworked(vehicle) and NetworkGetNetworkIdFromEntity(vehicle) or nil

        m.PlayRip({ pump = pump.coords, side = 1 }, netId)
    end, false)
end
