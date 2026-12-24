--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local SCFG = m.ServerConfig or {}
local MAX_AMMO <const> = 100000
local WINDOW_MS <const> = 60 * 1000

local ledgers = {}

local function ledgerFor(playerId)
    local ledger = ledgers[playerId]

    if not ledger then
        ledger = m.AmmoLedger.New()
        ledgers[playerId] = ledger
    end

    return ledger
end

m.Ammo = ledgers

function m.TrackAmmo(playerId, weapon, ammo, source)
    weapon, ammo = tonumber(weapon), tonumber(ammo)

    if not weapon or not ammo or weapon == 0 or ammo < 0 or ammo > MAX_AMMO then
        return false
    end

    if not m.Allow(('ammo:%d'):format(playerId), 120, 60000) then
        return false
    end

    local gain = ledgerFor(playerId):Track(weapon, ammo)

    if gain <= 0 then
        return true
    end

    if not m.IsAlive(playerId) then
        return true
    end

    if source and source ~= '' then
        return true
    end

    local totalGain = ledgerFor(playerId):TotalGain(weapon, WINDOW_MS)

    if totalGain > (SCFG.MaxAmmoGainPerMinute or 500) then
        m.Report(playerId, 'ammo.spawn', ('weapon %s gained %d ammo in a minute'):format(tostring(weapon), totalGain), 2)
    end

    return true
end

function m.GetAmmo(playerId, weapon)
    local ledger = ledgers[playerId]
    return ledger and ledger:Get(tonumber(weapon) or 0) or 0
end

m:OnNet('ammo', function(playerId, weapon, ammo, source)
    m.TrackAmmo(playerId, weapon, ammo, type(source) == 'string' and source or nil)
end)

m:OnNet('weaponAmmo', function(playerId, weapon, ammo)
    m.TrackAmmo(playerId, weapon, ammo)
end)

AddEventHandler('playerDropped', function()
    ledgers[source] = nil
end)

CreateThread(function()
    while true do
        Wait(5 * 60 * 1000)

        for _, ledger in pairs(ledgers) do
            ledger:Prune()
        end
    end
end)
