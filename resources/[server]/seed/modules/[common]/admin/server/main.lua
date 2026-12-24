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

local CFG = m:CFG()

local ERR <const> = {
    GENERIC = 0x1,
    INVALID_PARAM = 0x2,
    MISSING_PARAMS = 0x3,
    COOLDOWN_SAVE = 0x4,
    COOLDOWN_EDIT = 0x5,
    SHOP_VEHICLE_DELETE = 0x6,
    VEHICLE_NOT_SPAWNED = 0x7,
    NOT_IN_PROPERTY = 0x8,
    NO_PERMISSION = 0x9,
    NOT_ENOUGH_FUNDS = 0xA,
    NO_BAN_FOUND = 0xB,
    TARGET_HIGHER_PRIVILEGE = 0xC,
    ROLE_ALREADY_OWNED = 0xD,
    ROLE_NOT_OWNED = 0xE,
    ROLE_HIGHER_PRIVILEGE = 0xF,
    PERMISSION_NOT_OWNED = 0x10,
    ROLE_POSITION_TOO_HIGH = 0x11,
    ROLE_NOT_FOUND = 0x12,
    ACCOUNT_NOT_FOUND = 0x13,
    NOT_IN_VEHICLE = 0x14,
}

m.Errors = m.Errors or {
    [ERR.GENERIC] = i18n('generic_error'),
    [ERR.INVALID_PARAM] = i18n('admin_err_invalid_param'),
    [ERR.MISSING_PARAMS] = i18n('admin_err_missing_params'),
    [ERR.NO_PERMISSION] = i18n('admin_err_no_permission'),
    [ERR.TARGET_HIGHER_PRIVILEGE] = i18n('admin_err_target_higher_privilege'),
    [ERR.NO_BAN_FOUND] = i18n('admin_err_no_ban_found'),
}

m.ErrorCodes = ERR

local REPORTS_COLLECTION <const> = 'admin_reports'
local BANS_COLLECTION <const> = 'admin_bans'
local WIPE_COLLECTION <const> = 'admin_wipe_items'

m.PermissionCatalog = {
    { id = 'access_admin_menu', name = 'Access to the admin menu' },
    { id = 'access_players_list', name = 'Access to the players list' },
    { id = 'access_server_management_menu', name = 'Access to server management' },
    { id = 'access_societies_list', name = 'Access to the societies list' },
    { id = 'bypass_staff_mode', name = 'Bypass staff mode' },
    { id = 'change_appearance', name = 'Change appearance' },
    { id = 'consult_characters_vehicles', name = 'Consult characters and vehicles' },
    { id = 'delete_characters_vehicles', name = 'Delete characters and vehicles' },
    { id = 'delete_particles_presets', name = 'Delete particle presets' },
    { id = 'explode_vehicle', name = 'Explode a vehicle' },
    { id = 'give_vehicle', name = 'Give a vehicle' },
    { id = 'heal', name = 'Heal a player' },
    { id = 'hide_staff_hud', name = 'Hide the staff HUD' },
    { id = 'invincibility', name = 'Invincibility' },
    { id = 'invisibility', name = 'Invisibility' },
    { id = 'manage_bans', name = 'Manage bans' },
    { id = 'manage_characters_vehicles', name = 'Manage characters and vehicles' },
    { id = 'manage_crews', name = 'Manage crews' },
    { id = 'manage_jobs', name = 'Manage jobs' },
    { id = 'manage_particles_presets', name = 'Manage particle presets' },
    { id = 'manage_players', name = 'Manage players' },
    { id = 'manage_players_cooldowns', name = 'Manage player cooldowns' },
    { id = 'manage_players_ranks', name = 'Manage player ranks' },
    { id = 'manage_players_societies', name = 'Manage player societies' },
    { id = 'manage_roles', name = 'Manage roles' },
    { id = 'manage_stop_perm', name = 'Manage stop-perm zones' },
    { id = 'manage_warns', name = 'Manage sanctions' },
    { id = 'manage_world_editor', name = 'Manage the world editor' },
    { id = 'play_video', name = 'Play media' },
    { id = 'rename_characters', name = 'Rename characters' },
    { id = 'repair_vehicle', name = 'Repair a vehicle' },
    { id = 'revive', name = 'Revive a player' },
    { id = 'see_character_ids', name = 'See character ids' },
    { id = 'see_online_staffs', name = 'See online staff' },
    { id = 'see_players_blips', name = 'See player blips' },
    { id = 'see_vanish_players', name = 'See vanished players' },
    { id = 'spawn_entities', name = 'Spawn entities' },
    { id = 'take_player_screenshot', name = 'Take player screenshots' },
    { id = 'take_reports', name = 'Take reports' },
    { id = 'teleport_players', name = 'Teleport players' },
    { id = 'view_player_replays', name = 'View player replays' },
    { id = 'wipe_items', name = 'Wipe items' },
}

local permissionById = {}

for i = 1, #m.PermissionCatalog do
    permissionById[m.PermissionCatalog[i].id] = true
end

m.PermissionIds = permissionById

function m.IsKnownPermission(permissionId)
    return permissionById[permissionId] == true or permissionId == '*'
end

