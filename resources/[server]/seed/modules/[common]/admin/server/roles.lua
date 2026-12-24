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
local Role = SEED.Classes.AdminRole

local function callerPosition(caller)
    if caller:IsOwner() then
        return math.huge
    end

    return m.GetHighestRolePosition(caller)
end

local function topAssignablePosition(player)
    if player:IsOwner() then
        return 1000
    end

    local own = m.GetHighestRolePosition(player)

    if own <= 0 then
        return 0
    end

    return own - 1
end

function m.SendRoles(player)
    for _, role in pairs(m.GetRoles()) do
        m:EmitClient('role:init', player.source, role:ToClient())
    end
end

function m.BroadcastRoleInit(role)
    local data = role:ToClient()

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'access_admin_menu') then
            m:EmitClient('role:init', player.source, data)
        end
    end
end

function m.BroadcastRoleSync(role)
    local data = role:ToClient()

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'access_admin_menu') then
            m:EmitClient('role:sync', player.source, data)
        end
    end
end

function m.BroadcastRoleRemoved(roleId)
    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'access_admin_menu') then
            m:EmitClient('role:removed', player.source, roleId)
        end
    end
end

function m.BroadcastRolesPositions()
    local positions = {}

    for roleId, role in pairs(m.GetRoles()) do
        positions[roleId] = role.position
    end

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'access_admin_menu') then
            m:EmitClient('updateRolesPositions', player.source, positions)
        end
    end
end

function m.SaveRole(role)
    role:Save()
end

