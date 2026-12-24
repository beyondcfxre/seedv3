--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ped")
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

if MATCH_PROJECT('rp') and not IS_PROJECT_ATTRIBUTE('wl') then
    SEED.On('playerSpawned', function(spawn, firstSpawn)
        if not firstSpawn then
            return
        end

        local lastNotifTime = 0

        local disabledControls <const> = {
            24,
            257,
            140,
            141,
            142,
            263,
            264,
            346,
            347
        }

        local function disableViolentActionsThisFrame()
            if CPlayer.GetFlag(E.PlayerFlags.AllowViolentActions) then
                return false
            end

            local ok, isOwner = pcall(CPlayer.IsOwner)

            if ok and isOwner then
                return false
            end

            DisablePlayerFiring(CPlayer().ID, true)

            for i = 1, #disabledControls do
                local controlId = disabledControls[i]

                DisableControlAction(0, controlId, true)

                if IsDisabledControlJustPressed(0, controlId) and (GetGameTimer() - lastNotifTime) > 5000 then
                    lastNotifTime = GetGameTimer()
                    return true
                end
            end

            return false
        end

        while CPlayer.GetPlayTime() < CFG.MinPlayTimeToAttack do
            if disableViolentActionsThisFrame() then
                GAME.Notification(i18n('no_violent_actions_for_now'))
            end

            Wait(0)
        end

        local authorizedWeapons <const> = {
            [`weapon_object`] = true,
            [`object`] = true,
            [`weapon_unarmed`] = true,
            [`weapon_snowball`] = true
        }

        while CPlayer.GetPlayTime() < CFG.MinPlayTimeToUseWeapon do
            if not authorizedWeapons[CPlayer().Weapon] then
                if disableViolentActionsThisFrame() then
                    GAME.Notification(i18n('no_weapon_actions_for_now'))
                end
            end

            Wait(0)
        end
    end)
end