function m.SanitizePermissions(permissions)
    local sanitized = {}

    if type(permissions) ~= 'table' then
        return sanitized
    end

    for i = 1, #permissions do
        local permissionId = permissions[i]

        if type(permissionId) == 'string' and m.IsKnownPermission(permissionId) then
            sanitized[#sanitized + 1] = permissionId
        end
    end

    return sanitized
end

function m.ResolveTarget(target)
    if target == nil then
        return nil
    end

    local asNumber = tonumber(target)

    if asNumber then
        local player = SEED.GetPlayer(math.tointeger(asNumber))

        if player then
            return player, player:GetCharacter(), player:GetAccount()
        end
    end

    if type(target) == 'string' then
        local player = SEED.GetPlayerByCharacterId(target)

        if player then
            return player, player:GetCharacter(), player:GetAccount()
        end

        player = SEED.GetPlayerByAccountId(target)

        if player then
            return player, player:GetCharacter(), player:GetAccount()
        end

        local character = SEED.GetCharacter(target)

        if character then
            local online = SEED.GetPlayerByCharacterId(target)
            return online, character, SEED.GetAccount(character.accountId)
        end

        local account = SEED.GetAccount(target)

        if account then
            return SEED.GetPlayerByAccountId(target), nil, account
        end
    end

    return nil
end

function m.GetHighestRolePosition(player)
    local highest = -1

    local roles = player:GetRoles()
    for i = 1, #(roles or {}) do
        local role = roles[i]
        local position = role.position

        if not position and role.id then
            local definition = m.GetRole(role.id)
            position = definition and definition.position
        end

        if position and position > highest then
            highest = position
        end
    end

    return highest
end

function m.HasPermission(caller, permission)
    if not caller then
        return false
    end

    if caller:IsOwner() then
        return true
    end

    if permission ~= 'manage_stop_perm' and permission ~= 'access_admin_menu' and m.IsInStopPermZone and m.IsInStopPermZone(caller) then
        caller:Notify(i18n('admin_stop_perm_zone_active'))
        return false
    end

    return caller:HasPermission(permission)
end

function m.RequirePermission(playerId, permission)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, permission) then
        if caller then
            caller:Notify(i18n('admin_err_no_permission'))
        end

        return nil
    end

    return caller
end

function m.OutranksAccount(caller, targetAccount)
    if not caller or not targetAccount then
        return false
    end

    if caller:IsOwner() then
        return targetAccount.isOwner ~= true
    end

    if targetAccount.isOwner == true then
        return false
    end

    local targetPosition = -1

    for i = 1, #(targetAccount.roles or {}) do
        local entry = targetAccount.roles[i]
        local role = m.GetRole(entry.id or entry)
        local position = entry.position or (role and role.position) or -1

        if position > targetPosition then
            targetPosition = position
        end
    end

    return m.GetHighestRolePosition(caller) > targetPosition
end

function m.IsStaff(player)
    if not player then
        return false
    end

    return player:IsOwner() or player:HasPermission('access_admin_menu')
end

function m.CountStaff()
    local online, inService = 0, 0

    for _, player in pairs(SEED.GetPlayers()) do
        if m.IsStaff(player) then
            online = online + 1

            if player:GetSession('staffMode') then
                inService = inService + 1
            end
        end
    end

    return online, inService
end

function m.SerializeReport(report)
    return {
        id = report.id,
        playerName = report.playerName,
        message = report.message,
        createdAt = report.createdAt,
        priority = report.priority or m.DefaultReportPriority or 1000,
        reported = report.reported,
    }
end

