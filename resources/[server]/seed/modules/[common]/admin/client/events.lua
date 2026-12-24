--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("admin")

local rageMenu = Modules.Get('rage-menu')

local surgeon = Modules.Get('surgeon-gta5')

local vehicleMod = Modules.Get('vehicle')

function m.ToggleNoclip(active)
    local playerPed = CPlayer().Ped
    if GAME.IsClosestPlayerPedAttachedToPed(playerPed) or GAME.IsPedAttachedToAnyPlayerPed(playerPed) then
        GAME.Notification(i18n("admin_noclip_attached"))
        return
    end

    if active == nil then
        active = not m.noclipActive
    end

    if active == m.noclipActive then
        return
    end

    m.noclipActive = active
    m:Emit('noclipToggling', m.noclipActive)

    if m.noclipActive then
        m.InitNoclipThread()
    else
    end
end

function m.IsNoclipActive()
    return m.noclipActive
end

function m.ToggleInvincibility(flag)
    if not CPlayer.HasPermission('invincibility') then
        GAME.Notification(i18n("admin_no_permission_for_this"))
        return
    end

    m.invincibilityActive = flag ~= nil and flag or not m.invincibilityActive

    if m.invincibilityActive then
        m.InitInvincibilityThread()
        GAME.Notification(i18n('invincibility_on'))
    else
        GAME.Notification(i18n('invincibility_off'))
    end

    m.invicibilityBtn:SetChecked(m.invincibilityActive)
end

function m.ToggleInvisibility(flag)
    if not CPlayer.HasPermission('invisibility') then
        GAME.Notification(i18n("admin_no_permission_for_this"))
        return
    end

    m.invisibilityActive = flag ~= nil and flag or not m.invisibilityActive

    if m.invisibilityActive then
        m.InitInvisibilityThread()
        GAME.Notification(i18n('invisibility_on'))
    else
        GAME.Notification(i18n('invisibility_off'))
    end

    m.invisibilityBtn:SetChecked(m.invisibilityActive)
end

function m.ToggleIds()
    m.idActive = not m.idActive

    if not m.idActive then
        local activeTags <const> = m.activeTags

        for i = 1, #activeTags do
            local tag <const> = activeTags[i]

            if IsMpGamerTagActive(tag.handle) then
                RemoveMpGamerTag(tag.handle)
            end
        end

        m.activeTags = {}
        table.wipe(m.activeTagsMutex)
    end
end

function m.TeleportToWaypoint()
    if not IsWaypointActive() then
        GAME.Notification(i18n("admin_teleport_no_waypoint"))
        return
    end

    local waypointCoords = IS_GTA5 and GetBlipInfoIdCoord(GetFirstBlipInfoId(8)) or GetWaypointCoords()

    SEED.DoScreenFadeOut(250)
    Wait(250)

    SetFocusPosAndVel(waypointCoords.x, waypointCoords.y, waypointCoords.z, 0.0, 0.0, 0.0)
    GAME.Teleport(CPlayer().Ped, waypointCoords.xy, { withVehicle = true, findGround = true })
    ClearFocus()

    SEED.DoScreenFadeIn(500)
    GAME.Notification(i18n("admin_teleported_to_waypoint"))
end

function m.SetPlayerFreezeState(freeze)
    m.freezeActive = freeze

    if freeze then
        m.InitFreezeThread()
    else
        SEED.FreezePlayer(false, false)
    end
end

m.isInSpectate = false
local coordsBeforeSpectate = nil

local spectateInstructionalButtonsMgr = nil

local function setupSpectateInstructionalButtons(isAutoSpectate)
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18n("admin_stop_spectate"), m.StopSpectateControl)

    if isAutoSpectate then
        instructionalButtonsMgr:Add(i18n("ignore"), m.AutoSpectateIgnoreControl)
        instructionalButtonsMgr:Add(i18n("validate"), m.AutoSpectateValidateControl)
        instructionalButtonsMgr:Add(i18n("admin_open_player_menu"), m.OpenPlayerMenuControl)
    end

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    return instructionalButtonsMgr
end

local function applyPlayerSpectateOverrides(playerPed, toggled)
    local PlayerId = CPlayer().ID

    FreezeEntityPosition(playerPed, toggled)
    SetEntityInvincible(playerPed, toggled)
    SetEntityCollision(playerPed, not toggled, false)

    SetEntityVisible(playerPed, not toggled, false)

    SetEveryoneIgnorePlayer(PlayerId, toggled)
    if IS_GTA5 then
        SetPoliceIgnorePlayer(PlayerId, toggled)
    end
end

local SPECTATE_ERRORS <const> = {
    [0x1] = i18n("player_not_connected"),
    [0x2] = i18n("admin_spectate_err_self"),
    [0x3] = i18n("admin_spectate_err_spectating"),
    [0x4] = i18n("admin_spectate_err_instance"),
    [0x5] = i18n("admin_spectate_err_permission")
}

local function spectateErrorNotification(errCode)
    local msg = i18n("admin_spectate_failed")

    local spectateErrorMsg = SPECTATE_ERRORS[errCode]
    if spectateErrorMsg then
        msg = ('%s : %s'):format(msg, spectateErrorMsg)
    end

    GAME.Notification(msg)
end

local function autoSpectateAction(action)
    m:TriggerServerCallback('autoSpectateAction', function(errorCode, playerSrc, playerCoords)
        if errorCode then
            GAME.Notification(m.AutoSpectateErrors[errorCode])
            return
        end

        GAME.Notification(action == m.AutoSpectateActions.IGNORE and i18n("admin_player_ignored") or i18n("admin_player_validated"))
        m.StopSpectate(true, true)
        m.SpectatePlayer(playerSrc, playerCoords, true)
    end, action)
