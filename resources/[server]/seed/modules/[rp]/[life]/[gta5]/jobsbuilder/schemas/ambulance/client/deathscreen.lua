--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')
local CFG = s:Get('cfg')

local ui = Modules.Get('ui')

local phone = Modules.Get('phone-gta5')

local lastPurgeEventEnabledState = nil
local distressSent = false
local downStateReconnectElapsedMs = nil
local deathScreenVisible = false
local respawnAllowed = false
local respawnConfirmOpen = false

local isDead = false

local function startDeathState()
    if isDead then
        return
    end

    isDead = true
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    if phone then
        phone.ToggleDisabled(true)
    end

    SEED.Emit('ambulanceDeathStarted')
end

local function endDeathState()
    if not isDead then
        return
    end

    isDead = false
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

    if phone then
        phone.ToggleDisabled(false)
    end

    SEED.Emit('ambulanceDeathEnded')
end

function s.IsPlayerDead()
    return isDead
end

local function sendDeathScreenInterfaceData(data)
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = 'deathScreen_setInterfaceData',
        interfaceId = 'deathScreen',
        data = data
    })
end

local function getClosestHospital(coords)
    while s.hospitals == nil do
        Wait(0)
    end

    local closestHospital, closestDistance = nil, -1

    for i = 1, #s.hospitals do
        local hospital = s.hospitals[i]
        local distance = #(hospital.outside - coords)

        if closestDistance == -1 or closestDistance > distance then
            closestHospital, closestDistance = hospital, distance
        end
    end

    return closestHospital, closestDistance
end

local function showDeathUI()
    if deathScreenVisible or not IsEntityDead(PlayerPedId()) then
        return
    end

    deathScreenVisible = true

    TriggerScreenblurFadeIn(0)

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
end

local function hideDeathUI()
    if not deathScreenVisible then
        return
    end

    deathScreenVisible = false
    respawnAllowed = false
    respawnConfirmOpen = false

    TriggerScreenblurFadeOut(0)

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    sendDeathScreenInterfaceData({
        visible = false,
        respawnConfirmOpen = false
    })

    if ui.vueUi then
        ui.vueUi:Unfocus()
    end
end

local startDeathTimer

local function manageRespawn()
    m:Thread(function()
        hideDeathUI()

        SEED.DoScreenFadeOut(800)
        while not SEED.IsScreenFadedOut() do
            Wait(100)
        end

        if lastPurgeEventEnabledState then
            m:TriggerServerCallback('ambulance:autoRespawnPurge', function()
                local playerPed = CPlayer().Ped

                FreezeEntityPosition(playerPed, true)
                GAME.RevivePlayer(nil, nil, s.E.REVIVE_SOURCES.PLAYER)
                FreezeEntityPosition(playerPed, false)
                SEED.DoScreenFadeIn(800)

                endDeathState()
            end)

            return
        end

        m:TriggerServerCallback('ambulance:removeItemsAfterRPDeath', function(respawnCoords, downMs)
            if respawnCoords == false then
                SEED.DoScreenFadeIn(800)

                downStateReconnectElapsedMs = downMs
                showDeathUI()
                startDeathTimer()
                return
            end

            local playerPed = CPlayer().Ped

            FreezeEntityPosition(playerPed, true)

            GAME.RevivePlayer(respawnCoords or SEED.DetermineSpawnCoords(nil), nil, s.E.REVIVE_SOURCES.PLAYER)

            FreezeEntityPosition(playerPed, false)
            SEED.DoScreenFadeIn(800)

            endDeathState()
        end)
    end)
end

local function checkDistressSignal()
    local lastDistressCoords = CPlayer().Coords

    m:Thread(function()
        while true do
            if not CPlayer().Dead then
                break
            end

            if #(lastDistressCoords - CPlayer().Coords) > 50 then
                m:EmitServer('ambulance:stopDistress')
                break
            end

            Wait(1000)
        end
    end)
end

