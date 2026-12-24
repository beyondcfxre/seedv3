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
local COLLECTION <const> = 'admin_reports'
local COUNT_COLLECTION <const> = 'admin_report_counts'

local MAX_MESSAGE_LENGTH <const> = 500
local MIN_MESSAGE_LENGTH <const> = 3
local MET_VALIDITY <const> = 60 * 60 * 1000

local metByPlayer = {}

local nextMetKey = 1

SEED.On('player:dropped', function(player)
    metByPlayer[player.source] = nil
end)

function m.HasPendingReport(reporter)
    for _, report in pairs(DB.All(COLLECTION)) do
        if report.status == 'pending' and report.reporterCharacterId == reporter:GetCharacterId() then
            return true
        end
    end

    return false
end

local function sanitizeMessage(message)
    return Utils.ValidateInputString(message, {
        minLength = MIN_MESSAGE_LENGTH,
        maxLength = MAX_MESSAGE_LENGTH,
        allowAllCharacters = true,
        collapseWhitespace = true,
    })
end

local function createReport(reporter, target, targetCharacter, targetAccount, message)
    local report = {
        id = DB.GenerateId(),
        status = 'pending',
        reporterServerId = reporter.source,
        reporterCharacterId = reporter:GetCharacterId(),
        reporterAccountId = reporter:GetAccountId(),
        playerName = reporter:GetFullName() or reporter:GetName(),
        message = message,
        createdAt = os.time(),
        priority = m.DefaultReportPriority or 1000,
        reported = target and {
            name = target:GetName(),
            characterName = target:GetFullName(),
            serverId = target.source,
            characterId = targetCharacter and targetCharacter.id or nil,
            accountId = targetAccount and targetAccount.id or nil,
        } or {
            name = targetCharacter and ('%s %s'):format(targetCharacter.firstname or '', targetCharacter.lastname or '') or 'Unknown',
            characterId = targetCharacter and targetCharacter.id or nil,
            accountId = targetAccount and targetAccount.id or nil,
        },
    }

    DB.Set(COLLECTION, report.id, report)
    m.BroadcastNewReport(report)

    for _, staff in pairs(SEED.GetPlayers()) do
        if m.HasPermission(staff, 'take_reports') then
            m.SendStaffData(staff.source)
        end
    end

    return report
end

local function closeReport(report, code, staff)
    report.status = code == 1 and 'taken' or 'rejected'
    report.closedAt = os.time()
    report.closedBy = staff:GetName()

    DB.Set(COLLECTION, report.id, report)
    m.BroadcastRemovedReport(report.id, code, staff:GetName())

    local reporter = report.reporterServerId and SEED.GetPlayer(report.reporterServerId)

    if reporter then
        m:EmitClient('setAsReportFree', reporter.source, code == 1 and 1 or 2)
    end

    m.BroadcastStaffData()
end

local function incrementReportCount(staff)
    local document = DB.Get(COUNT_COLLECTION, staff:GetAccountId() or tostring(staff.source)) or {
        id = staff:GetAccountId() or tostring(staff.source),
        name = staff:GetName(),
        count = 0,
    }

    document.name = staff:GetName()
    document.count = (document.count or 0) + 1

    DB.Set(COUNT_COLLECTION, document.id, document)
end

function m.GetReportCounts()
    local counts = {}

    for _, document in pairs(DB.All(COUNT_COLLECTION)) do
        counts[#counts + 1] = { name = document.name or 'Unknown', count = document.count or 0 }
    end

    table.sort(counts, function(a, b)
        return a.count > b.count
    end)

    return counts
end

m:OnNetCb('metPlayer', function(playerId, reply, targetServerId)
    local reporter = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetServerId) or -1)

    if not reporter or not target or target.source == playerId then
        return reply(nil)
    end

    if not reporter:GetCharacter() or not target:GetCharacter() then
        return reply(nil)
    end

    if #(reporter:GetCoords() - target:GetCoords()) > 50.0 then
        return reply(nil)
    end

    metByPlayer[playerId] = metByPlayer[playerId] or {}

    local key = nextMetKey
    nextMetKey = nextMetKey + 1

    metByPlayer[playerId][#metByPlayer[playerId] + 1] = {
        key = key,
        targetCharacterId = target:GetCharacterId(),
        targetAccountId = target:GetAccountId(),
        targetServerId = target.source,
        metAt = GetGameTimer(),
    }

    local now = GetGameTimer()
    for i = #metByPlayer[playerId], 1, -1 do
        if now - metByPlayer[playerId][i].metAt > MET_VALIDITY then
            table.remove(metByPlayer[playerId], i)
        end
    end

    while #metByPlayer[playerId] > 100 do
        table.remove(metByPlayer[playerId], 1)
    end

    reply(key)
end)

m:OnNetCb('reportPlayer', function(playerId, reply, key, message)
    local reporter = SEED.GetPlayer(playerId)

    if not reporter or not reporter:GetCharacter() then
        return reply('invalid_message')
    end

    message = sanitizeMessage(message)

    if not message then
        return reply('invalid_message')
    end

    local metEntry = nil
    local entries = metByPlayer[playerId] or {}

    for i = 1, #entries do
        if entries[i].key == tonumber(key) then
            metEntry = entries[i]
            break
        end
    end

    if not metEntry then
        return reply('invalid_message')
    end

    if m.HasPendingReport(reporter) then
        return reply('pending')
    end

    local target = SEED.GetPlayer(metEntry.targetServerId)
    local targetCharacter = target and target:GetCharacter() or SEED.GetCharacter(metEntry.targetCharacterId)
    local targetAccount = target and target:GetAccount() or SEED.GetAccount(metEntry.targetAccountId)

    createReport(reporter, target, targetCharacter, targetAccount, message)

    reply('sent')
end)

m:OnNet('addReport', function(playerId, message)
    local reporter = SEED.GetPlayer(playerId)

    if not reporter or not reporter:GetCharacter() then
        return
    end

    message = sanitizeMessage(message)

    if not message then
        reporter:Notify(i18n('invalid_message'))
        m:EmitClient('setAsReportFree', reporter.source, 2)
        return
    end

    if m.HasPendingReport(reporter) then
        reporter:Notify(i18n('admin_report_already_pending'))
        m:EmitClient('setAsReportFree', reporter.source, 2)
        return
    end

    createReport(reporter, nil, nil, nil, message)
end)

m:OnNet('cancelReport', function(playerId)
    local reporter = SEED.GetPlayer(playerId)

    if not reporter then
        return
    end

    for reportId, report in pairs(DB.All(COLLECTION)) do
        if report.status == 'pending' and report.reporterCharacterId == reporter:GetCharacterId() then
            DB.Delete(COLLECTION, reportId)
            m:BroadcastStaffData()
            break
        end
    end
end)

m:OnNet('takeReport', function(playerId, reportId)
    local staff = SEED.GetPlayer(playerId)

    if not staff or not m.HasPermission(staff, 'take_reports') then
        return
    end

    local report = DB.Get(COLLECTION, reportId)

    if not report or report.status ~= 'pending' then
        return
    end

    closeReport(report, 1, staff)
    incrementReportCount(staff)
end)

m:OnNet('rejectReport', function(playerId, reportId)
    local staff = SEED.GetPlayer(playerId)

    if not staff or not m.HasPermission(staff, 'take_reports') then
        return
    end

    local report = DB.Get(COLLECTION, reportId)

    if not report or report.status ~= 'pending' then
        return
    end

    closeReport(report, 2, staff)
end)

function m.OpenReportCountMenu(playerId)
    m:EmitClient('openReportCountMenu', playerId, m.GetReportCounts())
end