end

local function initSpectateThread(targetServerId, hintCoords, isAutoSpectate, foundPlayerCb)
    local hasFoundPlayer = foundPlayerCb == nil

    local targetCoordsOffset = vec3(0.0, 0.0, 50.0)

    local approximateCoords = hintCoords
    local isWaitingApproximateCoords = false
    local lastApproximateCoordsAt = approximateCoords and GetGameTimer() or 0

    m:ThreadNow(function()
        while m.isInSpectate do
            local PlayerPed = CPlayer().Ped

            applyPlayerSpectateOverrides(PlayerPed, true)

            local targetId = GetPlayerFromServerId(targetServerId)
            local targetPed = targetId > -1 and GetPlayerPed(targetId) or 0

            vehicleMod.SpectateVehicleHudTick(targetPed > 0 and targetPed or nil)

            if targetId > -1 then
                if targetPed > 0 then
                    local targetCoords = GetEntityCoords(targetPed) + targetCoordsOffset
                    SetEntityCoordsNoOffset(PlayerPed, targetCoords.x, targetCoords.y, targetCoords.z)
                    NetworkSetInSpectatorMode(true, targetPed)

                    if not hasFoundPlayer then
                        hasFoundPlayer = true
                        foundPlayerCb()
                    end
                end
            else
                if not isWaitingApproximateCoords and GetGameTimer() - lastApproximateCoordsAt > 5000 then
                    isWaitingApproximateCoords = true

                    m:TriggerServerCallback("requestSpectatePlayerCoords", function(errCode, _coords)
                        if errCode then
                            spectateErrorNotification(errCode)
                            m.StopSpectate(true)
                            return
                        end

                        approximateCoords = _coords
                        lastApproximateCoordsAt = GetGameTimer()

                        isWaitingApproximateCoords = false
                    end, targetServerId)
                end

                if approximateCoords then
                    local targetCoords = approximateCoords + targetCoordsOffset
                    SetEntityCoordsNoOffset(PlayerPed, targetCoords.x, targetCoords.y, targetCoords.z)
                end
            end

            spectateInstructionalButtonsMgr:Draw()

            DisableControlAction(0, m.StopSpectateControl, true)
            if IsDisabledControlJustReleased(0, m.StopSpectateControl) then
                m:EmitServer("stopSpectate")
            end

            if isAutoSpectate then
                DisableControlAction(0, m.AutoSpectateIgnoreControl, true)
                if IsDisabledControlJustReleased(0, m.AutoSpectateIgnoreControl) then
                    autoSpectateAction(m.AutoSpectateActions.IGNORE)
                end

                DisableControlAction(0, m.AutoSpectateValidateControl, true)
                if IsDisabledControlJustReleased(0, m.AutoSpectateValidateControl) then
                    autoSpectateAction(m.AutoSpectateActions.VALIDATE)
                end

                DisableControlAction(0, m.OpenPlayerMenuControl, true)
                if IsDisabledControlJustReleased(0, m.OpenPlayerMenuControl) then
                    m.OpenPlayerAdminMenu(targetId)
                end
            end

            Wait(0)
        end

        vehicleMod.SpectateVehicleHudTick(nil)
        applyPlayerSpectateOverrides(CPlayer().Ped, false)
    end)
end

function m.SpectatePlayer(targetServerId, hintCoords, isAutoSpectate)
    if m.isInSpectate then
        return
    end
    m.isInSpectate = true

    SEED.DoScreenFadeOut(250)
    while not SEED.IsScreenFadedOut() do
        Wait(0)
    end

    coordsBeforeSpectate = CPlayer().Coords

    spectateInstructionalButtonsMgr = setupSpectateInstructionalButtons(isAutoSpectate)
    initSpectateThread(targetServerId, hintCoords, isAutoSpectate, function()
        SEED.DoScreenFadeIn(250)
        while not SEED.IsScreenFadedIn() do
            Wait(0)
        end

        GAME.Notification(i18n("admin_spectate_on"))
    end)
end

function m.StopSpectate(dontNotify, ignoreFadeIn)
    if not m.isInSpectate then
        return
    end

    m.isInSpectate = false
    NetworkSetInSpectatorMode(false, CPlayer().Ped)

    SEED.DoScreenFadeOut(250)
    while not SEED.IsScreenFadedOut() do
        Wait(0)
    end


    if spectateInstructionalButtonsMgr then
        spectateInstructionalButtonsMgr:Destroy()
        spectateInstructionalButtonsMgr = nil
    end

    GAME.Teleport(CPlayer().Ped, coordsBeforeSpectate, { noOffset = true })
    coordsBeforeSpectate = nil

    if not ignoreFadeIn then
        SEED.DoScreenFadeIn(250)
        while not SEED.IsScreenFadedIn() do
            Wait(0)
        end
    end

    if not dontNotify then
        GAME.Notification(i18n("admin_spectate_off"))
    end
end

m:OnNet("spectatePlayer", m.SpectatePlayer)
m:OnNet('spectatePlayerError', spectateErrorNotification)

m:OnNet("stopSpectate", m.StopSpectate)

m:OnNet("invincibilityToggle", m.ToggleInvincibility)

m:OnNet("noclipToggle", m.ToggleNoclip)

m:OnNet("setPlayerFreezeState", m.SetPlayerFreezeState)

m:OnNet("openSurgeonToPlayer", function()
    surgeon.OpenSurgeon(nil, true)
end)

m:OnNet("idToggle", m.ToggleIds)

m:OnNet('teleportToMarker', m.TeleportToWaypoint)
