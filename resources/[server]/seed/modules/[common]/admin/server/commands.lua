--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local ERR = m.ErrorCodes or {}

local function resolveTarget(value)
    return m.ResolveTarget(value)
end

local function requireAdmin(playerId)
    local admin = SEED.GetPlayer(playerId)

    if not admin then
        return nil
    end

    return admin
end

SEED.AddCommand('staff', function(playerId, _, player)
    if not player then
        return
    end

    m.SetStaffMode(player, not player:GetSession('staffMode'))
end, {
    help = 'Toggle staff mode',
}, {
    permission = 'access_admin_menu',
    noStaffMode = true,
})

SEED.AddCommand('vanish', function(playerId, _, player)
    if not player then
        return
    end

    local vanish = not player:GetSession('vanish')
    m.SetVanish(player, vanish)
    player:Notify(vanish and 'Vanish on' or 'Vanish off')
end, {
    help = 'Toggle vanish',
}, {
    permission = 'manage_players',
    noStaffMode = true,
})

SEED.AddCommand('kick', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])
    local reason = table.concat(args, ' ', 2)

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    if admin and target.source ~= playerId and target:GetAccount() and not m.OutranksAccount(admin, target:GetAccount()) then
        return reply(i18n('admin_err_target_higher_privilege'))
    end

    target:Kick(reason ~= '' and reason or 'Kicked')
    reply(i18n('admin_player_kicked'))
end, {
    help = 'Kick a player',
    params = {
        { name = 'id', help = 'Player id' },
        { name = 'reason', help = 'Reason', optional = true, spaced = true },
    },
}, {
    permission = 'manage_players',
})

SEED.AddCommand('ban', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])
    local hours = math.floor(tonumber(args[2]) or 0)
    local reason = table.concat(args, ' ', 3)

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    local account = target:GetAccount()

    if not account then
        return reply(i18n('admin_err_account_not_found'))
    end

    if admin and not m.OutranksAccount(admin, account) then
        return reply(i18n('admin_err_target_higher_privilege'))
    end

    m.CreateBanForAccount(account.id, hours, reason ~= '' and reason or 'No reason', admin and admin:GetName() or 'Console', target:GetIdentifier('license'), account.discordId)

    reply(i18n('admin_player_banned'))
end, {
    help = 'Ban a player',
    params = {
        { name = 'id', help = 'Player id' },
        { name = 'hours', help = '0 for permanent' },
        { name = 'reason', help = 'Reason', optional = true, spaced = true },
    },
}, {
    permission = 'manage_bans',
})

SEED.AddCommand('unban', function(playerId, args, admin, reply)
    local ban = m.FindBan(args[1])

    if not ban then
        return reply(i18n('admin_err_no_ban_found'))
    end

    ban.active = false
    ban.unbannedAt = os.time()
    ban.unbannedBy = admin and admin:GetName() or 'Console'

    DB.Set('admin_bans', ban.id, ban)
    reply(i18n('admin_player_unbanned'))
end, {
    help = 'Lift a ban',
    params = {
        { name = 'id', help = 'Ban id' },
    },
}, {
    permission = 'manage_bans',
})

SEED.AddCommand('warn', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])
    local definition = m.Warns[tonumber(args[2]) or 0]

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    if not definition then
        return reply(i18n('admin_err_invalid_param'))
    end

    local account = target:GetAccount()

    if not account then
        return reply(i18n('admin_err_account_not_found'))
    end

    if admin and not m.OutranksAccount(admin, account) then
        return reply(i18n('admin_err_target_higher_privilege'))
    end

    local note = table.concat(args, ' ', 3)
    local entry = m.IssueWarn(account.id, definition, note, admin and admin:GetName() or 'Console', false)

    if entry then
        m.AddAccountWarn(account.id, entry)
    end

    reply(i18n('admin_sanction_added'))
end, {
    help = 'Apply a sanction',
    params = {
        { name = 'id', help = 'Player id' },
        { name = 'sanction', help = 'Sanction id' },
        { name = 'note', help = 'Note', optional = true, spaced = true },
    },
}, {
    permission = 'manage_warns',
})