function m.RefreshAccountsWithRole(role)
    local affected = {}

    for accountId, account in pairs(DB.All('accounts')) do
        local roles = account.roles or {}
        local owns = false

        for i = 1, #roles do
            local entry = roles[i]

            if type(entry) == 'table' and entry.id == role.id then
                roles[i] = {
                    id = role.id,
                    name = role.name,
                    position = role.position,
                    permissions = role.permissions,
                }
                owns = true
            end
        end

        if owns then
            SEED.SaveAccount(account)
            affected[#affected + 1] = account
        end
    end

    for i = 1, #affected do
        local account = affected[i]
        local online = SEED.GetPlayerByAccountId(account.id)

        if online then
            online:SetRoles(account.roles or {})
            m:EmitClient('role:sync', online.source, role:ToClient())
        end
    end
end

function m.GetAccountRoleObjects(account)
    local roles = {}

    for i = 1, #(account.roles or {}) do
        local entry = account.roles[i]
        local role = m.GetRole(type(entry) == 'table' and entry.id or entry)

        if role then
            roles[#roles + 1] = role:ToClient()
        end
    end

    return roles
end

local function accountHasRole(account, roleId)
    for i = 1, #(account.roles or {}) do
        local entry = account.roles[i]

        if (type(entry) == 'table' and entry.id == roleId) or entry == roleId then
            return true
        end
    end

    return false
end

function m.LoadRoles()
    table.wipe(m.Roles)

    local documents = DB.All('admin_roles')
    local count = 0

    for id, document in pairs(documents) do
        local role = Role(document.id or id, document.position or 0, document.name or 'Unknown', document.permissions or {})
        m.RegisterRole(role)
        count = count + 1
    end

    if count == 0 then
        local permissions = {}

        for i = 1, #m.PermissionCatalog do
            permissions[#permissions + 1] = m.PermissionCatalog[i].id
        end

        local role = Role('admin', 100, 'Administrateur', permissions)
        role:Save()
        m.RegisterRole(role)
        count = 1
        IO.Info('admin: seeded the Administrateur role')
    end

    IO.Debug(('admin: %d roles loaded'):format(count))
end

m:OnNetCb('getManageRolesUiData', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    local roles = {}

    for _, role in pairs(m.GetRoles()) do
        roles[#roles + 1] = role:ToClient()
    end

    local permissions = {}

    for i = 1, #m.PermissionCatalog do
        local entry = m.PermissionCatalog[i]
        permissions[entry.id] = { nameLabel = 'perm_' .. entry.id, descLabel = 'perm_' .. entry.id .. '_desc' }
    end

    reply(nil, roles, permissions)
end)

m:OnNetCb('getAllRoles', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or (not m.HasPermission(caller, 'access_admin_menu') and not m.HasPermission(caller, 'manage_roles')) then
        return reply(ERR.NO_PERMISSION)
    end

    local roles = {}

    for _, role in pairs(m.GetRoles()) do
        roles[#roles + 1] = role:ToClient()
    end

    table.sort(roles, function(a, b)
        return a.position > b.position
    end)

    reply(nil, roles)
end)

m:OnNetCb('createRole', function(playerId, reply, name, permissions)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    name = Utils.ValidateInputString(name, { minLength = 1, maxLength = 32, allowAllCharacters = true })

    if not name then
        return reply(ERR.INVALID_PARAM)
    end

    local position = topAssignablePosition(caller)

    if position <= 0 and not caller:IsOwner() then
        return reply(ERR.ROLE_POSITION_TOO_HIGH)
    end

    local sanitized = m.SanitizePermissions(permissions)

    if not caller:IsOwner() then
        for i = 1, #sanitized do
            local permissionId = sanitized[i]

            if permissionId == '*' or not caller:HasPermission(permissionId) then
                return reply(ERR.PERMISSION_NOT_OWNED)
            end
        end
    end

    local id = DB.GenerateId()
    local role = Role(id, position, name, sanitized)

    role:Save()
    m.RegisterRole(role)
    m.BroadcastRoleInit(role)

    reply(nil, id, position)
end)

m:OnNetCb('editRole', function(playerId, reply, roleId, name, permissions)
    local caller = SEED.GetPlayer(playerId)
    local role = type(roleId) == 'string' and m.GetRole(roleId) or nil

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    if not role then
        return reply(ERR.ROLE_NOT_FOUND)
    end

    if not caller:IsOwner() and role.position >= m.GetHighestRolePosition(caller) then
        return reply(ERR.ROLE_HIGHER_PRIVILEGE)
    end

    local newName = Utils.ValidateInputString(name, { minLength = 1, maxLength = 32, allowAllCharacters = true })

    if not newName then
        return reply(ERR.INVALID_PARAM)
    end

    local sanitized = m.SanitizePermissions(permissions)

    if not caller:IsOwner() then
        for i = 1, #sanitized do
            if not caller:HasPermission(sanitized[i]) and not caller:HasPermission('*') then
                return reply(ERR.PERMISSION_NOT_OWNED)
            end
        end
    end

    role:Rename(newName)
    role:SetPermissions(sanitized)
    role:Save()

    m.BroadcastRoleSync(role)
    m.RefreshAccountsWithRole(role)

    reply(nil)
end)

m:OnNetCb('updateRolePosition', function(playerId, reply, roleId, position)
    local caller = SEED.GetPlayer(playerId)
    local role = type(roleId) == 'string' and m.GetRole(roleId) or nil

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    if not role then
        return reply(ERR.ROLE_NOT_FOUND)
    end

    position = math.floor(tonumber(position) or -1)

    if position ~= position or position < 0 or position > 1000 then
        return reply(ERR.INVALID_PARAM)
    end

    if not caller:IsOwner() and (role.position >= m.GetHighestRolePosition(caller) or position >= m.GetHighestRolePosition(caller)) then
        return reply(ERR.ROLE_POSITION_TOO_HIGH)
    end

    role:SetPosition(position)
    role:Save()

    m.BroadcastRolesPositions()
    m.RefreshAccountsWithRole(role)

    local positions = {}

    for id, other in pairs(m.GetRoles()) do
        positions[id] = other.position
    end

    reply(nil, positions)
end)

m:OnNetCb('deleteRole', function(playerId, reply, roleId)
    local caller = SEED.GetPlayer(playerId)
    local role = type(roleId) == 'string' and m.GetRole(roleId) or nil

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    if not role then
        return reply(ERR.ROLE_NOT_FOUND)
    end

    if not caller:IsOwner() and role.position >= m.GetHighestRolePosition(caller) then
        return reply(ERR.ROLE_HIGHER_PRIVILEGE)
    end

    for _, account in pairs(DB.All('accounts')) do
        local roles = account.roles or {}
        local changed = false

        for i = #roles, 1, -1 do
            local entry = roles[i]

            if (type(entry) == 'table' and entry.id == roleId) or entry == roleId then
                table.remove(roles, i)
                changed = true
            end
        end

        if changed then
            SEED.SaveAccount(account)

            local online = SEED.GetPlayerByAccountId(account.id)
            if online then
                online:SetRoles(roles)
            end
        end
    end

    m.BroadcastRoleRemoved(roleId)
    role:Destroy()

    reply(nil)
end)

m:OnNetCb('addPlayerRole', function(playerId, reply, identifier, roleId)
    local caller = SEED.GetPlayer(playerId)
    local role = type(roleId) == 'string' and m.GetRole(roleId) or nil

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    if not role then
        return reply(ERR.ROLE_NOT_FOUND)
    end

    local account = SEED.GetAccount(identifier)

    if not account then
        return reply(ERR.ACCOUNT_NOT_FOUND)
    end

    if not m.OutranksAccount(caller, account) then
        return reply(ERR.TARGET_HIGHER_PRIVILEGE)
    end

    if not caller:IsOwner() and role.position >= m.GetHighestRolePosition(caller) then
        return reply(ERR.ROLE_HIGHER_PRIVILEGE)
    end

    if accountHasRole(account, roleId) then
        return reply(ERR.ROLE_ALREADY_OWNED)
    end

    account.roles = account.roles or {}
    account.roles[#account.roles + 1] = role:ToClient()

    SEED.SaveAccount(account)

    local online = SEED.GetPlayerByAccountId(account.id)

    if online then
        online:SetRoles(account.roles)

        SEED.EmitClient('gm:data', online.source, 'role:added', role:ToClient())
        m.SendStaffData(online.source)
    end

    reply(nil)
end)

m:OnNetCb('removePlayerRole', function(playerId, reply, identifier, roleId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    local account = SEED.GetAccount(identifier)

    if not account then
        return reply(ERR.ACCOUNT_NOT_FOUND)
    end

    if not m.OutranksAccount(caller, account) then
        return reply(ERR.TARGET_HIGHER_PRIVILEGE)
    end

    local removed = false

    for i = #(account.roles or {}), 1, -1 do
        local entry = account.roles[i]

        if (type(entry) == 'table' and entry.id == roleId) or entry == roleId then
            table.remove(account.roles, i)
            removed = true
        end
    end

    if not removed then
        return reply(ERR.ROLE_NOT_OWNED)
    end

    SEED.SaveAccount(account)

    local online = SEED.GetPlayerByAccountId(account.id)

    if online then
        online:SetRoles(account.roles or {})
        SEED.EmitClient('gm:data', online.source, 'role:removed', roleId)

        if not m.IsStaff(online) then
            online:SetSession('staffMode', nil)
        end
    end

    reply(nil)
end)

m:OnNetCb('getPlayerRoles', function(playerId, reply, identifier)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'access_admin_menu') then
        return reply(ERR.NO_PERMISSION)
    end

    local account = SEED.GetAccount(identifier)

    if not account then
        return reply(ERR.ACCOUNT_NOT_FOUND)
    end

    reply(nil, m.GetAccountRoleObjects(account))
end)

m:OnNetCb('getPlayersWithRole', function(playerId, reply, roleId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_roles') then
        return reply(ERR.NO_PERMISSION)
    end

    local players = {}

    for accountId, account in pairs(DB.All('accounts')) do
        if accountHasRole(account, roleId) then
            local online = SEED.GetPlayerByAccountId(accountId)
            local character = online and online:GetCharacter() or (SEED.GetAccountCharacters(accountId) or {})[1]

            players[#players + 1] = {
                id = online and online.source or nil,
                serverId = online and online.source or nil,
                nickname = character and ('%s %s'):format(character.firstname or '', character.lastname or '') or account.nickname or account.username or 'Unknown',
                identifier = accountId,
                characterId = character and character.id or nil,
                discordId = account.discordId,
                online = online ~= nil,
            }
        end
    end

    reply(nil, players)
end)