function m.GetPendingReports()
    local reports = {}

    for _, report in pairs(DB.All(REPORTS_COLLECTION)) do
        if report.status == 'pending' then
            reports[#reports + 1] = m.SerializeReport(report)
        end
    end

    table.sort(reports, function(a, b)
        if a.priority == b.priority then
            return a.createdAt < b.createdAt
        end

        return a.priority < b.priority
    end)

    return reports
end

function m.SendStaffData(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.IsStaff(player) then
        return
    end

    local onlineStaffs, staffsInService = m.CountStaff()

    m:EmitClient('sendStaffsData', playerId, {
        reportsList = m.GetPendingReports(),
        onlineStaffs = onlineStaffs,
        staffsInService = staffsInService,
    })
end

function m.BroadcastStaffData()
    for _, player in pairs(SEED.GetPlayers()) do
        if m.IsStaff(player) then
            m.SendStaffData(player.source)
        end
    end
end

function m.BroadcastNewReport(report)
    local serialized = m.SerializeReport(report)

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'take_reports') then
            m:EmitClient('cacheReport', player.source, serialized)
        end
    end
end

function m.BroadcastRemovedReport(reportId, code, staffName)
    for _, player in pairs(SEED.GetPlayers()) do
        if m.IsStaff(player) then
            m:EmitClient('uncacheReport', player.source, reportId, code, staffName)
        end
    end
end

function m.SetStaffMode(player, state)
    state = state == true

    player:SetSession('staffMode', state)
    player:SetSession('duty', state)

    local source = player.source
    SeedPlayerState(source, {
        staff = state or nil,
        duty = state or nil,
    })

    m:EmitClient('setStaffMode', source, state)

    if not state then
        if player:GetSession('vanish') then
            m.SetVanish(player, false)
        end

        if player:GetSession('spectating') then
            m:EmitClient('stopSpectate', source)
            player:ClearSession('spectating')
        end
    end

    m.SendStaffData(source)
    m.BroadcastStaffData()

    SEED.Emit('admin:staffModeChanged', player, state)
end

function m.SetVanish(player, state)
    state = state == true
    player:SetSession('vanish', state)

    SeedPlayerState(player.source, { vanish = state or nil })

    local ped = player:GetPed()

    if ped and ped ~= 0 and DoesEntityExist(ped) then
        if SetEntityVisible then
            SetEntityVisible(ped, not state, false)
        end

        if SetEntityCollision then
            SetEntityCollision(ped, not state, false)
        end
    end

    if state then
        player:SetSession('staffMode', true)
    end

    m:EmitClient('vanishToggle', player.source, state)

    for _, other in pairs(SEED.GetPlayers()) do
        if other.source ~= player.source and m.HasPermission(other, 'see_vanish_players') then
            m:EmitClient('idTags:update', other.source, player.source, (not state) and m.GetPackedIdTag(player) or nil)
        end
    end
end

function m.GetPackedIdTag(player)
    local character = player:GetCharacter()

    if not character then
        return nil
    end

    local job = nil
    local societies = character.societies or {}

    if #societies > 0 and societies[1].type == 'police' then
        job = 'police'
    elseif #societies > 0 and societies[1].type == 'ambulance' then
        job = 'ems'
    elseif #societies > 0 and societies[1].type == 'government' then
        job = 'government'
    end

    local principal = player:IsStaff() and '1' or '0'
    local crewTag = (player:GetAccount() and player:GetAccount().nickname) or ''

    return ('%s|%s|%s'):format(principal, job or '', crewTag)
end

local blipThreads = {}

function m.SetPlayersBlips(player, enabled)
    player:SetSession('playersBlips', enabled == true)

    if not enabled then
        blipThreads[player.source] = nil
        player:ClearSession('playersBlips')
        player:ClearSession('playersBlipsInit')
        return
    end

    if blipThreads[player.source] then
        return
    end

    blipThreads[player.source] = true

    CreateThread(function()
        local known = {}

        while blipThreads[player.source] and SEED.GetPlayer(player.source) do
            local deltaIds, deltaCoords = {}, {}

            for _, other in pairs(SEED.GetPlayers()) do
                if other.source ~= player.source and other:GetCharacter() then
                    if not other:GetSession('vanish') or m.HasPermission(player, 'see_vanish_players') then
                        local coords = other:GetCoords()
                        deltaIds[#deltaIds + 1] = other.source
                        deltaCoords[#deltaCoords + 1] = { x = coords.x, y = coords.y, z = coords.z }
                        known[other.source] = true
                    end
                end
            end

            if next(known) and not player:GetSession('playersBlipsInit') then
                player:SetSession('playersBlipsInit', true)
                m:EmitClient('playersBlips:init', player.source, knownCoords(known))
            elseif next(known) then
                m:EmitClient('playersBlips:update', player.source, deltaIds, deltaCoords)
            end

            table.wipe(known)
            Wait(5000)
        end

        blipThreads[player.source] = nil
    end)
end

function knownCoords(ids)
    local coords = {}

    for serverId in pairs(ids) do
        local target = SEED.GetPlayer(serverId)

        if target then
            local position = target:GetCoords()
            coords[serverId] = { x = position.x, y = position.y, z = position.z }
        end
    end

    return coords
end

function m.SendIdTagsSnapshot(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.HasPermission(player, 'access_players_list') then
        return
    end

    local tags = {}

    for _, other in pairs(SEED.GetPlayers()) do
        if other:GetCharacter() and (not other:GetSession('vanish') or m.HasPermission(player, 'see_vanish_players')) then
            tags[other.source] = m.GetPackedIdTag(other)
        end
    end

    m:EmitClient('idTags:snapshot', playerId, tags)
end

function m.TeleportPlayer(target, coords, heading)
    m:EmitClient('warpIntoVehicle', target.source, vector3(coords.x, coords.y, coords.z), 0, -1, heading or target:GetHeading())
end

function m.BringPlayer(admin, target)
    local adminCoords = admin:GetCoords()
    local adminHeading = admin:GetHeading()

    m.TeleportPlayer(target, adminCoords, adminHeading)
    return true
end

function m.CreateBanForAccount(accountId, durationHours, reason, author, license, discordId)
    local now = os.time()
    local duration = tonumber(durationHours) or 0

    if duration ~= duration or duration < 0 or duration > 876000 then
        duration = 0
    end

    duration = math.floor(duration)

    local ban = {
        id = DB.GenerateId(),
        accountId = accountId,
        license = license,
        discordId = discordId,
        duration = duration * 3600,
        reason = reason or 'No reason',
        author = author or 'Console',
        bannedAt = now,
        expirationAt = duration == 0 and 0 or (now + duration * 3600),
        active = true,
    }

    DB.Set(BANS_COLLECTION, ban.id, ban)

    local online = accountId and SEED.GetPlayerByAccountId(accountId)

    if online then
        online:Kick(i18n('admin_ban_message', ban.reason))
    end

    SEED.Emit('admin:banned', ban)
    return ban
end

function m.GetBan(banId)
    return DB.Get(BANS_COLLECTION, banId)
end

function m.FindBan(search)
    search = tostring(search or '')

    local ban = DB.Get(BANS_COLLECTION, search)
    if ban then
        return ban
    end

    for _, candidate in pairs(DB.All(BANS_COLLECTION)) do
        if candidate.active ~= false and (candidate.accountId == search or candidate.discordId == search or tostring(candidate.id) == search) then
            return candidate
        end
    end

    return nil
end

function m.SerializeBan(ban)
    local duration = ban.duration or 0
    local timeLeft = ban.expirationAt and ban.expirationAt > 0 and math.max(0, ban.expirationAt - os.time()) or 0

    return {
        id = ban.id,
        accountId = ban.accountId or '',
        discordId = ban.discordId,
        duration = duration,
        timeLeft = timeLeft,
        bannedAt = os.date('%Y-%m-%d %H:%M:%S', ban.bannedAt or os.time()),
        expirationAt = ban.expirationAt and ban.expirationAt > 0 and os.date('%Y-%m-%d %H:%M:%S', ban.expirationAt) or i18n('admin_lifetime'),
        reason = ban.reason or '',
        authorUsername = ban.author or 'Console',
        timeAt = ban.bannedAt or os.time(),
    }
end

function m.IssueWarn(accountId, warnDefinition, note, author, noSanction)
    local account = SEED.GetAccount(accountId)

    if not account then
        return nil
    end

    local now = os.time()
    local entry = {
        id = DB.GenerateId(),
        accountId = accountId,
        warnId = warnDefinition.id,
        label = warnDefinition.label,
        note = note,
        author = author,
        createdAt = now,
        expiresAt = now + (warnDefinition.expirationTime or 0) * 3600,
        stages = warnDefinition.stages or {},
    }

    DB.Set('admin_account_warns', entry.id, entry)

    if not noSanction then
        m.ApplyWarnStages(account, entry)
    end

    return entry
end

function m.ApplyWarnStages(account, entry)
    local stages = entry.stages or {}

    if #stages == 0 then
        return
    end

    local issued = DB.Find('admin_account_warns', { accountId = account.id })
    local previousCount = 0

    for _, warn in pairs(issued) do
        if warn.id ~= entry.id and warn.warnId == entry.warnId then
            previousCount = previousCount + 1
        end
    end

    local stage = stages[math.min(previousCount, #stages)]

    if not stage then
        return
    end

    local online = account.id and SEED.GetPlayerByAccountId(account.id)

    if stage.type == 'kick' then
        if online then
            online:Kick(i18n('admin_warn_kick', entry.label))
        end
    elseif stage.type == 'ban' then
        m.CreateBanForAccount(account.id, stage.duration or 24, i18n('admin_warn_ban', entry.label), 'Sanction system', nil, account.discordId)
    elseif stage.type == 'alert' then
        if online then
            m:EmitClient('showPopupWarning', online.source, i18n('admin_warn_alert', entry.label), entry.note or '')
        end
    end
end

function SeedPlayerState(playerId, values)
    if not SEED.GetPlayer(playerId) then
        return
    end

    local ok, bag = pcall(function()
        return Player(playerId).state
    end)

    if not ok or type(bag) ~= 'table' then
        return
    end

    for key, value in pairs(values) do
        bag[key] = value
    end
end

function m.ResolveAction(playerId, targetId, permission)
    local admin = SEED.GetPlayer(playerId)

    if not admin then
        return nil, nil
    end

    if permission and not m.HasPermission(admin, permission) then
        admin:Notify(i18n('admin_err_no_permission'))
        return nil, nil
    end

    local target = m.ResolveTarget(targetId)

    if not target then
        admin:Notify(i18n('admin_player_not_found'))
        return nil, nil
    end

    local targetAccount = target:GetAccount()

    if target.source ~= playerId and targetAccount and not m.OutranksAccount(admin, targetAccount) then
        admin:Notify(i18n('admin_err_target_higher_privilege'))
        return nil, nil
    end

    return admin, target
end

m:OnNet('kickPlayer', function(playerId, targetId, reason)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_players')

    if not target then
        return
    end

    reason = type(reason) == 'string' and reason:sub(1, 80) or 'Kicked'

    target:Kick(reason)
    SEED.Emit('admin:kicked', admin, target, reason)
end)

m:OnNet('banPlayer', function(playerId, targetId, hours, reason)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_bans')

    if not target then
        return
    end

    local account = target:GetAccount()

    if not account then
        admin:Notify(i18n('admin_err_account_not_found'))
        return
    end

    if not m.OutranksAccount(admin, account) then
        admin:Notify(i18n('admin_err_target_higher_privilege'))
        return
    end

    reason = type(reason) == 'string' and reason:sub(1, 160) or 'No reason'

    m.CreateBanForAccount(account.id, tonumber(hours) or 0, reason, admin:GetName(), target:GetIdentifier('license'), account.discordId)
end)

m:OnNetCb('banAccount', function(playerId, reply, targetId, hours, reason)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_bans')

    if not target then
        return reply(nil)
    end

    local account = target:GetAccount()

    if not account then
        admin:Notify(i18n('admin_err_account_not_found'))
        return reply(nil)
    end

    local ban = m.CreateBanForAccount(account.id, tonumber(hours) or 0, type(reason) == 'string' and reason:sub(1, 160) or 'No reason', admin:GetName(), target:GetIdentifier('license'), account.discordId)

    reply(ban and ban.id or nil)
end)

m:OnNet('spectatePlayer', function(playerId, targetId)
    local admin = SEED.GetPlayer(playerId)

    if not admin then
        return
    end

    if not m.HasPermission(admin, 'manage_players') then
        return m:EmitClient('spectatePlayerError', playerId, 0x5)
    end

    local target = m.ResolveTarget(targetId)

    if not target then
        return m:EmitClient('spectatePlayerError', playerId, 0x1)
    end

    if target.source == playerId then
        return m:EmitClient('spectatePlayerError', playerId, 0x2)
    end

    if admin:GetSession('spectating') then
        return m:EmitClient('spectatePlayerError', playerId, 0x3)
    end

    admin:SetSession('spectating', target.source)
    m:EmitClient('spectatePlayer', playerId, target.source)
end)

m:OnNet('stopSpectate', function(playerId)
    local admin = SEED.GetPlayer(playerId)

    if not admin then
        return
    end

    admin:ClearSession('spectating')
    m:EmitClient('stopSpectate', playerId)
end)

m:OnNetCb('requestSpectatePlayerCoords', function(playerId, reply, targetId)
    local admin = SEED.GetPlayer(playerId)
    local target = m.ResolveTarget(targetId)

    if not admin or not m.HasPermission(admin, 'manage_players') then
        return reply(0x5)
    end

    if not target then
        return reply(0x1)
    end

    local ped = target:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return reply(0x1)
    end

    reply(nil, GetEntityCoords(ped))
end)

m:OnNetCb('tpToPlayer', function(playerId, reply, targetId)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'teleport_players') then
        return reply(ERR.NO_PERMISSION)
    end

    local target = m.ResolveTarget(targetId)

    if not target then
        return reply(ERR.INVALID_PARAM)
    end

    local ped = target:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return reply(ERR.INVALID_PARAM)
    end

    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    m.TeleportPlayer(admin, coords, heading)

    reply(nil, {
        fromPlayerInAProperty = false,
        targetPlayerPropertyData = nil,
        permissionInTargetProperty = false,
        coords = coords,
        heading = heading,
    })
end)

m:OnNetCb('adminLeaveProperty', function(playerId, reply)
    reply(nil, nil)
end)

m:OnNet('bringPlayer', function(playerId, targetId)
    local admin, target = m.ResolveAction(playerId, targetId, 'teleport_players')

    if target then
        m.TeleportPlayer(target, admin:GetCoords(), admin:GetHeading())
    end
end)

m:OnNet('bringPlayerCoords', function(playerId, targetId, locationIndex)
    local admin, target = m.ResolveAction(playerId, targetId, 'teleport_players')

    if not target then
        return
    end

    local location = CFG.TeleportLocations and CFG.TeleportLocations[tonumber(locationIndex) or 0]

    if not location then
        return
    end

    m.TeleportPlayer(target, location.coords)
end)

m:OnNet('returnPlayer', function(playerId, targetId)
    local admin, target = m.ResolveAction(playerId, targetId, 'teleport_players')

    if not target then
        return
    end

    local character = target:GetCharacter()

    if not character or not character.lastPosition then
        return
    end

    local coords = character.lastPosition
    m.TeleportPlayer(target, vector3(coords.x, coords.y, coords.z), character.lastHeading or 0.0)
end)

function m.HealTarget(target)
    local statuses = Modules.Get('statuses-gta5')

    if statuses and statuses.EmitClient then
        statuses:EmitClient('healHealth', target.source, nil)
    else
        IO.Warn('[admin] statuses-gta5 module missing, heal sent on the admin module')
        m:EmitClient('healHealth', target.source, nil)
    end
end

m:OnNet('healPlayer', function(playerId, targetId)
    local admin, target = m.ResolveAction(playerId, targetId, 'heal')

    if not target then
        return
    end

    m.HealTarget(target)

    if target:GetCharacter() then
        SEED.SetStatus(target, 'hunger', 100)
        SEED.SetStatus(target, 'thirst', 100)
    end

    admin:Notify(i18n('admin_player_healed'))
end)

local REVIVE_SOURCE_STAFF <const> = 2

function m.ReviveTarget(target)
    local ped = target:GetPed()
    local netId = ped and ped ~= 0 and NetworkGetNetworkIdFromEntity(ped) or 0
    local jobsbuilder = Modules.Get('jobsbuilder')

    if jobsbuilder and jobsbuilder.EmitClient then
        jobsbuilder:EmitClient('ambulance:revive', target.source, REVIVE_SOURCE_STAFF, netId, nil)
    else
        IO.Warn('[admin] jobsbuilder module missing, revive sent on the admin module')
        m:EmitClient('ambulance:revive', target.source, REVIVE_SOURCE_STAFF, netId, nil)
    end
end

m:OnNet('revivePlayer', function(playerId, targetId)
    local admin, target = m.ResolveAction(playerId, targetId, 'revive')

    if not target then
        return
    end

    m.ReviveTarget(target)

    admin:Notify(i18n('admin_player_revived'))
end)

m:OnNet('freezePlayer', function(playerId, targetId)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_players')

    if not target then
        return
    end

    local frozen = not target:GetSession('frozen')
    target:SetSession('frozen', frozen)
    m:EmitClient('setPlayerFreezeState', target.source, frozen)
end)

m:OnNet('sendMessageToPlayer', function(playerId, targetId, message)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_players')

    if not target or type(message) ~= 'string' then
        return
    end

    message = message:sub(1, 200)

    target:Notify(i18n('admin_message_from_staff', admin:GetName(), message))
    m:EmitClient('sendStaffMessage', target.source, message, admin.source)
    SEED.Emit('admin:messageSent', admin, target, message)
end)

m:OnNet('sendWarningToPlayer', function(playerId, targetId, message)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_players')

    if not target or type(message) ~= 'string' then
        return
    end

    m:EmitClient('showPopupWarning', target.source, message:sub(1, 300), i18n('warning'))
end)

m:OnNet('replyToStaff', function(playerId, staffId, message)
    local player = SEED.GetPlayer(playerId)
    local staff = SEED.GetPlayer(tonumber(staffId) or -1)

    if not player or not staff or not m.IsStaff(staff) or type(message) ~= 'string' then
        return
    end

    m:EmitClient('staffReply', staff.source, player.source, player:GetName(), message:sub(1, 200))
end)

m:OnNet('sendStaffMessage', function(playerId, message)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.IsStaff(player) or type(message) ~= 'string' then
        return
    end

    message = message:sub(1, CFG.StaffMessageMaxLength or 512)

    for _, staff in pairs(SEED.GetPlayers()) do
        if m.IsStaff(staff) then
            m:EmitClient('chatMessageStaff', staff.source, player:GetName(), { 255, 255, 255 }, message)
        end
    end
end)

m:OnNet('openWarnMenu', function(playerId, targetId)
    local admin, target = m.ResolveAction(playerId, targetId, 'manage_warns')

    if not target then
        return
    end

    local account = target:GetAccount()

    if account then
        m:EmitClient('showWarnUI', playerId, account.id, account.nickname or target:GetName(), m.GetAccountWarnList(account.id))
    end
end)

m:OnNet('openSurgeon', function(playerId, targetId)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'change_appearance') then
        return
    end

    local target = targetId and SEED.GetPlayer(tonumber(targetId) or 0) or admin

    local targetSource = target and target.source or playerId
    local surgeon = Modules.Get('surgeon-gta5')

    if surgeon and surgeon.GrantFreeSurgery then
        surgeon.GrantFreeSurgery(targetSource)
    end

    m:EmitClient('openSurgeonToPlayer', targetSource)
end)

m:OnNet('takeScreenshot', function(playerId)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'take_player_screenshot') then
        return
    end
end)

local screenshotRequesters = {}

m:OnNet('takePlayerScreenshot', function(playerId, targetId)
    local admin = SEED.GetPlayer(playerId)
    local target = m.ResolveTarget(targetId)

    if not admin or not target or not m.HasPermission(admin, 'take_player_screenshot') then
        return
    end

    screenshotRequesters[target.source] = admin.source
    m:EmitClient('takeScreenshot', target.source)
end)

m:OnNet('uploadScreenshot', function(playerId, url)
    local player = SEED.GetPlayer(playerId)

    if not player or type(url) ~= 'string' then
        return
    end

    local adminId = screenshotRequesters[player.source]
    screenshotRequesters[player.source] = nil

    local admin = adminId and SEED.GetPlayer(adminId)

    if admin then
        admin:Notify(('Screenshot: %s'):format(url))
    end
end)

m:OnNet('deleteEntity', function(playerId, netId)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    local entity = SEED.GetEntityFromNetId(tonumber(netId) or 0)

    if entity then
        entity:Delete()
    end
end)

m:OnNet('togglePlayersBlips', function(playerId, enabled)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'see_players_blips') then
        return
    end

    m.SetPlayersBlips(admin, enabled == true)
end)

m:OnNet('requestIdTagsSnapshot', function(playerId)
    m.SendIdTagsSnapshot(playerId)
end)

local spawnedObjects = {}
local spawnedPeds = {}
local followingPeds = {}

local function toModelHash(model)
    if type(model) == 'number' then
        return math.tointeger(model) or model
    end

    if type(model) == 'string' and model ~= '' then
        local asNumber = tonumber(model)
        return asNumber and math.tointeger(asNumber) or GetHashKey(model)
    end

    return nil
end

local function toVec3(value)
    if type(value) == 'vector3' or type(value) == 'vector4' then
        return vector3(value.x, value.y, value.z)
    end

    if type(value) == 'table' and value.x and value.y and value.z then
        return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
    end

    return nil
end

local function waitEntity(entity)
    local timeout = GetGameTimer() + 5000

    while entity and entity ~= 0 and not DoesEntityExist(entity) and GetGameTimer() < timeout do
        Wait(0)
    end

    return entity and entity ~= 0 and DoesEntityExist(entity)
end

local function forEachStaff(fn)
    for _, other in pairs(SEED.GetPlayers()) do
        if m.HasPermission(other, 'spawn_entities') then
            fn(other)
        end
    end
end

m:OnNet('spawnObject', function(playerId, model, coords, rotation, needFreeze, scale)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    local hash = toModelHash(model)
    coords = toVec3(coords)

    if not hash or not coords then
        return
    end

    local entity = CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, true, true, false)

    if not waitEntity(entity) then
        IO.Warn(('admin: spawnObject %s could not be created'):format(tostring(model)))
        return admin:Notify(i18n('admin_ped_action_impossible'))
    end

    SetEntityRoutingBucket(entity, GetPlayerRoutingBucket(playerId))

    rotation = toVec3(rotation)

    if rotation then
        SetEntityRotation(entity, rotation.x, rotation.y, rotation.z, 2, true)
    end

    FreezeEntityPosition(entity, needFreeze == true)

    local netId = NetworkGetNetworkIdFromEntity(entity)
    spawnedObjects[netId] = netId

    forEachStaff(function(other)
        m:EmitClient('objectSpawned', other.source, netId)
    end)

    if scale or rotation then
        m:EmitClient('updatedSpawnedObject', -1, netId, coords, rotation or vector3(0.0, 0.0, 0.0), needFreeze == true, scale)
    end
end)

m:OnNet('spawnPed', function(playerId, model, heading)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    local hash = toModelHash(model)
    local adminPed = GetPlayerPed(playerId)

    if not hash or not adminPed or adminPed == 0 then
        return
    end

    heading = tonumber(heading) or GetEntityHeading(adminPed)

    local origin = GetEntityCoords(adminPed)
    local rad = math.rad(heading)
    local x, y = origin.x - math.sin(rad) * 2.0, origin.y + math.cos(rad) * 2.0

    local ped = CreatePed(4, hash, x, y, origin.z, (heading + 180.0) % 360.0, true, true)

    if not waitEntity(ped) then
        IO.Warn(('admin: spawnPed %s could not be created'):format(tostring(model)))
        return admin:Notify(i18n('admin_ped_action_impossible'))
    end

    SetEntityRoutingBucket(ped, GetPlayerRoutingBucket(playerId))

    spawnedPeds[NetworkGetNetworkIdFromEntity(ped)] = playerId
end)

m:OnNetCb('isSpawnedPed', function(playerId, reply, netId)
    reply(spawnedPeds[tonumber(netId) or 0] ~= nil)
end)

local function sendFollowOrder(netId, targetSource)
    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return false
    end

    local owner = NetworkGetEntityOwner(entity)

    if not owner or owner <= 0 then
        return false
    end

    m:EmitClient('followSpawnedPed', owner, netId, targetSource)
    return true
end

m:OnNetCb('toggleSpawnedPedFollow', function(playerId, reply, netId, shouldFollow)
    local admin = SEED.GetPlayer(playerId)
    netId = tonumber(netId) or 0

    if not admin or not m.HasPermission(admin, 'spawn_entities') or not spawnedPeds[netId] then
        return reply(false)
    end

    if shouldFollow then
        followingPeds[netId] = playerId
        return reply(sendFollowOrder(netId, playerId))
    end

    followingPeds[netId] = nil
    sendFollowOrder(netId, nil)
    reply(true)
end)

m:OnNet('refreshSpawnedPedFollow', function(playerId, netId)
    netId = tonumber(netId) or 0

    if not spawnedPeds[netId] or not m.HasPermission(SEED.GetPlayer(playerId), 'spawn_entities') then
        return
    end

    followingPeds[netId] = followingPeds[netId] or playerId
    sendFollowOrder(netId, followingPeds[netId])
end)

m:OnNet('stopSpawnedPedFollow', function(playerId, netId)
    netId = tonumber(netId) or 0

    if not m.HasPermission(SEED.GetPlayer(playerId), 'spawn_entities') then
        return
    end

    followingPeds[netId] = nil

    if spawnedPeds[netId] then
        sendFollowOrder(netId, nil)
    end
end)

m:OnNet('playSpawnedPedEmote', function(playerId, netId, emoteName, emoteType)
    local admin = SEED.GetPlayer(playerId)
    netId = tonumber(netId) or 0

    if not admin or not m.HasPermission(admin, 'spawn_entities') or not spawnedPeds[netId] then
        return
    end

    followingPeds[netId] = nil

    local entity = NetworkGetEntityFromNetworkId(netId)

    if entity and entity ~= 0 and DoesEntityExist(entity) then
        local owner = NetworkGetEntityOwner(entity)
        m:EmitClient('playSpawnedPedEmote', owner > 0 and owner or playerId, netId, emoteName, emoteType)
    end
end)

m:OnNet('spawnVehicle', function(playerId, model, heading, keepOld)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    local vehicleModule = Modules.Get('vehicle')

    if vehicleModule and vehicleModule.SpawnAdminVehicle then
        local ok, err = pcall(vehicleModule.SpawnAdminVehicle, admin, model, heading, keepOld == true)

        if not ok then
            IO.Error(('admin: spawnVehicle failed: %s'):format(tostring(err)))
        end
    else
        IO.Warn('admin: spawnVehicle: the vehicle module has no SpawnAdminVehicle')
    end
end)

m:OnNet('removeSpawnedObject', function(playerId, netId)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    netId = tonumber(netId) or 0
    spawnedObjects[netId] = nil

    local entity = NetworkGetEntityFromNetworkId(netId)

    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end

    forEachStaff(function(other)
        m:EmitClient('objectRemoved', other.source, netId)
    end)
end)

m:OnNet('updateSpawnedObject', function(playerId, netId, coords, rotation, frozen, scale)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    netId = tonumber(netId) or 0
    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return
    end

    coords = toVec3(coords)
    rotation = toVec3(rotation) or vector3(0.0, 0.0, 0.0)

    if coords then
        SetEntityCoords(entity, coords.x, coords.y, coords.z, false, false, false, false)
    end

    SetEntityRotation(entity, rotation.x, rotation.y, rotation.z, 2, true)
    FreezeEntityPosition(entity, frozen == true)

    m:EmitClient('updatedSpawnedObject', -1, netId, coords, rotation, frozen == true, scale)
end)

AddEventHandler('entityRemoved', function(entity)
    local ok, netId = pcall(NetworkGetNetworkIdFromEntity, entity)

    if not ok or not netId then
        return
    end

    spawnedPeds[netId] = nil
    followingPeds[netId] = nil
    spawnedObjects[netId] = nil
end)

m:OnNet('fetchSpawnedObjects', function(playerId)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'spawn_entities') then
        return
    end

    local list = {}

    for netId, entry in pairs(spawnedObjects) do
        list[#list + 1] = entry
    end

    m:EmitClient('fetchSpawnedObjects', playerId, list)
end)

m:OnNetCb('getFirstEntityOwner', function(playerId, reply, netId)
    local entity = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return reply(nil)
    end

    reply(NetworkGetEntityOwner(entity))
end)

m:OnNetCb('getEntityOwner', function(playerId, reply, netId)
    local entity = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return reply(nil)
    end

    reply(NetworkGetEntityOwner(entity))
end)

local WIPE_DOCUMENT <const> = 'wipe_items'

function m.GetWipeItems()
    local document = DB.Get(WIPE_COLLECTION, WIPE_DOCUMENT)
    return document and document.items or {}
end

local function wipeItemsList()
    local items = {}

    for _, entry in ipairs(m.GetWipeItems()) do
        local item = SEED.GetItem(entry.name)

        items[#items + 1] = {
            name = entry.name,
            label = entry.label or (item and item.label) or entry.name,
        }
    end

    return items
end

local function saveWipeItems(items)
    DB.Set(WIPE_COLLECTION, WIPE_DOCUMENT, { id = WIPE_DOCUMENT, items = items, updatedAt = os.time() })
    m.BroadcastWipeItems()
end

m:OnNetCb('getPendingWipeItems', function(playerId, reply)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'wipe_items') then
        return reply(ERR.NO_PERMISSION)
    end

    reply(nil, wipeItemsList())
end)

