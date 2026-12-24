--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")
local CFG = m:CFG()

local guardian = Modules.Get('guardian')

local environment = Modules.Get('environment')

local rageMenu = Modules.Get('rage-menu')

local emotes = Modules.Get('emotes-gta5')

local REMOTE_ATTACHMENT_TIMEOUT <const> = 5 * 1000

local EVENTS <const> = {
    TAKE_HOSTAGE = "interaction:takeHostage",
    RELEASE_HOSTAGE = "interaction:releaseHostage",
    KILL_HOSTAGE = "interaction:killHostage"
}

local hostagePairId = nil

local function transmitToServer(event, targetServerId)
    local p = promise.new()

    m:TriggerServerCallback(event, function(err)
        p:resolve(err)
    end, targetServerId)

    local err = Citizen.Await(p)

    if err then
        local errorLabel = m.ERRORS[err]

        if errorLabel then
            GAME.Notification(errorLabel)
        end

        return false
    end

    return true
end

local function disableHostageHolderKeys(playerPed)
    DisableControlAction(0, 21, true)
    DisableControlAction(0, 22, true)
    DisableControlAction(0, 23, true)
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    GAME.GetControl('context_secondary'):DisableGameActionThisFrame()
    DisableControlAction(0, 58, true)
    DisablePlayerFiring(playerPed, true)
end

local function killHostage()
    local PlayerPed = CPlayer().Ped

    if GetAmmoInPedWeapon(PlayerPed, CPlayer().Weapon) <= 0 then
        GAME.Notification(i18n("peds_hostage_no_ammo"))
        return false
    end

    if not transmitToServer(EVENTS.KILL_HOSTAGE, hostagePairId) then return false end

    m.PlayAnim(PlayerPed, 'anim@gangops@hostage@', 'perp_fail', 8.0, -8.0, 0.2, 168)

    SetPedShootsAtCoord(PlayerPed, 0.0, 0.0, 0.0, false)

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, nil)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    hostagePairId = nil

    return true
end

local function releaseHostage(sendEvent)
    local PlayerPed = CPlayer().Ped

    if sendEvent then
        if not transmitToServer(EVENTS.RELEASE_HOSTAGE, hostagePairId) then return false end
    end

    if not CPlayer().Dead then
        m.PlayAnim(PlayerPed, 'anim@gangops@hostage@', 'shove_var_a', 8.0, -8.0, 2000, 120)
        Wait(400)
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, nil)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    hostagePairId = nil

    return true
end

local function startHostageHolderKeyThread(playerPed)
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18n("release"), 'context_secondary')
    instructionalButtonsMgr:Add(i18n("kill"), 74)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    local releaseControl <const> = GAME.GetControl('context_secondary')

    m:Thread(function()
        while hostagePairId do
            disableHostageHolderKeys(playerPed)

            if releaseControl:JustPressed() then
                if releaseHostage(true) then break end
            end

            if IsControlJustReleased(0, 74) or IsDisabledControlJustPressed(0, 74) then
                if killHostage() then break end
            end

            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)
end