local function sendDistressSignal()
    if distressSent or lastPurgeEventEnabledState then
        return
    end

    distressSent = true
    sendDeathScreenInterfaceData({ distressSent = true })

    m:TriggerServerCallback('ambulance:sendDistress', function(success)
        if not success then
            GAME.Notification(i18n('generic_error'))
            return
        end

        GAME.Notification(i18n('distress_signal_sent'))
    end, CPlayer().Coords)

    checkDistressSignal()
end

local function openRespawnConfirm()
    if respawnConfirmOpen then
        return
    end

    respawnConfirmOpen = true

    local playerInventory = CPlayer.GetCharacterInventory()
    local items = {}

    for i = 1, playerInventory.itemsCounter do
        local invItem = playerInventory.items[i]

        if invItem.category == 'weapon' and invItem.canRemove then
            items[#items + 1] = {
                label = invItem.label,
                amount = invItem.amount,
                isUnique = invItem.uniqueId ~= nil
            }
        end
    end

    sendDeathScreenInterfaceData({
        respawnConfirmOpen = true,
        respawnLoseItems = items
    })

    if ui.vueUi then
        ui.vueUi:Focus(true, false)
    end
end

local function closeRespawnConfirm()
    if not respawnConfirmOpen then
        return
    end

    respawnConfirmOpen = false

    sendDeathScreenInterfaceData({
        respawnConfirmOpen = false
    })

    if ui.vueUi then
        ui.vueUi:Unfocus()
    end
end

startDeathTimer = function()
    local timeBeforeAutoRespawn = not lastPurgeEventEnabledState and CFG.RespawnDelay or 0
    local timeBeforeAllowRespawn = not lastPurgeEventEnabledState and CFG.AllowRespawn or CFG.PurgeAllowRespawn

    respawnAllowed = false

    local elapsedMs = downStateReconnectElapsedMs or 0
    downStateReconnectElapsedMs = nil

    local startedTimer = GetGameTimer() - elapsedMs
    local timerCompleted = false

    local timeBeforeAction = timeBeforeAutoRespawn > 0 and timeBeforeAutoRespawn or timeBeforeAllowRespawn

    m:Thread(function()
        while not ui.vueUi do
            Wait(0)
        end

        if deathScreenVisible then
            local elapsed = GetGameTimer() - startedTimer

            sendDeathScreenInterfaceData({
                visible = true,
                remainingSeconds = math.max(0, math.floor((timeBeforeAction - elapsed) / 1000)),
                totalSeconds = math.floor(timeBeforeAction / 1000),
                respawnRemainingSeconds = math.max(0, math.floor((timeBeforeAllowRespawn - elapsed) / 1000)),
                memoryLossMinutes = CFG.MemoryLossMinutes or 30,
                distressSent = distressSent,
                distressAvailable = not lastPurgeEventEnabledState,
                respawnConfirmOpen = respawnConfirmOpen
            })
        end

        local useControl <const> = GAME.GetControl('context_primary')
        local secondaryControl <const> = GAME.GetControl('context_secondary')

        while CPlayer().Dead and deathScreenVisible do
            local usePressed <const>, secondaryPressed <const> = useControl:JustPressed({ dead = true }), secondaryControl:JustPressed({ dead = true })

            if usePressed and respawnAllowed and not respawnConfirmOpen then
                openRespawnConfirm()
            end

            if secondaryPressed and not respawnConfirmOpen then
                sendDistressSignal()
            end

            local diff = GetGameTimer() - startedTimer

            if diff >= timeBeforeAllowRespawn and not respawnAllowed then
                respawnAllowed = true
            end

            if not lastPurgeEventEnabledState and timeBeforeAutoRespawn > 0 and diff >= timeBeforeAutoRespawn then
                timerCompleted = true
                break
            end

            Wait(0)
        end

        if timerCompleted and not lastPurgeEventEnabledState then
            manageRespawn()
        end
    end)
end