m:OnNetCb('addWipeItem', function(playerId, reply, itemName)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'wipe_items') then
        return reply(ERR.NO_PERMISSION)
    end

    if type(itemName) ~= 'string' or not SEED.GetItem(itemName) then
        return reply(ERR.INVALID_PARAM)
    end

    local items = m.GetWipeItems()

    for i = 1, #items do
        if items[i].name == itemName then
            return reply(ERR.INVALID_PARAM)
        end
    end

    items[#items + 1] = { name = itemName, label = SEED.GetItem(itemName).label }
    saveWipeItems(items)

    reply(nil)
end)

m:OnNetCb('removeWipeItem', function(playerId, reply, itemName)
    local admin = SEED.GetPlayer(playerId)

    if not admin or not m.HasPermission(admin, 'wipe_items') then
        return reply(ERR.NO_PERMISSION)
    end

    local items = m.GetWipeItems()

    for i = #items, 1, -1 do
        if items[i].name == itemName then
            table.remove(items, i)
        end
    end

    saveWipeItems(items)
    reply(nil)
end)

function m:BroadcastWipeItems()
    local items = wipeItemsList()

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'wipe_items') then
            m:EmitClient('wipeItemsUpdated', player.source, items)
        end
    end
end

CreateThread(function()
    while not DB.IsReady() do
        Wait(250)
    end

    Wait(500)

    if m.LoadRoles then
        m.LoadRoles()
    end

    if m.LoadWarns then
        m.LoadWarns()
    end

    IO.Debug('admin: server ready')
end)

SEED.On('player:accountLoaded', function(player, account)
    if not m.IsStaff(player) then
        return
    end

    CreateThread(function()
        Wait(500)

        if not SEED.GetPlayer(player.source) then
            return
        end

        m.SendStaffData(player.source)

        if m.GetRoles then
            for _, role in pairs(m.GetRoles()) do
                m:EmitClient('role:init', player.source, role:ToClient())
            end
        end

        if m.SendWarns then
            m.SendWarns(player.source)
        end

        if m.BroadcastStopPermZones then
            m:BroadcastStopPermZones()
        end
    end)
end)

SEED.On('player:dropped', function(player)
    blipThreads[player.source] = nil
end)
