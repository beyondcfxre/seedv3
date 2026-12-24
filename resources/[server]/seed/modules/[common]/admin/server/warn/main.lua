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

local COLLECTION <const> = 'admin_account_warns'

function m.GetAccountWarns(accountId)
    local entries = {}

    if type(accountId) ~= 'string' then
        return entries
    end

    for _, entry in pairs(DB.All(COLLECTION)) do
        if entry.accountId == accountId then
            entries[#entries + 1] = entry
        end
    end

    table.sort(entries, function(a, b)
        return (a.createdAt or 0) > (b.createdAt or 0)
    end)

    return entries
end

function m.GetAccountWarnList(accountId)
    local list = {}

    for _, entry in pairs(m.GetAccountWarns(accountId)) do
        list[#list + 1] = {
            id = entry.id,
            warnId = entry.warnId,
            label = entry.label,
            note = entry.note,
            author = entry.author,
            createdAt = entry.createdAt,
            expiresAt = entry.expiresAt,
            stages = entry.stages,
        }
    end

    return list
end

function m.AddAccountWarn(accountId, entry)
    entry.accountId = accountId
    DB.Set(COLLECTION, entry.id, entry)
end

function m.RemoveAccountWarn(accountWarnId, accountId)
    local entry = DB.Get(COLLECTION, accountWarnId)

    if not entry or (accountId and entry.accountId ~= accountId) then
        return false
    end

    DB.Delete(COLLECTION, accountWarnId)
    return true
end

function m.GetActiveAccountWarns(accountId)
    local active = {}
    local now = os.time()

    for _, entry in pairs(m.GetAccountWarns(accountId)) do
        if not entry.expiresAt or entry.expiresAt > now then
            active[#active + 1] = entry
        end
    end

    return active
end

function m.ShowPopupWarning(player, message, reason)
    if not player then
        return
    end

    m:EmitClient('showPopupWarning', player.source, message, reason)
end

function m.ShowWarnUI(playerId, accountId, accountName)
    local account = SEED.GetAccount(accountId)

    if not account then
        return
    end

    m:EmitClient('showWarnUI', playerId, accountId, accountName or account.nickname or 'Unknown', m.GetAccountWarnList(accountId))
end
