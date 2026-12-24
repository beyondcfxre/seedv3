--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

AUTH = AUTH or {}

local SESSION_COLLECTION <const> = 'sessions'
local ACCOUNT_COLLECTION <const> = 'accounts'

local HASH_ROUNDS <const> = 300

local loginLimiter = nil

local function getLoginLimiter()
    if not loginLimiter then
        loginLimiter = RateLimiter.New({
            limit = GlobalCFG.AuthMaxAttemptsPerMinute or 8,
            window = 60 * 1000,
        })
    end

    return loginLimiter
end

local registerLimiter = nil
local resetLimiter = nil

local function getRegisterLimiter()
    if not registerLimiter then
        registerLimiter = RateLimiter.New({ limit = 5, window = 60 * 1000 })
    end

    return registerLimiter
end

local function getResetLimiter()
    if not resetLimiter then
        resetLimiter = RateLimiter.New({ limit = 10, window = 60 * 1000 })
    end

    return resetLimiter
end

local function toHex(value)
    return (value:gsub('.', function(char)
        return ('%02x'):format(char:byte())
    end))
end

local function hashPassword(password, salt)
    local hash = Crypto.sha256(salt .. password)

    for _ = 1, HASH_ROUNDS do
        hash = Crypto.sha256(hash .. salt)
    end

    return toHex(hash)
end

local function safeEquals(a, b)
    if type(a) ~= 'string' or type(b) ~= 'string' or #a ~= #b then
        return false
    end

    local result = 0

    for i = 1, #a do
        result = result | (a:byte(i) ~ b:byte(i))
    end

    return result == 0
end

local function verifyPassword(account, password)
    local stored = account.passwordHash

    if type(stored) ~= 'string' or stored == '' then
        return false
    end

    if stored:sub(1, 2) == '$2' then
        return VerifyPasswordHash(password, stored) == true
    end

    if not safeEquals(hashPassword(password, account.passwordSalt or ''), stored) then
        return false
    end

    account.passwordHash = GetPasswordHash(password)
    account.passwordSalt = nil

    return true
end

local function hashToken(token)
    return toHex(Crypto.sha256('seed-session:' .. token))
end

local function validUsername(value)
    return Utils.ValidateInputString(value, { minLength = 3, maxLength = 24 })
end

local function validPassword(value)
    return Utils.ValidateInputString(value, {
        minLength = 8,
        maxLength = 72,
        allowAllCharacters = true,
        trim = false,
    })
end

local function validMail(value)
    if type(value) ~= 'string' then
        return nil
    end

    value = value:lower():gsub('%s+', '')

    if not Utils.IsValidMail(value) then
        return nil
    end

    return value
end

local function validNickname(value)
    return Utils.ValidateInputString(value, { minLength = 2, maxLength = 24 })
end

function AUTH.CreateSession(account, remember)
    local token = ('%s%s'):format(Utils.String.GetRandom(40), tostring(os.time()))
    local duration = GlobalCFG.SessionDuration or (30 * 24 * 60 * 60)

    if not remember then
        duration = 12 * 60 * 60
    end

    local document = {
        accountId = account.id,
        createdAt = os.time(),
        expiresAt = os.time() + duration,
        remember = remember == true,
    }

    DB.Set(SESSION_COLLECTION, hashToken(token), document)

    return token
end

function AUTH.ValidateSession(token, license)
    if type(token) ~= 'string' or token == '' then
        return nil
    end

    local session = DB.Get(SESSION_COLLECTION, hashToken(token))

    if not session or (session.expiresAt or 0) <= os.time() then
        return nil
    end

    local account = SEED.GetAccount(session.accountId)

    if not account then
        return nil
    end

    if account.gameIdentifiers and license then
        local found = false

        for _, identifier in ipairs(account.gameIdentifiers) do
            if identifier == license then
                found = true
                break
            end
        end

        if not found and #account.gameIdentifiers > 0 then
            return nil
        end
    end

    return account
end

function AUTH.DestroyAccountSessions(accountId)
    local sessions = DB.Find(SESSION_COLLECTION, { accountId = accountId })

    for sessionId in pairs(sessions) do
        DB.Delete(SESSION_COLLECTION, sessionId)
    end
end

function AUTH.DestroySession(token)
    if type(token) == 'string' and token ~= '' then
        DB.Delete(SESSION_COLLECTION, hashToken(token))
    end
end

