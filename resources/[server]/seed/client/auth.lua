--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

AUTH = {}

SEED.Global.LoginCamHandle = 0

local uiMode = nil

local preloginData = nil

local ui = nil

local function getVueUi()
    while not (ui and ui.IsReady() and ui.vueUi) do
        Wait(0)
        ui = Modules.Get('ui')
    end

    return ui.vueUi
end

local function sendToUi(action, data)
    getVueUi():SendMessage({ action = 'auth_' .. action, data = data })
end

local function openUi(mode)
    uiMode = mode

    local vueUi = getVueUi()
    vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'auth', data = { visible = true } })
    vueUi:Focus(true, false, 'auth')
end

local function closeUi()
    uiMode = nil

    local vueUi = getVueUi()
    vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'auth', data = { visible = false } })
    vueUi:Unfocus('auth')
end

local function handleAuthError(err, hasUi)
    if not err then
        return false
    end

    if err == E.ERRS.SHOULD_RETYPE_MAIL then
        sendToUi('openEditMailModal')
        return
    end

    local errMsg = nil

    if type(err) == 'string' then
        errMsg = err
    else
        if err == E.ERRS.NO_GAME_IDENTIFIER then
            errMsg = i18n('err_no_game_identifier', PRODUCT_NAME)
        elseif err == E.ERRS.PLAYER_ALREADY_EXISTS then
            errMsg = i18n('err_player_already_exists')
        elseif err == E.ERRS.LOGIN_USERNAME_TAKEN then
            errMsg = i18n('err_login_username_taken')
        elseif err == E.ERRS.LOGIN_MAIL_TAKEN then
            errMsg = i18n('err_login_mail_taken')
        elseif err == E.ERRS.LOGIN_ONE_ACCOUNT_PER_GAME then
            errMsg = i18n('err_login_one_account_per_game')
        elseif err == E.ERRS.LOGIN_NO_ACCOUNT_FOUND then
            errMsg = i18n('err_login_no_account_found')
        elseif err == E.ERRS.LOGIN_NO_MAIL_ON_ACCOUNT then
            errMsg = i18n('err_login_no_mail')
        elseif err == E.ERRS.LOGIN_CANNOT_WITH then
            errMsg = i18n('err_login_cannot_with')
        elseif err == E.ERRS.LOGIN_PASSWORD_TOKEN_EXPIRED then
            errMsg = i18n('err_login_password_token_expired')
        elseif err == E.ERRS.LOGIN_ACCOUNT_NOT_TEMPORARY then
            errMsg = i18n('err_login_account_not_temp')
        end
    end

    local finalMsg = errMsg or i18n('generic_error')

    if hasUi then
        sendToUi('alert', { alertIcon = "error", alertTitle = "Oops...", alertText = finalMsg })

        return true
    end

    GAME.Notification(finalMsg)

    return true
end

local function notifySuccess(msg)
    GAME.Notification(msg)
    sendToUi('notify', { text = msg })
end

local function cacheLoginSessionToken(token)
    IO.Debug('Cache login session token', token)
    SetResourceKvp(SEED.GetLoginSessionTokenKey(), token)
end

local function onLoginUiMessage(data, cb)
    local action = data.action

    if action == "auth_login" then
        SEED.TriggerServerCallback('auth:login', function(err, newPreloginData, token)
            if handleAuthError(err, true) then
                return
            end

            if token then
                cacheLoginSessionToken(token)
            end

            preloginData = newPreloginData
            sendToUi('setAdditionalInfos', newPreloginData)
        end, data.username, data.password, data.remember)
    elseif action == 'auth_loginWith' then
        SEED.TriggerServerCallback('auth:loginWith', function(err, newPreloginData, token)
            if err == E.ERRS.LOGIN_NO_ACCOUNT_FOUND then
                sendToUi('registerAccountWith', { method = data.method, username = newPreloginData.preferredAccountUsername })
                return
            end

            if handleAuthError(err, true) then
                return
            end

            if token then
                cacheLoginSessionToken(token)
            end

            preloginData = newPreloginData
            sendToUi('setAdditionalInfos', newPreloginData)
        end, data.method)
    elseif action == 'auth_recover' then
        SEED.TriggerServerCallback('auth:recover', function(err, newPreloginData, token)
            if handleAuthError(err, true) then
                return
            end

            if token then
                cacheLoginSessionToken(token)
            end

            preloginData = newPreloginData
            sendToUi('setAdditionalInfos', newPreloginData)
        end, data.firstname, data.lastname)
    elseif action == 'auth_register' then
        SEED.TriggerServerCallback('auth:register', function(err, newPreloginData, token)
            if handleAuthError(err, true) then
                return
            end

            if token then
                cacheLoginSessionToken(token)
            end

            preloginData = newPreloginData
            sendToUi('setAdditionalInfos', newPreloginData)
        end, data.username, data.password, data.mail, data.remember)
    elseif action == 'auth_registerWith' then
        SEED.TriggerServerCallback('auth:registerWith', function(err, newPreloginData, token)
            if handleAuthError(err, true) then
                return
            end

            if token then
                cacheLoginSessionToken(token)
            end

            preloginData = newPreloginData
            sendToUi('setAdditionalInfos', newPreloginData)
        end, data.method, data.username)
    elseif action == 'auth_editName' then
        if data.nickname == preloginData?.lastAccount?.nickname then
            return
        end

        SEED.TriggerServerCallback('auth:editNickname', function(err)
            if handleAuthError(err, true) then
                return
            end

            notifySuccess(i18n('core_auth_nickname_changed', RAGE_Color('Green')))

            if preloginData?.lastAccount then
                preloginData.lastAccount.nickname = data.nickname
            end

            sendToUi('setAdditionalInfos', {
                lastAccount = {
                    nickname = data.nickname
                }
            })
        end, data.nickname)
    elseif action == 'auth_editMail' then
        SEED.TriggerServerCallback('auth:editMail', function(err)
            if handleAuthError(err, true) then
                return
            end

            notifySuccess(i18n('core_auth_mail_changed', RAGE_Color('Green')))
        end, data.mail)
    elseif action == 'auth_askPasswordReset' then
        SEED.TriggerServerCallback('auth:askPasswordReset', function(err)
            if handleAuthError(err, true) then
                return
            end

            sendToUi('passwordResetSubmitUsername', { username = data.username })
        end, data.username)
    elseif action == 'auth_isPasswordResetTokenValid' then
        SEED.TriggerServerCallback('auth:isPasswordResetTokenValid', function(err)
            if handleAuthError(err, true) then
                return
            end

            sendToUi('passwordResetSubmitToken', { username = data.username, token = data.token })
        end, data.username, data.token)
    elseif action == 'auth_passwordReset' then
        SEED.TriggerServerCallback('auth:passwordReset', function(err)
            if handleAuthError(err, true) then
                return
            end

            notifySuccess(i18n('core_auth_password_changed', RAGE_Color('Green')))
            sendToUi('goToIndex')
        end, data.username, data.token, data.password)
    elseif action == 'auth_linkDiscord' then
        SEED.TriggerServerCallback('auth:linkDiscord', function(err)
            if handleAuthError(err, true) then
                return
            end

            notifySuccess(i18n('core_auth_discord_linked', RAGE_Color('Green')))
        end)
    elseif action == 'auth_play' then
        SEED.EmitServer('auth:play')
    elseif action == 'auth_logout' then
        DeleteResourceKvp(SEED.GetLoginSessionTokenKey())
        SEED.EmitServer('auth:logout')
    end

    cb('ok')
