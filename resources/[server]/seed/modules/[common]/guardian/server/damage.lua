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

local MAX_DAMAGE <const> = 500

m.DamageLog = {}

local function pushDamage(playerId, entry)
    local log = m.DamageLog[playerId]

    if not log then
        log = {}
        m.DamageLog[playerId] = log
    end

    log[#log + 1] = entry

    if #log > 20 then
        table.remove(log, 1)
    end
end

function m.ReportDamage(victimId, attackerId, weapon, amount)
    victimId = tonumber(victimId)
    amount = tonumber(amount)

    if type(weapon) ~= 'number' and type(weapon) ~= 'string' then
        weapon = 0
    end

    if not victimId or not amount or amount ~= amount or amount <= 0 then
        return false
    end

    if amount > MAX_DAMAGE then
        m.Report(victimId, 'damage.excessive', ('%.1f damage from weapon %s'):format(amount, tostring(weapon)), 2)
        amount = MAX_DAMAGE
    end

    local weaponHash = weapon

    if type(weapon) == 'string' then
        weaponHash = GetHashKey(weapon)
    end

    if weaponHash == 0 then
        m.Report(victimId, 'damage.invalidWeapon', tostring(weapon), 1)
    end

    pushDamage(victimId, {
        victimId = victimId,
        attackerId = tonumber(attackerId),
        weapon = weaponHash or 0,
        amount = amount,
        at = GetGameTimer(),
    })

    SEED.Emit('guardian:damage', victimId, attackerId, weaponHash, amount)
    return true
end

function m.GetLastDamage(playerId, withinMs)
    local log = m.DamageLog[playerId]

    if not log or #log == 0 then
        return nil
    end

    local last = log[#log]
    local age = GetGameTimer() - last.at

    if withinMs and age > withinMs then
        return nil
    end

    return last
end

function m.GetDamageCause(weaponHash)
    if not weaponHash or weaponHash == 0 then
        return 'inconnu'
    end

    local ok, cause = pcall(m.TranslateDeathCause, weaponHash)
    return ok and cause or ('0x%x'):format(weaponHash)
end

m:OnNet('damage', function(playerId, victimId, weapon, amount)
    if tonumber(victimId) ~= playerId then
        return
    end

    if not m.Allow(('damage:%d'):format(playerId), 10, 60000) then
        return
    end

    m.ReportDamage(victimId, nil, weapon, amount)
end)

AddEventHandler('playerDropped', function()
    m.DamageLog[source] = nil
end)