function AUTH.Initialize()

    CreateThread(function()
        while true do
            Wait(10 * 60 * 1000)

            getLoginLimiter():Sweep()
            getRegisterLimiter():Sweep()
            getResetLimiter():Sweep()

            local sessions = DB.All(SESSION_COLLECTION)
            local now = os.time()

            for sessionId, session in pairs(sessions) do
                if (session.expiresAt or 0) <= now then
                    DB.Delete(SESSION_COLLECTION, sessionId)
                end
            end
        end
    end)
end

local function getGameIdentifiers(player)
    local identifiers = {}

    for _, identifier in ipairs(player:GetIdentifiers()) do
        if identifier:find('^license:') or identifier:find('^discord:') or identifier:find('^steam:') or identifier:find('^fivem:') then
            identifiers[#identifiers + 1] = identifier
        end
    end

    return identifiers
end

local function getLicenses(player)
    local licenses = {}

    for _, identifier in ipairs(player:GetIdentifiers()) do
        if identifier:find('^license:') then
            licenses[#licenses + 1] = identifier
        end
    end

    return licenses
end

local function bindIdentifier(account, identifier)
    account.gameIdentifiers = account.gameIdentifiers or {}

    for _, candidate in ipairs(account.gameIdentifiers) do
        if candidate == identifier then
            return
        end
    end

    account.gameIdentifiers[#account.gameIdentifiers + 1] = identifier
end

local LOGIN_METHODS <const> = {
    license = 'license',
    gta = 'license',
    fivem = 'fivem',
    cfx = 'fivem',
    discord = 'discord',
    steam = 'steam',
}

local function methodIdentifier(player, method)
    local identifierType = type(method) == 'string' and LOGIN_METHODS[method:lower()]
    return identifierType and player:GetIdentifier(identifierType) or nil
end

function AUTH.FindAccountForPlayer(player)
    for _, license in ipairs(getLicenses(player)) do
        local account = SEED.GetAccountByGameIdentifier(license)

        if account then
            return account
        end
    end

    return nil
end

function AUTH.BuildPrelogin(player)
    local account = AUTH.FindAccountForPlayer(player)

    return {
        lastAccount = account and {
            nickname = account.nickname,
            username = account.username,
            mail = account.mail,
        } or nil,
        onlinePlayers = SEED.GetPlayerCount(),
        maxPlayers = SEED.GetMaxPlayers(),
    }
end

function AUTH.AttachAccount(player, account)
    local online = SEED.GetPlayerByAccountId(account.id)

    if online and online.source ~= player.source then
        online:Kick('This account was used on another connection.')
        online:SetAccount(nil)
    end

    player:SetAccount(account)

    player.isOwner = account.isOwner == true or SEED.IsOwnerIdentifier(player:GetIdentifier('license'))
    player:SetRoles(account.roles or {})

    if player.isOwner then
        player:ApplyRoles()
    end

    SEED.Emit('player:accountLoaded', player, account)
end

function AUTH.ShowLogin(player)
    player:SetAccount(nil)

    local recovery = GetConvarBool('seed_accountsRecovery', false)
    SEED.EmitClient('auth:showUi', player.source, AUTH.BuildPrelogin(player), recovery)
end

function AUTH.ResumeSession(player, token)
    local license = player:GetIdentifier('license')
    local account = AUTH.ValidateSession(token, license)

    if not account then
        return false
    end

    player:SetSession('authToken', token)
    AUTH.AttachAccount(player, account)

    SEED.SendEarlyInfo(player.source)
    player:SendInitUser()

    return true
end

SEED.OnNet('sessionStarted', function(playerId, token)
    while not DB.IsReady() do
        Wait(100)
    end

    local player = SEED.EnsurePlayer(playerId)

    if not player or player:GetAccount() then
        return
    end

    if type(token) == 'string' and AUTH.ResumeSession(player, token) then
        return
    end

    AUTH.ShowLogin(player)
end)

local function waitForAccount(player)
    if player:GetAccount() then
        return true
    end

    return false
end

SEED.OnNetCb('auth:login', function(playerId, reply, username, password, remember)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not getLoginLimiter():IsAllowed(playerId) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if type(username) == 'string' then
        username = username:lower()
    end

    username = validUsername(username)

    if not username then
        return reply(E.ERRS.LOGIN_INVALID_USERNAME)
    end

    password = validPassword(password)

    if not password then
        return reply(E.ERRS.LOGIN_INVALID_PASSWORD)
    end

    local account = select(1, SEED.GetAccountByUsername(username))

    if not account then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    if account.isTemporary then
        return reply(E.ERRS.LOGIN_ACCOUNT_NOT_TEMPORARY)
    end

    if not verifyPassword(account, password) then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    local licenses = getLicenses(player)

    if #licenses == 0 then
        return reply(E.ERRS.NO_GAME_IDENTIFIER)
    end

    if account.gameIdentifiers and #account.gameIdentifiers > 0 then
        local bound = false

        for _, identifier in ipairs(account.gameIdentifiers) do
            if identifier:find('^license:') then
                for _, license in ipairs(licenses) do
                    if identifier == license then
                        bound = true
                        break
                    end
                end

                if bound then
                    break
                end
            end
        end

        if not bound then
            return reply(E.ERRS.LOGIN_ONE_ACCOUNT_PER_GAME)
        end
    else
        bindIdentifier(account, licenses[1])
        SEED.SaveAccount(account)
    end

    account.lastLoginAt = os.time()
    SEED.SaveAccount(account)

    local token = AUTH.CreateSession(account, remember == true)

    player:SetSession('authToken', token)
    player:SetSession('pendingAccountId', account.id)

    reply(nil, AUTH.BuildPrelogin(player), token)
end)

SEED.OnNetCb('auth:loginWith', function(playerId, reply, method)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not getLoginLimiter():IsAllowed(playerId) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local identifier = methodIdentifier(player, method)

    if not identifier then
        return reply(E.ERRS.LOGIN_CANNOT_WITH)
    end

    local account = AUTH.FindAccountForPlayer(player) or SEED.GetAccountByGameIdentifier(identifier)

    if not account then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND, {
            preferredAccountUsername = (player:GetName():gsub('[^%w_]', '')):sub(1, 20),
        })
    end

    local license = player:GetIdentifier('license')
    local before = #(account.gameIdentifiers or {})

    if license then
        bindIdentifier(account, license)
    end

    bindIdentifier(account, identifier)

    account.lastLoginAt = os.time()

    if #(account.gameIdentifiers or {}) ~= before then
        IO.Info(('auth: account %s bound to %s'):format(account.username or account.id, identifier))
    end

    SEED.SaveAccount(account)

    local token = AUTH.CreateSession(account, true)

    player:SetSession('authToken', token)
    player:SetSession('pendingAccountId', account.id)

    reply(nil, AUTH.BuildPrelogin(player), token)
end)

SEED.OnNetCb('auth:recover', function(playerId, reply, firstname, lastname)
    local player = SEED.GetPlayer(playerId)

    if not player or not GetConvarBool('seed_accountsRecovery', false) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not getRegisterLimiter():IsAllowed(('recover:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local first = Utils.ValidateInputString(firstname, { minLength = 1, maxLength = 32 })
    local last = Utils.ValidateInputString(lastname, { minLength = 1, maxLength = 32 })

    if not first or not last then
        return reply(E.ERRS.LOGIN_INVALID_NICKNAME)
    end

    for _, character in pairs(DB.All('characters')) do
        if character.firstname == first and character.lastname == last then
            local account = SEED.GetAccount(character.accountId)

            for _, license in ipairs(getLicenses(player)) do
                for _, identifier in ipairs(account and account.gameIdentifiers or {}) do
                    if identifier == license then
                        local token = AUTH.CreateSession(account, true)
                        player:SetSession('authToken', token)
                        return reply(nil, AUTH.BuildPrelogin(player), token)
                    end
                end
            end
        end
    end

    reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
end)

SEED.OnNetCb('auth:register', function(playerId, reply, username, password, mail, remember)
    local player = SEED.GetPlayer(playerId)

    if not getRegisterLimiter():IsAllowed(('register:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not player then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not getLoginLimiter():IsAllowed(playerId) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local licenses = getLicenses(player)

    if #licenses == 0 then
        return reply(E.ERRS.NO_GAME_IDENTIFIER)
    end

    if AUTH.FindAccountForPlayer(player) then
        return reply(E.ERRS.LOGIN_ONE_ACCOUNT_PER_GAME)
    end

    username = validUsername(username)
    if not username then
        return reply(E.ERRS.LOGIN_INVALID_USERNAME)
    end

    username = username:lower()

    password = validPassword(password)
    if not password then
        return reply(E.ERRS.LOGIN_INVALID_PASSWORD)
    end

    mail = validMail(mail)
    if not mail then
        return reply(E.ERRS.LOGIN_INVALID_MAIL)
    end

    if SEED.GetAccountByUsername(username) then
        return reply(E.ERRS.LOGIN_USERNAME_TAKEN)
    end

    if SEED.GetAccountByMail(mail) then
        return reply(E.ERRS.LOGIN_MAIL_TAKEN)
    end

    local account = {
        id = DB.GenerateId(),
        username = username,
        nickname = validNickname(player:GetName():sub(1, 24)) or username,
        mail = mail,
        passwordHash = GetPasswordHash(password),
        shopTokens = 0,
        isTemporary = false,
        gameIdentifiers = getGameIdentifiers(player),
        addonGroups = {},
        extra = {},
        roles = {},
        isOwner = false,
        createdAt = os.time(),
        lastLoginAt = os.time(),
    }

    SEED.SaveAccount(account)

    local token = AUTH.CreateSession(account, remember == true)

    player:SetSession('authToken', token)
    player:SetSession('pendingAccountId', account.id)

    reply(nil, AUTH.BuildPrelogin(player), token)
end)

SEED.OnNetCb('auth:registerWith', function(playerId, reply, method, username)
    local player = SEED.GetPlayer(playerId)

    if not getRegisterLimiter():IsAllowed(('registerWith:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not player then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local identifier = methodIdentifier(player, method)

    if not identifier or not player:GetIdentifier('license') then
        return reply(E.ERRS.LOGIN_CANNOT_WITH)
    end

    if AUTH.FindAccountForPlayer(player) or SEED.GetAccountByGameIdentifier(identifier) then
        return reply(E.ERRS.LOGIN_ONE_ACCOUNT_PER_GAME)
    end

    username = validUsername(username)
    if not username then
        return reply(E.ERRS.LOGIN_INVALID_USERNAME)
    end

    username = username:lower()

    if SEED.GetAccountByUsername(username) then
        return reply(E.ERRS.LOGIN_USERNAME_TAKEN)
    end

    local salt = Utils.String.GetRandom(24)
    local account = {
        id = DB.GenerateId(),
        username = username,
        nickname = validNickname(player:GetName():sub(1, 24)) or username,
        mail = nil,
        passwordSalt = salt,
        passwordHash = nil,
        shopTokens = 0,
        isTemporary = false,
        gameIdentifiers = getGameIdentifiers(player),
        addonGroups = {},
        extra = {},
        roles = {},
        isOwner = false,
        createdAt = os.time(),
        lastLoginAt = os.time(),
    }

    SEED.SaveAccount(account)

    local token = AUTH.CreateSession(account, true)
    player:SetSession('authToken', token)
    player:SetSession('pendingAccountId', account.id)

    reply(nil, AUTH.BuildPrelogin(player), token)
end)

SEED.OnNetCb('auth:editNickname', function(playerId, reply, nickname)
    local player = SEED.GetPlayer(playerId)
    local account = player and player:GetAccount()

    if not player or not account then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    nickname = validNickname(nickname)
    if not nickname then
        return reply(E.ERRS.LOGIN_INVALID_NICKNAME)
    end

    account.nickname = nickname
    SEED.SaveAccount(account)

    reply(nil)
end)

SEED.OnNetCb('auth:editMail', function(playerId, reply, mail)
    local player = SEED.GetPlayer(playerId)
    local account = player and player:GetAccount()

    if not player or not account then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    mail = validMail(mail)
    if not mail then
        return reply(E.ERRS.LOGIN_INVALID_MAIL)
    end

    local existing = select(1, SEED.GetAccountByMail(mail))
    if existing and existing.id ~= account.id then
        return reply(E.ERRS.LOGIN_MAIL_TAKEN)
    end

    account.mail = mail
    SEED.SaveAccount(account)

    reply(nil)
end)

SEED.OnNetCb('auth:askPasswordReset', function(playerId, reply, username)
    if not getResetLimiter():IsAllowed(('askReset:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local player = SEED.GetPlayer(playerId)
    local account = select(1, SEED.GetAccountByUsername((validUsername(username) or ''):lower()))

    if not player or not account or not account.mail then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    if not account.resetToken or (account.resetTokenExpiresAt or 0) <= os.time() then
        account.resetToken = ('%06d'):format(math.random(0, 999999))
        account.resetTokenExpiresAt = os.time() + 15 * 60
        account.resetTokenAttempts = 0
        SEED.SaveAccount(account)
    end

    IO.Info(('password reset code for %s: %s'):format(account.username, account.resetToken))

    local logs = Modules and Modules.Get('logs')
    if logs then
        logs.Write('auth.passwordReset.asked', 'Password reset asked for ${account}', { account = account.username })
    end

    reply(nil)
end)

SEED.OnNetCb('auth:isPasswordResetTokenValid', function(playerId, reply, username, token)
    if not getResetLimiter():IsAllowed(('checkResetToken:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local account = select(1, SEED.GetAccountByUsername((validUsername(username) or ''):lower()))

    if not account or not account.resetToken or not account.resetTokenExpiresAt then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    if account.resetTokenExpiresAt <= os.time() then
        return reply(E.ERRS.LOGIN_PASSWORD_TOKEN_EXPIRED)
    end

    if (account.resetTokenAttempts or 0) >= 5 or not safeEquals(tostring(token), account.resetToken) then
        account.resetTokenAttempts = (account.resetTokenAttempts or 0) + 1
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    reply(nil)
end)

SEED.OnNetCb('auth:passwordReset', function(playerId, reply, username, token, password)
    if not getResetLimiter():IsAllowed(('passwordReset:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    local account = select(1, SEED.GetAccountByUsername((validUsername(username) or ''):lower()))

    if not account or not account.resetToken or not account.resetTokenExpiresAt then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    if account.resetTokenExpiresAt <= os.time() then
        return reply(E.ERRS.LOGIN_PASSWORD_TOKEN_EXPIRED)
    end

    if (account.resetTokenAttempts or 0) >= 5 or not safeEquals(tostring(token), account.resetToken) then
        account.resetTokenAttempts = (account.resetTokenAttempts or 0) + 1
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    password = validPassword(password)
    if not password then
        return reply(E.ERRS.LOGIN_INVALID_PASSWORD)
    end

    account.passwordSalt = nil
    account.passwordHash = GetPasswordHash(password)
    account.resetToken = nil
    account.resetTokenExpiresAt = nil
    account.resetTokenAttempts = nil

    SEED.SaveAccount(account)
    AUTH.DestroyAccountSessions(account.id)

    reply(nil)
end)

SEED.OnNetCb('auth:linkDiscord', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local account = player and player:GetAccount()
    local discord = player and player:GetIdentifier('discord')

    if not player or not account then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    if not discord then
        return reply(E.ERRS.LOGIN_CANNOT_WITH)
    end

    account.discordId = discord:gsub('^discord:', '')
    bindIdentifier(account, discord)
    SEED.SaveAccount(account)

    reply(nil)
end)

SEED.OnNetCb('auth:setPermanentAccount', function(playerId, reply, password, mail, remember)
    local player = SEED.GetPlayer(playerId)
    local account = player and player:GetAccount()

    if not player or not account then
        return reply(E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
    end

    if not getRegisterLimiter():IsAllowed(('setPermanent:%d'):format(playerId)) then
        return reply(E.ERRS.GENERIC_UNKNOWN_ERROR)
    end

    if not account.isTemporary then
        return reply(E.ERRS.LOGIN_ACCOUNT_NOT_TEMPORARY)
    end

    password = validPassword(password)
    if not password then
        return reply(E.ERRS.LOGIN_INVALID_PASSWORD)
    end

    mail = validMail(mail)
    if not mail then
        return reply(E.ERRS.LOGIN_INVALID_MAIL)
    end

    local existing = select(1, SEED.GetAccountByMail(mail))
    if existing and existing.id ~= account.id then
        return reply(E.ERRS.LOGIN_MAIL_TAKEN)
    end

    account.passwordSalt = nil
    account.passwordHash = GetPasswordHash(password)
    account.mail = mail
    account.isTemporary = false

    local bonus = GlobalCFG.PermanentAccountShopTokensReward or 0

    if bonus > 0 then
        account.shopTokens = (account.shopTokens or 0) + bonus
        SEED.EmitClient('gm:data', player.source, 'account:shopTokens:updated', account.shopTokens)
    end

    SEED.SaveAccount(account)

    local token = AUTH.CreateSession(account, remember == true)
    player:SetSession('authToken', token)

    reply(nil, token, bonus)
end)

SEED.OnNet('auth:play', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local account = player:GetAccount()

    if not account then
        local token = player:GetSession('authToken')

        if type(token) == 'string' then
            account = AUTH.ValidateSession(token, player:GetIdentifier('license'))
        end

        if not account then
            account = AUTH.FindAccountForPlayer(player)

            if account then
                token = AUTH.CreateSession(account, true)
                player:SetSession('authToken', token)
                account.lastLoginAt = os.time()
                SEED.SaveAccount(account)
            end
        end

        if not account then
            return SEED.EmitClient('auth:play:error', player.source, E.ERRS.LOGIN_NO_ACCOUNT_FOUND)
        end

        AUTH.AttachAccount(player, account)
    end

    SEED.SendEarlyInfo(playerId)
    player:SendInitUser()
end)

SEED.OnNet('auth:logout', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or player:GetCharacter() then
        return
    end

    local token = player:GetSession('authToken')

    if token then
        AUTH.DestroySession(token)
    end

    if player:GetAccount() then
        AUTH.DestroyAccountSessions(player:GetAccount().id)
    end

    player:ClearSession('authToken')
    player:SetAccount(nil)
    AUTH.ShowLogin(player)
end)

exports('auth', AUTH)
