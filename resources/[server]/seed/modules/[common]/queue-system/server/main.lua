--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('queue-system')

if not m then
    return
end

local CFG = m:CFG() or {}

local queue = {}

local byLicense = {}

local admitting = false
local lastAdmitAt = 0

local function maxPlayers()
    return math.max(0, GetConvarInt('sv_maxclients', 32) - (CFG.ReserveSlots or 0))
end

local function identifierPriority(identifier)
    if not identifier then
        return 0
    end

    for _, priorityIdentifier in ipairs(CFG.PriorityIdentifiers or {}) do
        if priorityIdentifier == identifier then
            return 1000
        end
    end

    return 0
end

local function accountForLicense(license)
    if not license or not DB.IsReady() then
        return nil
    end

    local ok, account = pcall(SEED.GetAccountByGameIdentifier, license)
    return ok and account or nil
end

local function computePriority(license, identifiers)
    local priority = identifierPriority(license)

    for i = 1, #identifiers do
        priority = math.max(priority, identifierPriority(identifiers[i]))
    end

    local account = accountForLicense(license)

    if account then
        priority = math.max(priority, tonumber(account.extra and account.extra.queuePriority) or 0)

        for _, role in ipairs(account.roles or {}) do
            for _, permission in ipairs(role.permissions or {}) do
                priority = math.max(priority, (CFG.Priorities or {})[permission] or 0)
            end
        end

        if account.isOwner then
            priority = math.max(priority, 1000)
        end
    end

    return priority
end

local function licenseOf(source)
    for _, identifier in ipairs(GetPlayerIdentifiers(source) or {}) do
        if identifier:find('^license:') then
            return identifier
        end
    end

    return nil
end

local function formatMessage(text, position, total)
    return (text:gsub('%${position}', tostring(position)):gsub('%${total}', tostring(total)))
end

local function sortedQueue()
    local ordered = {}

    for i = 1, #queue do
        ordered[i] = queue[i]
    end

    table.sort(ordered, function(a, b)
        if a.priority ~= b.priority then
            return a.priority > b.priority
        end

        return a.joinedAt < b.joinedAt
    end)

    return ordered
end

local function removeEntry(entry)
    for i = #queue, 1, -1 do
        if queue[i] == entry then
            table.remove(queue, i)
            break
        end
    end

    if entry.license and byLicense[entry.license] == entry then
        byLicense[entry.license] = nil
    end
end

local function connectedCount()
    return #GetPlayers()
end

local function hasFreeSlot()
    return connectedCount() < maxPlayers()
end

local function pump()
    if admitting then
        return
    end

    admitting = true

    local now = os.time()
    local maxWait = (CFG.MaxWaitMinutes or 0) * 60

    for _, entry in ipairs(sortedQueue()) do
        if maxWait > 0 and now - entry.joinedAt > maxWait then
            removeEntry(entry)
            pcall(entry.deferrals.done, 'Temps d\'attente dépassé. Reconnectez-vous.')
        end
    end

    local ordered = sortedQueue()

    for position, entry in ipairs(ordered) do
        if entry.admitted then
            goto continue
        end

        pcall(entry.deferrals.update, formatMessage((CFG.Messages or {}).queued or 'File d\'attente : ${position}/${total}.', position, #ordered))

        ::continue::
    end

    while hasFreeSlot() and #queue > 0 do
        local nowMs = GetGameTimer()

        if nowMs - lastAdmitAt < (CFG.AdmitInterval or 1500) then
            break
        end

        local entry = sortedQueue()[1]

        if not entry then
            break
        end

        entry.admitted = true
        removeEntry(entry)

        lastAdmitAt = nowMs

        pcall(entry.deferrals.update, (CFG.Messages or {}).admitted or 'Connexion en cours...')
        pcall(entry.deferrals.done)

        IO.Debug(('queue: admitted %s (priority %s)'):format(entry.name, entry.priority))
    end

    admitting = false
end

local function refuse(entry, reason)
    removeEntry(entry)
    pcall(entry.deferrals.done, reason)
end

m.lastPumpAt = 0

AddEventHandler('playerConnecting', function(name, setKickReason, deferrals)
    if CFG.Enabled == false then
        return
    end

    local src = source

    deferrals.defer()
    Wait(0)

    if hasFreeSlot() and #queue == 0 then
        return deferrals.done()
    end

    local maxQueue = CFG.MaxQueueLength or 0

    if maxQueue > 0 and #queue >= maxQueue then
        return deferrals.done((CFG.Messages or {}).full or 'Le serveur est complet.')
    end

    local license = licenseOf(src)

    if license and byLicense[license] then
        local previous = byLicense[license]
        removeEntry(previous)
        pcall(previous.deferrals.done, 'Vous êtes déjà dans la file d\'attente.')
    end

    local identifiers = GetPlayerIdentifiers(src) or {}

    local entry = {
        source = src,
        name = name,
        license = license,
        priority = computePriority(license, identifiers),
        joinedAt = os.time(),
        deferrals = deferrals,
        admitted = false,
    }

    queue[#queue + 1] = entry

    if license then
        byLicense[license] = entry
    end

    deferrals.update(formatMessage((CFG.Messages or {}).queued or 'File d\'attente : ${position}/${total}.', #queue, #queue))

    IO.Debug(('queue: %s joined at position %d (priority %s)'):format(name, #queue, entry.priority))

    CreateThread(function()
        Wait(0)
        pump()
    end)
end)

AddEventHandler('playerDropped', function()
    CreateThread(function()
        Wait(250)
        pump()
    end)
end)

m:OnStart(function()
    CreateThread(function()
        while true do
            Wait(1000)
            pump()
        end
    end)
end)

function m.GetQueueState(source)
    for position, entry in ipairs(sortedQueue()) do
        if entry.source == source then
            return { position = position, total = #queue, priority = entry.priority }
        end
    end

    return nil
end

function m.GetQueueSize()
    return #queue
end

m.Clear = function()
    for _, entry in ipairs(sortedQueue()) do
        refuse(entry, 'File d\'attente réinitialisée.')
    end
end

exports('getQueueState', m.GetQueueState)
exports('getQueueSize', m.GetQueueSize)
exports('clearQueue', m.Clear)
