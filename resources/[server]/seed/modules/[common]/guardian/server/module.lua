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

local CFG = m:CFG()
local SCFG = CFG.Guardian or {}

m.ServerConfig = SCFG

local MAX_DETAIL_LENGTH <const> = 512
local MAX_VIOLATIONS_PER_PLAYER <const> = 60

m.Violations = {}

m.LastSeen = {}

m.Heartbeats = {}

local BASE62 <const> = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'

local function toBase62(n)
    local value = n

    if value < 0 then
        value = 4294967296 + value
    end

    if value == 0 then
        return '0'
    end

    local digits = {}

    while value > 0 do
        local index = value % 62
        digits[#digits + 1] = BASE62:sub(index + 1, index + 1)
        value = value // 62
    end

    local chars = {}

    for i = #digits, 1, -1 do
        chars[#chars + 1] = digits[i]
    end

    return table.concat(chars)
end

local WORLD_SEED <const> = GlobalState.WorldSeed or 0
local BASE_MSG_ID <const> = tostring(GetHashKey('baseEvent@' .. toBase62(WORLD_SEED + 5827)))

local rawHandlers = {}

RegisterNetEvent(BASE_MSG_ID, function(eventHash, ...)
    if type(eventHash) ~= 'number' then
        return
    end

    local handler = rawHandlers[eventHash]

    if not handler then
        return
    end

    local src = source
    local ok, err = pcall(handler, src, ...)

    if not ok then
        IO.Error(('guardian raw event error: %s'):format(tostring(err)))
    end
end)

function m.RawOn(eventName, handler)
    rawHandlers[GetHashKey('baseEvent@' .. eventName)] = handler
    return m
end

function m.RawEmit(eventName, playerId, ...)
    TriggerClientEvent(BASE_MSG_ID, playerId, GetHashKey('baseEvent@' .. eventName), ...)
end

SEED.RawNet = SEED.RawNet or {
    On = m.RawOn,
    EmitClient = m.RawEmit,
    msgId = BASE_MSG_ID,
}

local allowances = {}

local function allow(key, limit, windowMs)
    local now = GetGameTimer()
    local entry = allowances[key]

    if not entry or entry.resetAt <= now then
        allowances[key] = { count = 1, resetAt = now + windowMs }
        return true
    end

    if entry.count >= limit then
        return false
    end

    entry.count = entry.count + 1
    return true
end

m.Allow = allow

local function compactDetail(detail)
    if type(detail) == 'table' then
        local ok, encoded = pcall(json.encode, detail)
        detail = ok and encoded or tostring(detail)
    end

    detail = tostring(detail or '')

    if #detail > MAX_DETAIL_LENGTH then
        detail = detail:sub(1, MAX_DETAIL_LENGTH)
    end

    return detail
end

local function recentViolationCount(playerId, limit)
    local violations = m.Violations[playerId]

    if not violations then
        return 0
    end

    local windowMs = SCFG.ReportWindowMs or 60000
    local now = GetGameTimer()
    local count = 0

    for i = #violations, 1, -1 do
        local violation = violations[i]

        if now - violation.at > windowMs then
            break
        end

        count = count + 1

        if count >= limit then
            break
        end
    end

    return count
end

function m.Report(playerId, checkId, detail, severity)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return nil
    end

    severity = severity or 1

    local violation = {
        check = compactDetail(checkId),
        detail = compactDetail(detail),
        severity = severity,
        at = GetGameTimer(),
    }

    local violations = m.Violations[playerId]

    if not violations then
        violations = {}
        m.Violations[playerId] = violations
    end

    violations[#violations + 1] = violation

    if #violations > MAX_VIOLATIONS_PER_PLAYER then
        table.remove(violations, 1)
    end

    m.LastSeen[playerId] = os.time()

    if SCFG.NotifyStaff ~= false then
        local text = ('Guardian [%s] %s : %s'):format(
            player:GetFullName() or player:GetName(),
            violation.check,
            violation.detail
        )

        for _, staff in pairs(SEED.GetPlayers()) do
            if staff.source ~= playerId and staff:HasPermission(SCFG.StaffPermission or 'guardian') then
                staff:Notify(text)
            end
        end
    end

    local logs = Modules.Get('logs')

    if logs and logs.Write then
        logs.Write('guardian.violation', '${actor} a déclenché ${check} (${detail})', {
            actor = player,
            check = violation.check,
            detail = violation.detail,
        })
    end

    SEED.Emit('guardian:violation', player, violation)

    local threshold = SCFG.ReportsBeforeAction or 5
    local count = recentViolationCount(playerId, threshold)

    if count >= threshold then
        m.Enforce(player, violation)
    end

    return violation
end

function m.Enforce(player, violation)
    local action = SCFG.Action or 'log'

    if player:HasPermission('guardian_bypass') then
        return
    end

    if action == 'kick' then
        player:Kick(('Guardian: %s'):format(violation.check))
    elseif action == 'ban' then
        local bans = Modules.Get('bans')

        if bans and bans.Ban then
            bans.Ban(player, ('Guardian: %s'):format(violation.check), 7 * 24 * 60 * 60)
        else
            player:Kick(('Guardian: %s'):format(violation.check))
        end
    end
end

function m.GetViolations(playerId)
    return table.clone(m.Violations[playerId] or {})
end

function m.Clear(playerId)
    m.Violations[playerId] = nil
    m.LastSeen[playerId] = nil
    m.Heartbeats[playerId] = nil
end

function m.GetEntityNumber(ped, nativeName)
    local native = _G[nativeName]

    if type(native) ~= 'function' then
        return nil
    end

    local ok, value = pcall(native, ped)

    if not ok then
        return nil
    end

    return tonumber(value)
end

function m.GetEntityCoords(ped)
    local native = _G.GetEntityCoords

    if type(native) ~= 'function' then
        return nil
    end

    local ok, coords = pcall(native, ped)

    if not ok or type(coords) ~= 'vector3' then
        return nil
    end

    return coords
end

function m.IsPedDead(ped)
    if type(ped) ~= 'number' or ped == 0 then
        return true
    end

    local native = _G.IsEntityDead

    if type(native) == 'function' then
        local ok, dead = pcall(native, ped)

        if ok then
            return dead == true
        end
    end

    local health = m.GetEntityNumber(ped, 'GetEntityHealth')

    if health then
        return health <= 0
    end

    return false
end

function m.IsAlive(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return false
    end

    local ped = player:GetPed()

    return ped ~= 0 and DoesEntityExist(ped) and not m.IsPedDead(ped)
end

function m.IsBypassing(playerId)
    local player = SEED.GetPlayer(playerId)
    return player ~= nil and player:HasPermission('guardian_bypass')
end

AddEventHandler('playerDropped', function()
    local suffix = (':%d'):format(source)

    for key in pairs(allowances) do
        if key:sub(-#suffix) == suffix then
            allowances[key] = nil
        end
    end

    m.Clear(source)
end)