function m.TakeHostage(targetEntity)
    if hostagePairId or targetEntity == CPlayer().Ped then
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations) then
        GAME.Notification(i18n("peds_action_busy"))
        return
    end

    if environment.IsInSafezone() then
        GAME.Notification(i18n("peds_hostage_safezone"))
        return
    end

    if not m.ChecksBeforeAction(targetEntity) then
        return
    end

    if not m.IsHostageAllowedWeapon(CPlayer().Weapon) then
        GAME.Notification(i18n("peds_hostage_need_pistol"))
        return
    end

    local targetPlayer = NetworkGetPlayerIndexFromPed(targetEntity)

    if IsPlayerDead(targetPlayer) then
        GAME.Notification(i18n("peds_hostage_target_invalid"))
        return
    end

    local targetServerId = GetPlayerServerId(targetPlayer)

    if not transmitToServer(EVENTS.TAKE_HOSTAGE, targetServerId) then return end

    if guardian and guardian.AllowRemoteAttachment then
        CreateThread(function()
            local deadTime = GetGameTimer() + REMOTE_ATTACHMENT_TIMEOUT
            while GetEntityAttachedTo(targetEntity) ~= CPlayer().Ped  do
                if GetGameTimer() > deadTime then
                    return
                end

                guardian.AllowRemoteAttachment()
                Wait(0)
            end
        end)
    end

    local PlayerPed = CPlayer().Ped
    ClearPedSecondaryTask(PlayerPed)
    DetachEntity(PlayerPed, true, false)

    hostagePairId = targetServerId

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, true)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)
    m.PlayAnim(PlayerPed,"anim@gangops@hostage@", "perp_idle", 8.0, -8.0, -1, 49, true)

    startHostageHolderKeyThread(PlayerPed)
end

m:OnNet("interaction:forceReleaseHostage", function()
    releaseHostage(false)
end)

local function disableHostageKeys()
    DisableControlAction(0, 21, true)
    DisableControlAction(0, 22, true)
    DisableControlAction(0, 23, true)
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 36, true)
    GAME.GetControl('context_secondary'):DisableGameActionThisFrame()
    DisableControlAction(0, 58, true)
    DisableControlAction(0, 263, true)
    DisableControlAction(0, 264, true)
    DisableControlAction(0, 257, true)
    DisableControlAction(0, 140, true)
    DisableControlAction(0, 141, true)
    DisableControlAction(0, 142, true)
    DisableControlAction(0, 143, true)
    DisableControlAction(0, 75, true)
    DisableControlAction(0, 22, true)
    DisableControlAction(0, 32, true)
    DisableControlAction(0, 268, true)
    DisableControlAction(0, 33, true)
    DisableControlAction(0, 269, true)
    DisableControlAction(0, 34, true)
    DisableControlAction(0, 270, true)
    DisableControlAction(0, 35, true)
    DisableControlAction(0, 271, true)
end

local function startHostageKeyThread()
    m:ThreadNow(function()
        while hostagePairId do
            disableHostageKeys()
            Wait(0)
        end
    end)
end

m:OnNet("interaction:getKilledHostage", function()
    local PlayerPed = CPlayer().Ped

    SetEntityHealth(PlayerPed, 0)
    DetachEntity(PlayerPed, true, false)
    m.PlayAnim(PlayerPed, 'anim@gangops@hostage@', 'victim_fail', 8.0, -8.0, 0.2, 168)

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, nil)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    hostagePairId = nil
end)

m:OnNet("interaction:getReleasedHostage", function()
    local PlayerPed = CPlayer().Ped

    DetachEntity(PlayerPed, true, false)

    if not CPlayer().Dead then
        m.PlayAnim(PlayerPed,'reaction@shove', 'shoved_back', 8.0, -8.0, -1, 120)
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, nil)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    hostagePairId = nil
end)

m:OnNet("interaction:getTakenInHostage", function(holderPlayerSId)
    local holderPlayer = GetPlayerFromServerId(holderPlayerSId)
    if holderPlayer == CPlayer().ID or holderPlayer <= 0 then return end

    local holderPed = GetPlayerPed(holderPlayer)
    if not IsPedOnFoot(holderPed) then return end

    hostagePairId = holderPlayerSId

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, true)
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    if emotes then
        emotes.CancelEmote()
    end

    local PlayerPed = CPlayer().Ped
    m.PlayAnim(PlayerPed, 'anim@gangops@hostage@', 'victim_idle', 8.0, -8.0, -1, 49)
    AttachEntityToEntity(PlayerPed, holderPed, 0, -0.24, 0.11, 0.0, 0.5, 0.5, 0.0, false, false, false, false, 2, false)

    startHostageKeyThread()
end)
