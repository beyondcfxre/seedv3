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

local function requireWarnManager(playerId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_warns') then
        if caller then
            caller:Notify(i18n('admin_err_no_permission'))
        end

        return nil
    end

    return caller
end

local function canActOnAccount(caller, account)
    if not m.OutranksAccount(caller, account) then
        caller:Notify(i18n('admin_err_target_higher_privilege'))
        return false
    end

    return true
end

m:OnNetCb('addWarn', function(playerId, reply, definition)
    local caller = requireWarnManager(playerId)

    if not caller then
        return reply(ERR.NO_PERMISSION)
    end

    local sanitized = m.SanitizeWarnDefinition(definition)

    if not sanitized then
        return reply(ERR.INVALID_PARAM)
    end

    sanitized.id = m.NextWarnId()
    m.SaveWarnDefinition(sanitized)
    m.BroadcastWarnAdded(sanitized)

    reply(nil, sanitized.id)
end)

m:OnNetCb('editWarn', function(playerId, reply, definition)
    local caller = requireWarnManager(playerId)

    if not caller then
        return reply(ERR.NO_PERMISSION)
    end

    local sanitized = m.SanitizeWarnDefinition(definition)

    if not sanitized then
        return reply(ERR.INVALID_PARAM)
    end

    local existing = m.Warns[sanitized.id]

    if not existing then
        return reply(ERR.INVALID_PARAM)
    end

    m.SaveWarnDefinition(sanitized)
    m.BroadcastWarnUpdated(sanitized)

    reply(nil)
end)

m:OnNetCb('removeWarn', function(playerId, reply, warnId)
    local caller = requireWarnManager(playerId)

    if not caller then
        return reply(ERR.NO_PERMISSION)
    end

    local numericId = tonumber(warnId)

    if not numericId or not m.Warns[numericId] then
        return reply(ERR.INVALID_PARAM)
    end

    m.RemoveWarnDefinition(numericId)
    reply(nil)
end)

m:OnNetCb('applyWarns', function(playerId, reply, warnIds, note, accountId, noSanction)
    local caller = requireWarnManager(playerId)

    if not caller then
        return reply(ERR.NO_PERMISSION)
    end

    if type(warnIds) ~= 'table' or #warnIds == 0 or #warnIds > 50 then
        return reply(ERR.MISSING_PARAMS)
    end

    local account = SEED.GetAccount(accountId)

    if not account then
        return reply(ERR.ACCOUNT_NOT_FOUND)
    end

    if not canActOnAccount(caller, account) then
        return reply(ERR.TARGET_HIGHER_PRIVILEGE)
    end

    note = Utils.ValidateInputString(note, { minLength = 0, maxLength = 300, allowAllCharacters = true })

    for i = 1, #warnIds do
        local definition = m.Warns[tonumber(warnIds[i]) or 0]

        if not definition then
            return reply(ERR.INVALID_PARAM)
        end
    end

    for i = 1, #warnIds do
        local definition = m.Warns[tonumber(warnIds[i]) or 0]
        local entry = m.IssueWarn(account.id, definition, note, caller:GetName(), noSanction == true)

        if entry then
            m.AddAccountWarn(account.id, entry)
        end
    end

    local online = SEED.GetPlayerByAccountId(account.id)

    if online then
        m:EmitClient('showPopupWarning', online.source, i18n('admin_sanction_added'), note or '')
    end

    reply(nil)
end)

m:OnNetCb('removeAccountWarn', function(playerId, reply, accountWarnId, accountId)
    local caller = requireWarnManager(playerId)

    if not caller then
        return reply(ERR.NO_PERMISSION)
    end

    local entry = type(accountWarnId) == 'string' and DB.Get('admin_account_warns', accountWarnId) or nil

    if not entry then
        return reply(ERR.INVALID_PARAM)
    end

    local account = SEED.GetAccount(entry.accountId)

    if account and not canActOnAccount(caller, account) then
        return reply(ERR.TARGET_HIGHER_PRIVILEGE)
    end

    local removed = m.RemoveAccountWarn(accountWarnId, accountId)

    if not removed then
        return reply(ERR.INVALID_PARAM)
    end

    reply(nil)
end)
