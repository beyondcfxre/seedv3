--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")

local guardian = Modules.Get('guardian')

local emotes = Modules.Get('emotes-gta5')

local rageMenu = Modules.Get('rage-menu')

local REMOTE_ATTACHMENT_TIMEOUT <const> = 5 * 1000

local holdPairId = nil

local function stopPiggyback(fromServer)
    if not fromServer then
        m:EmitServer("interaction:stopPiggyback", holdPairId)
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, nil)
    holdPairId = nil

    local playerPed = CPlayer().Ped
    m.StopAnim(playerPed)
    DetachEntity(playerPed, true, false)
end

local function disableKeys(holdPairPlayerId)
    DisableControlAction(0, 21, true)
    DisableControlAction(0, 22, true)
    if not IsPlayerDead(holdPairPlayerId) then
        DisableControlAction(0, 23, true)
    end

    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)

    DisableControlAction(0, 44, true)
    DisableControlAction(0, 45, true)
    DisableControlAction(0, 73, true)
    DisableControlAction(0, 140, true)
    DisableControlAction(0, 141, true)
    DisableControlAction(0, 142, true)
    DisableControlAction(0, 143, true)
    DisableControlAction(0, 144, true)
    DisableControlAction(0, 145, true)
    DisableControlAction(0, 243, true)
    DisableControlAction(0, 257, true)
    DisableControlAction(0, 263, true)
    DisableControlAction(0, 264, true)
end

local function startStopKeyThread(isVictim)
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(isVictim and i18n("peds_carry_stop_being_carried") or i18n("peds_carry_stop"), 22)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    m:ThreadNow(function()
        local holdPairPlayerId = GetPlayerFromServerId(holdPairId)
        while holdPairId do
            if (isVictim and CPlayer().Dead) then
                goto continue
            end

            disableKeys(holdPairPlayerId)

            if IsControlJustReleased(0, 22) or IsDisabledControlJustPressed(0, 22) then
                stopPiggyback()
                break
            end

            instructionalButtonsMgr:Draw()

            :: continue ::
            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)
end

function m.CanHandleSomeone()
    return holdPairId == nil
end

function m.HandleSomeone(entity)
    if holdPairId or entity == CPlayer().Ped then
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations) then
        GAME.Notification(i18n("peds_action_busy"))
        return
    end

    if not m.ChecksBeforeAction(entity) then
        return
    end

    if CPlayer.InVehicle then
        GAME.Notification(i18n("peds_carry_self_in_vehicle"))
        return
    end

    if GetVehiclePedIsIn(entity, false) ~= 0 then
        GAME.Notification(i18n("peds_carry_target_in_vehicle"))
        return
    end

    local targetCoords = GetEntityCoords(entity)
    local distance = #(CPlayer().Coords - targetCoords)
    if distance > 3.0 then
        GAME.Notification(i18n("peds_carry_too_far"))
        return
    end

    if CHECK_SERVER_ID("hurricane") and IsEntityDead(entity) then
        GAME.Notification(i18n("peds_carry_dead"))
        return
    end

    local targetPlayer = NetworkGetPlayerIndexFromPed(entity)
    local targetServerId = GetPlayerServerId(targetPlayer)

    local p = promise.new()
    m:TriggerServerCallback('interaction:startPiggyback', function(err)
        p:resolve(err)
    end, targetServerId, emotes.GetLastCarryAnim(targetServerId))
    local err = Citizen.Await(p)

    if err then
        local errorLabel = m.ERRORS[err]
        if errorLabel then
            GAME.Notification(errorLabel)
        end
    end
end

m:OnNet("interaction:startPiggyback", function(targetServerId, emoteId)
    if guardian and guardian.AllowRemoteAttachment then
        CreateThread(function()
            local playerId = GetPlayerFromServerId(targetServerId)
            if playerId == -1 then return end

            local entity = GetPlayerPed(playerId)
            if not DoesEntityExist(entity) then return end

            local deadTime = GetGameTimer() + REMOTE_ATTACHMENT_TIMEOUT
            while GetEntityAttachedTo(entity) ~= CPlayer().Ped  do
                if GetGameTimer() > deadTime then
                    return
                end

                guardian.AllowRemoteAttachment()
                Wait(0)
            end
        end)
    end

    local sharedEmoteCfg = emotes.GetSharedEmote(emoteId)
    local sharedEmoteAnimDict = sharedEmoteCfg[1]
    local sharedEmoteAnimName = sharedEmoteCfg[2]

    IO.Debug("Playing shared emote : %s", sharedEmoteAnimName)
    holdPairId = targetServerId

    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, true)
    local animFlags = emotes.GetEmoteAnimFlags(sharedEmoteCfg.options)
    m.PlayAnim(CPlayer().Ped, sharedEmoteAnimDict, sharedEmoteAnimName, 8.0, -8.0, -1, animFlags, true)

    startStopKeyThread(false)