local onRevive = nil
m:OnNet("ambulance:revive", function(reviveSource, networkId, cprOrigin)
    hideDeathUI()

    SEED.DoScreenFadeOut(800)
    while not SEED.IsScreenFadedOut() do
        Wait(100)
    end

    if reviveSource == s.E.REVIVE_SOURCES.STAFF or reviveSource == s.E.REVIVE_SOURCES.ILLEGAL_DOCTOR then
        GAME.RevivePlayer(nil, nil, reviveSource)
        SEED.DoScreenFadeIn(800)

        endDeathState()
        return
    end

    local medicPed = NetworkGetEntityFromNetworkId(networkId)
    onRevive = function()
        m:Thread(function()
            local playerPed = CPlayer().Ped
            local freeCprDicts = s.Cpr.RequestDicts()

            s.Cpr.HoldIntro(playerPed, cprOrigin)

            local timeout = GetGameTimer() + 15000
            while not s.Cpr.IsPlayingIntro(medicPed, "rescuer") and GetGameTimer() < timeout do
                Wait(0)
            end

            s.Cpr.Run({ patient = playerPed }, cprOrigin, 60000)

            freeCprDicts()
            ClearPedTasksImmediately(playerPed)
            endDeathState()
        end)
    end

    GAME.RevivePlayer(cprOrigin.xyz, cprOrigin.w, reviveSource)
    SEED.DoScreenFadeIn(800)
end)

m:OnNet("ambulance:nextCprAnim", function()
    s.Cpr.EndPump()
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        if onRevive ~= nil then
            onRevive()
            onRevive = nil
        end

        return
    end

    SEED.On("playerDied", function()
        lastPurgeEventEnabledState = GlobalState.PurgeEvent
        distressSent = false

        startDeathState()

        showDeathUI()
        startDeathTimer()

        if IsPedInAnyVehicle(PlayerPedId(), false) then
            ClearPedTasksImmediately(PlayerPedId())
        end

        ShakeGameplayCam('DEATH_FAIL_IN_EFFECT_SHAKE', 1.0)
    end)

    local GM_DATA = CPlayer.Get('GM')
    local markedAsDeadOnLoad = GM_DATA.character.markedAsDeadOnLoad
    if markedAsDeadOnLoad then
        local timeDownMs = GM_DATA.character.timeDownMs
        if timeDownMs ~= nil then
            downStateReconnectElapsedMs = timeDownMs
            SetEntityHealth(PlayerPedId(), 0)
        elseif CFG.AutoRespawnAfterReconnect then
            GAME.AdvancedNotification(i18nU('ambulance'), i18nU('message'), s:getMessageU('combatlog_message'), 'CHAR_CALL911', 1)
        else
            SetEntityHealth(PlayerPedId(), 0)
        end
    end
end)

SEED.On('playerSpawning', function(spawnInfo, firstSpawn)
    if not firstSpawn then
        return
    end

    local GM_DATA = CPlayer.Get('GM')
    local markedAsDeadOnLoad = GM_DATA.character.markedAsDeadOnLoad
    if not markedAsDeadOnLoad then
        return
    end

    if CFG.AutoRespawnAfterReconnect then
        if GM_DATA.character.timeDownMs ~= nil then
            return
        end
    end

    local hospital = getClosestHospital(spawnInfo.coords)
    if hospital then
        spawnInfo.coords = hospital.outside
    end
end)

if DEV then
    RegisterCommand('die', function()
        SetEntityHealth(CPlayer().Ped, 0)
    end, false)
end

local UiReceivers = {
    ['reviveGame_success'] = function(_, cb)
        m:EmitServerCb("ambulance:cprSuccess", function(errorCode)
            if errorCode then
                GAME.Notification({ s.Errors[errorCode] })
                return
            end

            s.Cpr.EndPump()
        end)

        cb({ success = true })
    end,
    ['deathScreen_respawn'] = function(_, cb)
        if not respawnConfirmOpen then
            cb({ success = false })
            return
        end

        closeRespawnConfirm()
        manageRespawn()
        cb({ success = true })
    end,
    ['deathScreen_cancelRespawn'] = function(_, cb)
        closeRespawnConfirm()
        cb({ success = true })
    end,
}

ui:On('ready', function()
    if not ui.vueUi then
        return
    end

    ui.vueUi:on('message', function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