SEED.AddCommand('warns', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    local account = target:GetAccount()

    if account then
        m.ShowWarnUI(playerId, account.id, account.nickname or target:GetName())
    end
end, {
    help = 'Open the sanctions of a player',
    params = {
        { name = 'id', help = 'Player id' },
    },
}, {
    permission = 'manage_warns',
})

SEED.AddCommand('reportcount', function(playerId)
    m.SendReportCount(playerId)
end, {
    help = 'Reports taken by each staff member',
}, {
    permission = 'take_reports',
    noStaffMode = true,
})

SEED.AddCommand('tp', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])

    if not admin then
        return
    end

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    local ped = target:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return reply(i18n('admin_player_not_found'))
    end

    m.TeleportPlayer(admin, GetEntityCoords(ped), GetEntityHeading(ped))
end, {
    help = 'Teleport to a player',
    params = {
        { name = 'id', help = 'Player id' },
    },
}, {
    permission = 'teleport_players',
})

SEED.AddCommand('bring', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])

    if not admin then
        return
    end

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    if target.source ~= playerId and target:GetAccount() and not m.OutranksAccount(admin, target:GetAccount()) then
        return reply(i18n('admin_err_target_higher_privilege'))
    end

    m.TeleportPlayer(target, admin:GetCoords(), admin:GetHeading())
end, {
    help = 'Bring a player to you',
    params = {
        { name = 'id', help = 'Player id' },
    },
}, {
    permission = 'teleport_players',
})

SEED.AddCommand('freeze', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    if admin and target.source ~= playerId and target:GetAccount() and not m.OutranksAccount(admin, target:GetAccount()) then
        return reply(i18n('admin_err_target_higher_privilege'))
    end

    local frozen = not target:GetSession('frozen')
    target:SetSession('frozen', frozen)
    m:EmitClient('setPlayerFreezeState', target.source, frozen)

    reply(frozen and 'Frozen' or 'Unfrozen')
end, {
    help = 'Freeze or unfreeze a player',
    params = {
        { name = 'id', help = 'Player id' },
    },
}, {
    permission = 'manage_players',
})

SEED.AddCommand('heal', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    if m.HealTarget then
        m.HealTarget(target)
    else
        (Modules.Get('statuses-gta5') or m):EmitClient('healHealth', target.source, nil)
    end

    local character = target:GetCharacter()

    if character then
        SEED.SetStatus(target, 'hunger', 100)
        SEED.SetStatus(target, 'thirst', 100)
    end

    reply(i18n('admin_player_healed'))
end, {
    help = 'Heal a player',
    params = {
        { name = 'id', help = 'Player id' },
    },
}, {
    permission = 'heal',
})

SEED.AddCommand('revive', function(playerId, args, admin, reply)
    local target = resolveTarget(args[1])

    if not target then
        return reply(i18n('admin_player_not_found'))
    end

    if m.ReviveTarget then
        m.ReviveTarget(target)
    else
        local ped = target:GetPed()
        local jobsbuilder = Modules.Get('jobsbuilder') or m
        jobsbuilder:EmitClient('ambulance:revive', target.source, 2, ped and NetworkGetNetworkIdFromEntity(ped) or 0, nil)
    end

    reply(i18n('admin_player_revived'))
end, {
    help = 'Revive a player',
    params = {
        { name = 'id', help = 'Player id' },
    },
}, {
    permission = 'revive',
})

local function staffChat(playerId, _, player, reply)
    if not player then
        return
    end

    local message = type(_) == 'string' and _ or ''

    if message == '' then
        return reply('Usage: /s <message>')
    end

    message = message:sub(1, 512)

    for _, staff in pairs(SEED.GetPlayers()) do
        if m.IsStaff(staff) then
            m:EmitClient('chatMessageStaff', staff.source, player:GetName(), { 0, 150, 255 }, message)
        end
    end
end

SEED.AddCommand('s', staffChat, {
    help = 'Staff chat',
    rawArgs = true,
    params = {
        { name = 'message', help = 'Message', optional = true, spaced = true },
    },
}, {
    permission = 'access_admin_menu',
    noStaffMode = true,
})

SEED.AddCommand('staffchat', staffChat, {
    help = 'Staff chat',
    rawArgs = true,
    params = {
        { name = 'message', help = 'Message', optional = true, spaced = true },
    },
}, {
    permission = 'access_admin_menu',
    noStaffMode = true,
})