end)

m:OnNet("interaction:requestPiggyback", function(requesterServerId)
    PlaySound(-1, "NAV", "HUD_AMMO_SHOP_SOUNDSET", false, 0, true)

    GAME.ChoiceNotification(nil, i18n("interaction"), i18n("peds_carry_request"), nil, nil, function()
        m:EmitServer("interaction:acceptPiggyback", requesterServerId)
    end, function()
        m:EmitServer("interaction:declinePiggyback", requesterServerId)
    end)
end)

m:OnNet("interaction:applyPiggybackStop", function()
    stopPiggyback(true)
end)

m:OnNet("interaction:piggybackError", function(err)
    GAME.Notification(m.ERRORS[err])
end)

m:OnNet("interaction:getPiggybacked", function(holderServerId, emoteId)
    local holderPlayer = GetPlayerFromServerId(holderServerId)
    if holderPlayer == CPlayer().ID or holderPlayer <= 0 then
        return
    end

    local holderPlayerPed = GetPlayerPed(holderPlayer)
    if not IsPedOnFoot(holderPlayerPed) or not IsEntityVisible(holderPlayerPed) then
        return
    end

    holdPairId = holderServerId

    local piggybackEmote = emotes.GetSharedEmote(emoteId)
    local piggybackEmoteAnimDict = piggybackEmote[1]
    local piggybackEmoteAnimName = piggybackEmote[2]

    local secondaryPiggybackEmoteId = piggybackEmote[4]
    local secondaryPiggybackEmote = emotes.GetEmote(secondaryPiggybackEmoteId)

    local otherAnimTimeout = GetGameTimer() + 1000
    while not IsEntityPlayingAnim(holderPlayerPed, piggybackEmoteAnimDict, piggybackEmoteAnimName, 3) do
        Wait(0)

        if GetGameTimer() > otherAnimTimeout then
            holdPairId = nil
            return
        end
    end

    if holdPairId == nil then
        IO.Debug('Cancel piggy back animation as other player cancelled')
        return
    end

    print(('Porté par ID : %u'):format(holderServerId))
    CPlayer.SetFlag(E.PlayerFlags.BlockAttachedAnimations, true)

    local playerPed = CPlayer().Ped
    local secondaryPiggybackEmoteAnimDict = secondaryPiggybackEmote[1]
    local secondaryPiggybackEmoteAnimName = secondaryPiggybackEmote[2]

    local secondaryPiggybackEmoteOptions = secondaryPiggybackEmote.options

    local animFlags = emotes.GetEmoteAnimFlags(secondaryPiggybackEmoteOptions)
    m.PlayAnim(playerPed, secondaryPiggybackEmoteAnimDict, secondaryPiggybackEmoteAnimName, 8.0, -8.0, -1, animFlags, true)

    local boneId = secondaryPiggybackEmoteOptions.bone or -1
    local pos = vec3(secondaryPiggybackEmoteOptions.xPos or 0.0, secondaryPiggybackEmoteOptions.yPos or 0.0, secondaryPiggybackEmoteOptions.zPos or 0.0)
    local rot = vec3(secondaryPiggybackEmoteOptions.xRot or 0.0, secondaryPiggybackEmoteOptions.yRot or 0.0, secondaryPiggybackEmoteOptions.zRot or 0.0)

    AttachEntityToEntity(playerPed, holderPlayerPed, GetPedBoneIndex(holderPlayerPed, boneId), pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, false, false, false, true, rageE.EulerRotOrder.XZY, true)

    startStopKeyThread(true)
end)

SEED.On('playerEnteredVehicle', function(vehicle)
    local inVeh = true

    local function onPlayerExitedVehicle(vehicleExited)
        inVeh = false
        SEED.RemoveListener('playerExitedVehicle', onPlayerExitedVehicle)
    end

    SEED.On('playerExitedVehicle', onPlayerExitedVehicle)

    while inVeh do
        local holdPairPlayerId = GetPlayerFromServerId(holdPairId)
        if holdPairId and not IsPlayerDead(holdPairPlayerId) then
            stopPiggyback()
        end

        if emotes then
            local movingSharedEmote = CPlayer.Get('movingSharedEmote')
            if movingSharedEmote then
                emotes.CancelEmote()
                emotes.CancelSharedEmote()
            end
        end

        Wait(1000)
    end
end)
