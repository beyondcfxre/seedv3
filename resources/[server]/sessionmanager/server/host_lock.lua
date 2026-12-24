local SessionManager = {}
SessionManager.sessions = {}
SessionManager.hostLocked = false
SessionManager.hostIdentifier = nil

AddEventHandler('playerJoining', function()
    local source = source
    local srcName = GetPlayerName(source)
    local license = nil
    for i = 0, GetNumPlayerIdentifiers(source) - 1 do
        local id = GetPlayerIdentifier(source, i)
        if id and id:sub(1, 8) == 'license:' then
            license = id
            break
        end
    end

    SessionManager.sessions[source] = {
        id = source,
        name = srcName or 'inconnu',
        license = license,
        joinedAt = os.time(),
        identifiers = {},
    }

    for i = 0, GetNumPlayerIdentifiers(source) - 1 do
        local id = GetPlayerIdentifier(source, i)
        table.insert(SessionManager.sessions[source].identifiers, id)
    end
end)

AddEventHandler('playerDropped', function()
    local source = source
    if SessionManager.sessions[source] then
        SessionManager.sessions[source] = nil
    end
end)

function SessionManager.LockHost(identifier)
    SessionManager.hostIdentifier = identifier
    SessionManager.hostLocked = true
    print('^2[sessionmanager]^7 Verrouillage hôte active pour: ' .. tostring(identifier))
end

function SessionManager.UnlockHost()
    SessionManager.hostIdentifier = nil
    SessionManager.hostLocked = false
    print('^2[sessionmanager]^7 Verrouillage hôte desactive')
end

function SessionManager.CheckAccess(source)
    if not SessionManager.hostLocked then
        return true, ''
    end

    local license = nil
    for i = 0, GetNumPlayerIdentifiers(source) - 1 do
        local id = GetPlayerIdentifier(source, i)
        if id and id:sub(1, 8) == 'license:' then
            license = id
            break
        end
    end

    if license and license == SessionManager.hostIdentifier then
        return true, ''
    end

    return false, 'Serveur verrouille pour l\'hôte uniquement.'
end

function SessionManager.GetSession(source)
    return SessionManager.sessions[source]
end

function SessionManager.GetCount()
    local count = 0
    for _ in pairs(SessionManager.sessions) do
        count = count + 1
    end
    return count
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
    local source = source
    if deferrals then
        deferrals.defer()
        Wait(0)

        local allowed, reason = SessionManager.CheckAccess(source)
        if not allowed then
            deferrals.done(reason)
            return
        end

        deferrals.done()
    end
end)

exports('LockHost', SessionManager.LockHost)
exports('UnlockHost', SessionManager.UnlockHost)
exports('CheckAccess', SessionManager.CheckAccess)
exports('GetSession', SessionManager.GetSession)
exports('GetCount', SessionManager.GetCount)