m:OnStart(function()
    local knockOutSystem = MATCH_PROJECT('rp')

    if knockOutSystem then
        local koDuration = 30000

        CPlayer().KnockedOut = false

        local function clearKnockout()
            CPlayer().KnockedOut = false
        end

        if IS_GTA5 then
            local knockedExpiration = 0

            SEED.On('playerTookDamage', function(data)
                if not data.isWithMeleeWeapon then return end
                if IsEntityDead(CPlayer().Ped) then return end
                if GetEntityHealth(CPlayer().Ped) >= 120 then return end

                SetEntityHealth(CPlayer().Ped, 120)

                if CPlayer().KnockedOut then
                    knockedExpiration = GetGameTimer() + koDuration
                    return
                end

                CPlayer().KnockedOut = true
                GAME.Notification('Vous êtes ~r~assomé~s~.')

                knockedExpiration = GetGameTimer() + koDuration
                LocalPlayer.state:set('knockedOut', true, true)

                local guardian = Modules.Get('guardian')

                while CPlayer().KnockedOut do
                    if guardian then
                        guardian.AllowPlayerPedRagdoll(5000)
                    end

                    DisablePlayerFiring(CPlayer().ID, true)
                    SetPedToRagdoll(CPlayer().Ped, 1000, 1000, 0, 0, 0, 0)

                    if GetGameTimer() > knockedExpiration then break end

                    Wait(0)
                end

                LocalPlayer.state:set('knockedOut', false, true)
                ResetPedRagdollTimer(CPlayer().Ped)
                CPlayer().KnockedOut = false
            end)
        elseif IS_RDR3 then
            local koTimeout = 0

            RDR3.AddGameEventHook(`EVENT_NETWORK_DAMAGE_ENTITY`, function(data)
                local damagedEntityId = data.damagedEntityId

                if damagedEntityId ~= CPlayer().Ped then
                    return
                end

                if data.weaponHash ~= GetDefaultUnarmedWeaponHash(damagedEntityId) then
                    return
                end

                if GetEntityHealth(damagedEntityId) > 40 then
                    return
                end

                if not CPlayer().KnockedOut then
                    LocalPlayer.state:set('needsHatedPedsClear', true, true)

                    if (data.victimKilledByTakedown == 1) or (data.victimKilledByStealth == 1) then
                        while not IsEntityDead(damagedEntityId) do
                            Wait(0)
                        end
                        GAME.RevivePlayer()
                        Wait(0)
                        local coords = GetEntityCoords(CPlayer().Ped)
                        NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, 0.0, 0, false, 0, true)
                    end

                    GAME.HelpText(('Vous êtes désormais %sKO.'):format(RAGE_Color('Orange')), 5000)

                    ClearPedTasksImmediately(damagedEntityId)
                    SetEntityHealth(damagedEntityId, 60, 0)
                    SetPedToRagdoll(damagedEntityId, koDuration, koDuration, 0, false, false)
                    CPlayer().KnockedOut = true

                    koTimeout = SEED.SetTimeout(koDuration, clearKnockout)

                    m:Thread(function()
                        while CPlayer().KnockedOut do
                            ResetPedRagdollTimer(damagedEntityId)
                            Wait(0)
                        end
                    end)
                else
                    SetEntityHealth(damagedEntityId, 60, 0)
                    SEED.ClearTimeout(koTimeout)
                    koTimeout = SEED.SetTimeout(koDuration, clearKnockout)
                end
            end)
        end

        SEED.On('playerRevived', function()
            CPlayer().KnockedOut = false
        end)

        local _, friendlyGroupHash = AddRelationshipGroup('temporary_friendly_peds')
        SetRelationshipBetweenGroups(1, `PLAYER`, friendlyGroupHash)
        SetRelationshipBetweenGroups(1, friendlyGroupHash, `PLAYER`)

        AddStateBagChangeHandler('needsHatedPedsClear', nil, function(bagName, key, value)
            if (value ~= true) then return end

            local player = GetPlayerFromStateBagName(bagName)
            if player == 0 then return end

            local playerPed = GetPlayerPed(player)
            local playerCoords = GetEntityCoords(playerPed)
            local peds = GAME.GetPeds()

            for i = 1, #peds do
                local ped = peds[i]
                local pedCoords = GetEntityCoords(ped)
                local distanceFromPlayer = #(pedCoords - playerCoords)

                if (distanceFromPlayer > 50.0) or (NetworkGetEntityOwner(ped) ~= PlayerId()) then
                    goto skip
                end

                if IsPedInCombat(ped, playerPed) then
                    SetEntityAsMissionEntity(ped, true, true)
                    ClearPedTasksImmediately(ped)
                end

                SetPedRelationshipGroupHash(ped, friendlyGroupHash)
                SetEntityAsNoLongerNeeded(ped)

                ::skip::
            end
        end)
    end

    m:Thread(function()
        local IS_SQUIDGAME = MATCH_PROJECT('squidgame')

        if IS_GTA5 then
            while true do
                local Player = CPlayer()
                local PlayerPed = Player.Ped

                SetPedConfigFlag(PlayerPed, rageE.PedConfigFlags.UseHelmet, false)

                SetPedConfigFlag(PlayerPed, rageE.PedConfigFlags.HelmetHasBeenShot, true)
                SetPedConfigFlag(PlayerPed, rageE.PedConfigFlags.DisableHelmetArmor, true)

                SetPedConfigFlag(PlayerPed, rageE.PedConfigFlags.PreventAutoShuffleToDriversSeat, true)

                SetPedResetFlag(PlayerPed, rageE.PedResetFlags.DontUseSprintEnergy, false)

                if CPlayer().InVehicle then
                    if GetPedInVehicleSeat(CPlayer().Vehicle, 0) == PlayerPed then
                        if not GetIsTaskActive(PlayerPed, rageE.TaskTypes.CloseVehicleDoorFromOutside) and GetIsTaskActive(PlayerPed, rageE.TaskTypes.InVehicleSeatShuffle) then
                            SetPedIntoVehicle(PlayerPed, CPlayer().Vehicle, 0)
                        end
                    end
                end

                Wait(0)
            end
        end
    end)

    local areHandsUp, isPointing = false, false
    local shouldStayInRagdoll = false

    local function setHandsUpState(state)
        if areHandsUp == state then return end

        areHandsUp = state
        LocalPlayer.state:set('hasHandsUp', state, true)
    end

    SEED.On('playerDied', function()
        setHandsUpState(false)
        isPointing = false
    end)

    if IS_GTA5 then
        local function raiseHands(ped)
            setHandsUpState(true)
            isPointing = false

            local dict = 'random@mugging3'
            local freeAnimDict = GAME.RequestAnimDict(dict)
            TaskPlayAnim(ped, dict, 'handsup_standing_base', 8.0, -8.0, -1, 49, 0.0, false, false, false)
            freeAnimDict()
        end

        function m.RaiseHands()
            local Player = CPlayer()
            if Player.Dead or not Player.OnFoot or IsPedRagdoll(Player.Ped) then
                return
            end

            raiseHands(Player.Ped)
        end

        GAME.RegisterControl('handsup', 'Lever les mains (Maintenir SHIFT)', 'x'):on('pressed', function()
            local Player = CPlayer()
            if Player.Dead or not Player.OnFoot or IsPedRagdoll(Player.Ped) then return end

            local isShiftPressed = IsControlPressed(0, 21 )
            if not isShiftPressed then return end

            if CPlayer.GetFlag(E.PlayerFlags.BlockAnimations) or CPlayer.GetFlag(E.PlayerFlags.AllowViolentActions) then
                return
            end

            if not areHandsUp then
                raiseHands(Player.Ped)
            else
                StopAnimTask(Player.Ped, 'random@mugging3', 'handsup_standing_base', -4.0)
                setHandsUpState(false)
            end
        end)

        GAME.RegisterControl('fingerpoint', 'Pointer du doigt', 'b'):on('pressed', function()
            local Player = CPlayer()
            if Player.Dead or not Player.OnFoot or IsPedRagdoll(Player.Ped) then return end

            if not isPointing then
                isPointing = true
                setHandsUpState(false)

                local dict = 'anim@mp_point'
                local freeAnimDict = GAME.RequestAnimDict(dict)
                SetPedConfigFlag(Player.Ped, rageE.PedConfigFlags.DontTakeOffHelmet, true)
                TaskMoveNetworkByName(Player.Ped, 'task_mp_pointing', 0.5, false, dict, 24)
                freeAnimDict()

                m:ThreadNow(function()
                    while isPointing do
                        local camPitch = GetGameplayCamRelativePitch()
                        camPitch = (camPitch < -70.0 and -70.0) or (camPitch > 42.0 and 42.0) or camPitch
                        camPitch = (camPitch + 70.0) / 112.0

                        local camHeading = GetGameplayCamRelativeHeading()
                        local cosCamHeading, sinCamHeading = math.cos(camHeading * (math.pi / 180.0)), math.sin(camHeading * (math.pi / 180.0))

                        camHeading = (camHeading < -180.0 and -180.0) or (camHeading > 180.0 and 180.0) or camHeading
                        camHeading = (camHeading + 180.0) / 360.0

                        local offset = vec3((cosCamHeading * -0.2) - (sinCamHeading * (0.4 * camHeading + 0.3)), (sinCamHeading * -0.2) + (cosCamHeading * (0.4 * camHeading + 0.3)), 0.6)
                        local coords = GetOffsetFromEntityInWorldCoords(Player.Ped, offset.x, offset.y, offset.z)
                        local startCoords = coords - vec3(0.0, 0.0, 0.2)
                        local finalCoords = coords + vec3(0.0, 0.0, 0.2)
                        local shapeTestHandle = StartShapeTestCapsule(startCoords.x, startCoords.y, startCoords.z, finalCoords.x, finalCoords.y, finalCoords.z, 0.4, 95, Player.Ped, 7)

                        local shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
                        while shapeTestStatus == 1 do
                            Wait(0)
                            shapeTestStatus, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(shapeTestHandle)
                        end

                        SetTaskMoveNetworkSignalFloat(Player.Ped, 'Pitch', camPitch)
                        SetTaskMoveNetworkSignalFloat(Player.Ped, 'Heading', (camHeading * -1.0) + 1.0)
                        SetTaskMoveNetworkSignalBool(Player.Ped, 'isBlocked', shapeTestStatus == 2 and hit)
                        SetTaskMoveNetworkSignalBool(Player.Ped, 'isFirstPerson', GetCamViewModeForContext(GetCamActiveViewModeContext()) == 4)

                        Wait(0)
                    end
                end)
            else
                RequestTaskMoveNetworkStateTransition(Player.Ped, 'Stop')
                SetPedConfigFlag(Player.Ped, rageE.PedConfigFlags.DontTakeOffHelmet, false)
                ClearPedSecondaryTask(Player.Ped)

                isPointing = false
            end
        end)

        GAME.RegisterControl('ragdoll', 'Tomber (Maintenir SHIFT)', 'capital'):on('pressed', function()
            local Player = CPlayer()
            if Player.Dead or Player.InVehicle then return end

            local isShiftPressed = IsControlPressed(0, 21 )
            if not isShiftPressed then return end

            if not shouldStayInRagdoll and not IsPedRagdoll(Player.Ped) then
                shouldStayInRagdoll = true
                setHandsUpState(false)
                isPointing = false

                local guardian = Modules.Get('guardian')
                if guardian then
                    guardian.AllowPlayerPedRagdoll(5000)
                end

                SetPedToRagdoll(Player.Ped, 1000, 0, 0, true, true, false)

                m:Thread(function()
                    while shouldStayInRagdoll do
                        Wait(0)

                        if guardian then
                            guardian.AllowPlayerPedRagdoll(5000)
                        end

                        GAME.HelpText('~INPUT_SPRINT~ + ~INPUT_ragdoll~ pour vous relever.')
                        ResetPedRagdollTimer(Player.Ped)
                    end
                end)
            elseif shouldStayInRagdoll then
                shouldStayInRagdoll = false
            end
        end)
    elseif IS_RDR3 then
        local ragdollHelpText

        GAME.RegisterControlHandler(0, `INPUT_SWITCH_SHOULDER`, false, function()
            local Player = CPlayer()
            if Player.Dead or Player.InVehicle then return end

            local isShiftPressed = IsControlPressed(0, `INPUT_SPRINT`)
            if not isShiftPressed then return end

            if not areHandsUp then
                areHandsUp = true

                local dict = 'script_proc@robberies@shop@rhodes@gunsmith@inside_upstairs'
                local freeAnimDict = GAME.RequestAnimDict(dict)
                TaskPlayAnim(Player.Ped, dict, 'handsup_register_owner', 8.0, -8.0, 120000, 31, 0.0, true, 0, false, 0, false)
                freeAnimDict()
            else
                ClearPedSecondaryTask(Player.Ped)
                areHandsUp = false
            end

            LocalPlayer.state:set('hasHandsUp', areHandsUp, true)
        end)

        GAME.RegisterControlHandler(0, `INPUT_OPEN_SATCHEL_MENU`, false, function()
            local Player = CPlayer()
            if Player.Dead or Player.InVehicle then return end

            local isShiftPressed = IsControlPressed(0, `INPUT_SPRINT`)
            if not isShiftPressed then return end

            if not isPointing then
                isPointing = true

                local dict = 'mech_loco_m@generic@reaction@pointing@unarmed@stand'
                local freeAnimDict = GAME.RequestAnimDict(dict)
                TaskPlayAnim(Player.Ped, dict, 'point_fwd_0', 8.0, -8.0, 1000, 31, 0.0, true, 0, false, 0, false)
                freeAnimDict()
            else
                ClearPedSecondaryTask(Player.Ped)
                isPointing = false
            end
        end)

        GAME.RegisterControlHandler(0, `INPUT_SPECIAL_ABILITY`, false, function()
            local Player = CPlayer()
            if Player.Dead or Player.InVehicle then return end

            local isShiftPressed = IsControlPressed(0, `INPUT_SPRINT`)
            if not isShiftPressed then return end

            if not shouldStayInRagdoll and not IsPedRagdoll(Player.Ped) then
                shouldStayInRagdoll = true

                ragdollHelpText = GAME.HelpText('~INPUT_SPRINT~ + ~INPUT_SPECIAL_ABILITY~ pour vous relever.')
                SetPedToRagdoll(Player.Ped, 1000, 0, 0, true, true)

                m:Thread(function()
                    while shouldStayInRagdoll do
                        Wait(500)
                        ResetPedRagdollTimer(Player.Ped)
                    end
                end)
            elseif shouldStayInRagdoll then
                UiFeedClearHelpTextFeed(ragdollHelpText, 0)
                ragdollHelpText = nil
                shouldStayInRagdoll = false
            end
        end)
    end
end)

if IS_RDR3 then
    SEED.On('playerSpawned', function()
        local playerPed = CPlayer().Ped

        SetPedConfigFlag(playerPed, 305, true)
        SetPedConfigFlag(playerPed, 306, true)
    end)
else
    local function applyBlockHeadShots()
        local playerPed = CPlayer().Ped

        if playerPed and playerPed ~= 0 then
            SetPedSuffersCriticalHits(playerPed, not CFG.BlockHeadShots and not m.headShotShield)
        end
    end

    m.ApplyBlockHeadShots = applyBlockHeadShots

    SEED.On('playerSpawned', applyBlockHeadShots)
    SEED.On('modelUpdated', applyBlockHeadShots)
    m:On('settingsInit', applyBlockHeadShots)

    m:On('settingsChanged', function(changed)
        if worldEditorMod.HasSettingChanged(changed, 'BlockHeadShots') then
            applyBlockHeadShots()
        end
    end)
end