end

local function onPermanentUiMessage(data, cb)
    local action = data.action

    if action == 'auth_register' then
        SEED.TriggerServerCallback('auth:setPermanentAccount', function(err, token, bonus)
            if handleAuthError(err, true) then
                return
            end

            closeUi()

            if token then
                cacheLoginSessionToken(token)
            end

            if not bonus or bonus <= 0 then
                GAME.Notification(i18n('core_auth_permanent_account_no_bonus'))

                return
            end

            local msg = i18n('core_auth_permanent_account',
                SEED.LocalizeShopToken(bonus),
                SEED.GetLocalizedShopTokenName()
            )

            GAME.Notification(msg)
        end, data.password, data.mail, data.remember)
    elseif action == 'auth_cancelPermanentAccount' then
        closeUi()
    end

    cb()
end

CreateThread(function()
    getVueUi():on('message', function(data, cb)
        local action = data.action

        if type(action) ~= 'string' or not action:find('^auth_') then
            return
        end

        if uiMode == 'login' then
            onLoginUiMessage(data, cb)
        elseif uiMode == 'permanent' then
            onPermanentUiMessage(data, cb)
        else
            cb('ok')
        end
    end)
end)

SEED.OnNet("auth:showUi", function(newPreloginData, accountsRecovery)
    local cfgLoginCamInfos = SEED.GetCurrentMapInfo().LoginCamInfos
    local cfgLoginCamInfo = cfgLoginCamInfos[math.random(1, #cfgLoginCamInfos)]

    DisplayRadar(false)

    local camCoords = cfgLoginCamInfo.coords
    SetFocusPosAndVel(camCoords.x, camCoords.y, camCoords.z, 0.0, 0.0, 0.0)

    GAME.RequestCollisionAtCoords(camCoords, 100.0)

    local camRot = cfgLoginCamInfo.rotation
    SEED.Global.LoginCamHandle = GAME.CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', camCoords, camRot, 90.0, true, 2)
    RenderScriptCams(true, false, 0, false, false, 0)

    GAME.LoadingPromptHide()
    DoScreenFadeIn(1000)
    Wait(1000)

    if uiMode == 'login' then
        return
    end

    preloginData = newPreloginData

    sendToUi('reset')
    sendToUi('setAdditionalInfos', {
        serverName = SERVER_NAME,
        accountsRecovery = accountsRecovery == true,
        lastAccount = preloginData?.lastAccount,
        onlinePlayers = preloginData?.onlinePlayers,
        maxPlayers = preloginData?.maxPlayers
    })

    openUi('login')
end)

SEED.OnNet('auth:play:error', function(err)
    handleAuthError(err, uiMode == 'login')
end)

function AUTH.DestroyUi()
    if uiMode ~= 'login' then
        return
    end

    closeUi()
end

SEED.On('auth:openRegisterUi', function()
    if not CPlayer.AccountIsTemporary() then return end

    if uiMode == 'permanent' then
        return
    end

    sendToUi('reset')
    sendToUi('createPermanentAccount', { username = CPlayer.AccountGetUsername(), mail = CPlayer.AccountGetMail() })

    openUi('permanent')
end)
