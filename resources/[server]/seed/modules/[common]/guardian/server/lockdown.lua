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

function m.IsLockdown()
    local state = GlobalState.GuardianLockdown
    return type(state) == 'table' and state.enabled == true
end

function m.SetLockdown(enabled, reason, actor)
    enabled = enabled == true
    reason = tostring(reason or ''):sub(1, 200)

    if enabled then
        GlobalState.GuardianLockdown = {
            enabled = true,
            reason = reason,
            at = os.time(),
            by = actor and (actor:GetFullName() or actor:GetName()) or 'console',
        }
    else
        GlobalState.GuardianLockdown = nil
    end

    local logs = Modules.Get('logs')

    if logs and logs.Write then
        logs.Write('guardian.lockdown', '${actor} a ${state} le lockdown (${reason})', {
            actor = actor or 'console',
            state = enabled and 'activé' or 'désactivé',
            reason = reason,
        })
    end

    for _, player in pairs(SEED.GetPlayers()) do
        if player:HasPermission(SCFG.StaffPermission or 'guardian') then
            player:Notify(enabled and ('Guardian : lockdown activé (%s)'):format(reason) or 'Guardian : lockdown levé')
        end
    end

    SEED.Emit('guardian:lockdown', enabled, reason, actor)
    return true
end

SEED.AddCommand('guardianlockdown', function(playerId, args, player, reply)
    if not player or not player:HasPermission('guardian.lockdown') then
        return reply('Permissions insuffisantes.')
    end

    local enabled = args[1] ~= 'off'
    local reason = table.concat(args, ' ', 2)

    m.SetLockdown(enabled, reason, player)
    reply(enabled and 'Lockdown activé.' or 'Lockdown levé.')
end, {
    help = 'Active ou lève le lockdown guardian',
    params = {
        { name = 'on|off', optional = true },
        { name = 'raison', optional = true, spaced = true },
    },
}, {
    permission = 'guardian.lockdown',
    noStaffMode = true,
})
