--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ped')

local environment = Modules.Get('environment')

local guardian = Modules.Get('guardian')
local REMOTE_ATTACHMENT_TIMEOUT <const> = 5 * 1000

local animTackleLib = 'missmic2ig_11'
local animTackleName = 'mic_2_ig_11_intro_goon'
local animTackleTarget = 'mic_2_ig_11_intro_p_one'

local canTackle = true
local isOnFloor = false
local lastPedTackled = -1

m:OnStart(function()
    if not MATCH_PROJECT('squidgame') then
        GAME.RegisterControl('tackle', 'Tacler', 'h'):on('pressed', function()
            local Player = CPlayer()
            if Player.Dead or Player.InVehicle or IsPedRagdoll(Player.Ped) then
                return
            end

            local isShiftPressed = IsControlPressed(0, 21)
            if not isShiftPressed then
                return
            end

            if environment.IsInSafezone() then
                GAME.Notification('Vous ne pouvez pas tacler dans une zone sûre.')
                return
            end

            local closestPlayer, closestDistance = GAME.GetClosestPlayer()
            if closestDistance == -1 or closestDistance > 2.0 then
                return
            end

            local closestPlayerPed = GetPlayerPed(closestPlayer)
            if not IsPedOnFoot(closestPlayerPed) or not IsEntityVisible(closestPlayerPed) or IsPedRagdoll(closestPlayerPed) then
                return
            end

            if not canTackle then
                return
            end

            lastPedTackled = closestPlayerPed
            m:EmitServer('ped:tackle', GetPlayerServerId(closestPlayer))
            canTackle = false
        end)
    end
end)

m:OnNet('ped:playTackle', function(err)
    if err then
        canTackle = true

        if err == 0x2 then
            GAME.Notification(i18n("peds_error_playtime"))
        end

        return
    end

    local playerPed = CPlayer().Ped
    local freeAnim = GAME.RequestAnimDict(animTackleLib, 0)

    if guardian and guardian.AllowRemoteAttachment then
        CreateThread(function()
            local deadTime = GetGameTimer() + REMOTE_ATTACHMENT_TIMEOUT
            while GetEntityAttachedTo(lastPedTackled) ~= CPlayer().Ped do
                if GetGameTimer() > deadTime then
                    return
                end

                guardian.AllowRemoteAttachment()
                Wait(0)
            end
        end)
    end

    TaskPlayAnim(playerPed, animTackleLib, animTackleName, 8.0, -8.0, 3000, 0, 0.0, false, false, false)
    freeAnim()

    Wait(5000)
    canTackle = true
end)

m:OnNet('ped:takeTackle', function(tacklerServerId)
    local tacklerPlayer = GetPlayerFromServerId(tacklerServerId)
    if tacklerPlayer == CPlayer().ID or tacklerPlayer <= 0 then
        return
    end

    local tacklerPlayerPed = GetPlayerPed(tacklerPlayer)
    if not IsPedOnFoot(tacklerPlayerPed) or not IsEntityVisible(tacklerPlayerPed) then
        return
    end

    if not CPlayer().OnFoot or not IsEntityVisible(CPlayer().Ped) or IsPedRagdoll(CPlayer().Ped) then
        return
    end

    if environment.IsInSafezone() then
        return
    end

    local coordsBeforeTackle = CPlayer().Coords

    local freeAnim = GAME.RequestAnimDict(animTackleLib, 0)

    local otherAnimTimeout = GetGameTimer() + 1000
    while not IsEntityPlayingAnim(tacklerPlayerPed, animTackleLib, animTackleName, 3) do
        Wait(0)

        if GetGameTimer() > otherAnimTimeout then
            freeAnim()
            return
        end
    end

    print(('Taclé par ID : %u'):format(tacklerServerId))

    local PlayerPed = CPlayer().Ped
    AttachEntityToEntity(PlayerPed, tacklerPlayerPed, 11816, 0.25, 0.5, 0.0, 0.5, 0.5, 180.0, false, false, false, false, 2, false)

    TaskPlayAnim(PlayerPed, animTackleLib, animTackleTarget, 8.0, -8.0, 3000, 0, 0.0, false, false, false)
    freeAnim()

    m:ThreadNow(function()
        local nextTimer = GetGameTimer() + 3000
        local enoughOtherAnimTime = false

        while nextTimer > GetGameTimer() do
            Wait(0)

            if #(coordsBeforeTackle - CPlayer().Coords) > 25.0 or (not enoughOtherAnimTime and not IsEntityPlayingAnim(tacklerPlayerPed, animTackleLib, animTackleName, 3)) then
                DetachEntity(PlayerPed, true, true)
                SetEntityCoordsNoOffset(PlayerPed, coordsBeforeTackle.x, coordsBeforeTackle.y, coordsBeforeTackle.z)
                return
            end

            if not enoughOtherAnimTime and GetEntityAnimCurrentTime(tacklerPlayerPed, animTackleLib, animTackleName) > 0.15 then
                enoughOtherAnimTime = true
            end
        end

        DetachEntity(PlayerPed, true, true)
        isOnFloor = true

        local guardian = Modules.Get('guardian')

        m:ThreadNow(function()
            while isOnFloor do
                Wait(0)

                if guardian then
                    guardian.AllowPlayerPedRagdoll(5000)
                end

                SetPedToRagdoll(PlayerPed, 1000, 1000, 0, 0, 0, 0)
            end
        end)

        Wait(6000)
        isOnFloor = false
    end)
end)