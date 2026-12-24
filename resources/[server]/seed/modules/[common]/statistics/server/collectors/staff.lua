--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('statistics')

if not m then
    return
end

function m.RecordStaffAction(actor, target, action, meta)
    local actorPlayer = type(actor) == 'table' and actor or nil

    local data = {
        characterId = target and target:GetCharacterId() or nil,
        accountId = target and target:GetAccountId() or actorPlayer and actorPlayer:GetAccountId() or nil,
        source = 'staff:' .. action,
        domain = 'staff',
        amount = meta and tonumber(meta.amount) or nil,
        meta = {
            action = action,
            actorId = actorPlayer and actorPlayer:GetCharacterId() or nil,
            actorName = actorPlayer and (actorPlayer:GetFullName() or actorPlayer:GetName()) or tostring(actor),
            targetId = target and target:GetCharacterId() or nil,
            targetName = target and (target:GetFullName() or target:GetName()) or nil,
            detail = meta,
        },
    }

    return m.RecordRaw(m.EventKind.ACTION, data.source, data)
end

SEED.On('admin:currencyChanged', function(actor, target, currency, amount)
    m.RecordStaffAction(actor, target, 'currencyChanged', {
        currency = currency,
        amount = amount,
    })
end)

SEED.On('admin:kicked', function(actor, target, reason)
    m.RecordStaffAction(actor, target, 'kicked', { reason = reason })
end)

SEED.On('admin:banned', function(ban)
    if type(ban) == 'table' then
        m.RecordStaffAction(ban.admin or 'console', nil, 'banned', {
            targetName = ban.name or ban.identifier,
            reason = ban.reason,
            duration = ban.duration,
        })
    end
end)

SEED.On('admin:staffModeChanged', function(player, state)
    m.RecordStaffAction(player, player, state and 'staffModeOn' or 'staffModeOff')
end)

SEED.On('admin:skinSaved', function(player, skin)
    m.RecordStaffAction(player, player, 'skinSaved')
end)

SEED.On('guardian:violation', function(player, violation)
    if not player or not violation then
        return
    end

    m.RecordRaw(m.EventKind.ACTION, 'staff:guardianViolation', {
        characterId = player:GetCharacterId(),
        accountId = player:GetAccountId(),
        domain = 'staff',
        meta = {
            check = violation.check,
            severity = violation.severity,
            detail = violation.detail,
        },
    })
end)
