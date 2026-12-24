--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

local items = Modules.Get('items')

local ui = Modules.Get('ui')

local inventoryMod = Modules.Get('inventory')

local weaponsMod = Modules.Get('weapons')

local phone = Modules.Get('phone-gta5')

local GET_UP_CONTROL <const> = rageE.Controls.INPUT_VEH_DUCK
local START_GRACE <const> = 1000

local KEPT_CONTROLS <const> = { 1, 2, 199, 200, 245, 249 }
local KEPT_ADDON_CONTROLS <const> = { 'radio', 'focus_cursor', 'accept_notif', 'decline_notif', 'toggle_hud', 'escape_menu', 'admin_menu' }

local isSurrendering = false

function m.IsPedSurrendering(ped)
    local playerIndex <const> = NetworkGetPlayerIndexFromPed(ped)
    if playerIndex == -1 then
        return false
    end

    return SEED.GetPlayerState(GetPlayerServerId(playerIndex)).surrender == true
end

local function disableControls(ped)
    DisableAllControlActions(0)

    for i = 1, #KEPT_CONTROLS do
        EnableControlAction(0, KEPT_CONTROLS[i], true)
    end

    GAME.DisableAllAddonControlActions()

    for i = 1, #KEPT_ADDON_CONTROLS do
        GAME.EnableAddonControlAction(KEPT_ADDON_CONTROLS[i])
    end

    DisablePlayerFiring(PlayerId(), true)
    SetPedCanPlayGestureAnims(ped, false)
end

local function getHeldWeapon(anim)
    local activeWeapon <const> = weaponsMod.activeWeapon
    local weapon <const> = activeWeapon and weaponsMod.GetWeapon(activeWeapon.name)

    if not weapon then
        return nil
    end

    local inventory <const> = CPlayer.GetCharacterInventory()
    local invItem <const> = inventory and inventory:GetItem(activeWeapon.name, activeWeapon.uid)

    if invItem and invItem.canRemove == false then
        return false
    end

    return { isLong = anim.longGunGroups[weapon.group] == true }
end

local function throwWeapon(ped, velocity)
    local activeWeapon <const> = weaponsMod.ReleaseActiveWeaponNow()

    if not activeWeapon then
        return
    end

    local start <const> = GetPedBoneCoords(ped, rageE.PedBoneTag.PH_R_Hand, 0.0, 0.0, 0.0)
    local heading <const> = math.rad(GetEntityHeading(ped))
    local cos <const>, sin <const> = math.cos(heading), math.sin(heading)

    inventoryMod.ExpectOwnChange(activeWeapon.uid and ('%s.%s'):format(activeWeapon.name, activeWeapon.uid) or activeWeapon.name, -1)
    m:EmitServer('police:surrenderThrowWeapon', start, vector3(velocity.x * cos - velocity.y * sin, velocity.x * sin + velocity.y * cos, velocity.z))
end

local function surrender()
    local anim <const> = m.SURRENDER_ANIM

    if isSurrendering or not anim or not DoesAnimDictExist(anim.dict) then
        m:EmitServer('police:surrenderEnd')
        return
    end

    isSurrendering = true

    local dict <const> = anim.dict
    local freeDict <const> = GAME.RequestAnimDict(dict)
    local startPed <const> = CPlayer().Ped

    if phone and phone.IsOpen() then
        phone.ToggleOpen(false)
    end

    if inventoryMod.IsUiVisible() then
        inventoryMod.CloseInventory()
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    local weapon = getHeldWeapon(anim)
    if weapon == false then
        weaponsMod.PutAwayActiveWeaponNow()
        weapon = nil
    end

    local clip <const> = weapon and weapon.isLong and anim.enterLong or anim.enter
    local from <const> = weapon and anim.armedStart or anim.unarmedStart
    local release = weapon and (weapon.isLong and anim.releaseLong or anim.release) or nil
    local throwVelocity <const> = weapon and (weapon.isLong and anim.throwVelocityLong or anim.throwVelocity) or nil

    TaskPlayAnim(startPed, dict, clip, 4.0, -2.0, -1, rageE.AF.HOLD_LAST_FRAME, from / GetAnimDuration(dict, clip), false, false, false)

    local hints <const> = ui.Hints.New()
    hints:Set({ { i18n('police_surrender_get_up'), GET_UP_CONTROL } })

    local startedAt <const> = GetGameTimer()
    local isSeen = false
    local isKneeling = false
    local outcome = nil

    while true do
        local ped <const> = CPlayer().Ped

        if items.IsPlayerCuffed() then
            outcome = 'cuffed'
            break
        end

        if ped ~= startPed or CPlayer().Dead or IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedInAnyVehicle(ped, true) then
            outcome = 'broken'
            break
        end

        disableControls(ped)

        if not isKneeling then
            local isPlaying <const> = IsEntityPlayingAnim(ped, dict, clip, 3)
            local phase <const> = isPlaying and GetEntityAnimCurrentTime(ped, dict, clip) or nil

            isSeen = isSeen or isPlaying

            if release and phase and phase >= release then
                release = nil
                throwWeapon(ped, throwVelocity)
            end

            if (phase and phase >= anim.enterEnd) or (not isPlaying and (isSeen or GetGameTimer() - startedAt > START_GRACE)) then
                if release then
                    release = nil
                    throwWeapon(ped, throwVelocity)
                end

                TaskPlayAnim(ped, dict, anim.idle, phase and 1000.0 or 2.0, -2.0, -1, rageE.AF.LOOPING, 0.0, false, false, false)
                isKneeling = true
            end
        else
            if not IsEntityPlayingAnim(ped, dict, anim.idle, 3) then
                TaskPlayAnim(ped, dict, anim.idle, 2.0, -2.0, -1, rageE.AF.LOOPING, 0.0, false, false, false)
            end

            if not IsPauseMenuActive() and not IsNuiFocused() and IsDisabledControlJustPressed(0, GET_UP_CONTROL) then
                outcome = 'getUp'
                break
            end
        end

        hints:Show(isKneeling and not IsNuiFocused())

        Wait(0)
    end

    hints:Destroy()

    local ped <const> = CPlayer().Ped

    if release then
        weaponsMod.PutAwayActiveWeaponNow()
    end

    if outcome ~= 'cuffed' then
        m:EmitServer('police:surrenderEnd')
    end

    if outcome == 'getUp' then
        TaskPlayAnim(ped, dict, anim.getUp, 2.0, -2.0, -1, 0, 0.0, false, false, false)

        local endsAt <const> = GetGameTimer() + math.ceil(GetAnimDuration(dict, anim.getUp) * 1000.0) + START_GRACE
        local isGetUpSeen = false

        while GetGameTimer() < endsAt and not CPlayer().Dead and not IsPedRagdoll(ped) and not items.IsPlayerCuffed() do
            if IsEntityPlayingAnim(ped, dict, anim.getUp, 3) then
                isGetUpSeen = true
            elseif isGetUpSeen then
                break
            end

            disableControls(ped)
            Wait(0)
        end
    else
        StopAnimTask(ped, dict, clip, 2.0)
        StopAnimTask(ped, dict, anim.idle, 2.0)
    end

    if outcome ~= 'cuffed' then
        SetPedCanPlayGestureAnims(ped, true)
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    freeDict()

    isSurrendering = false
end

local function answer(accepted)
    m:EmitServerCb('police:surrenderAnswer', function(start)
        if start == true then
            m:Thread(surrender)
        end
    end, accepted)
end

m:OnNet('police:surrenderOrdered', function()
    GAME.ChoiceNotification(i18n('police'), i18n('police_surrender_order_title'), i18n('police_surrender_order_msg'), 'CHAR_CALL911', nil, function()
        answer(true)
    end, function()
        answer(false)
    end, i18n('police_surrender_accept'))
end)

local ORDER_LOS_FLAGS <const> = 1 | 16
local ORDER_COOLDOWN <const> = 1000
local PED_FLAG_IS_AIMING <const> = 78

local lastOrderAt = 0

local function getOrderTarget()
    if not s:IsActive() or isSurrendering or items.IsPlayerCuffed() or IsPauseMenuActive() or IsNuiFocused() or CPlayer.GetFlag(E.PlayerFlags.AllowViolentActions) then
        return nil
    end

    local player <const> = CPlayer()

    if player.Dead or not GetPedConfigFlag(player.Ped, PED_FLAG_IS_AIMING, true) or not m.IsSurrenderOrderWeapon(GetSelectedPedWeapon(player.Ped)) then
        return nil
    end

    local found, entity = GetEntityPlayerIsFreeAimingAt(player.ID)
    if not found then
        found, entity = GetPlayerTargetEntity(player.ID)
    end

    if not found then
        return nil
    end

    if not entity or entity == player.Ped or not DoesEntityExist(entity) or not IsEntityAPed(entity) or not IsPedAPlayer(entity) then
        return nil
    end

    if #(player.Coords - GetEntityCoords(entity)) > m.SURRENDER_ORDER_DISTANCE then
        return nil
    end

    if IsEntityDead(entity) or IsPedInAnyVehicle(entity, true) or items.IsPedCuffed(entity) or m.IsPedSurrendering(entity) then
        return nil
    end

    if not HasEntityClearLosToEntity(player.Ped, entity, ORDER_LOS_FLAGS) then
        return nil
    end

    return entity
end

local function orderSurrender(ped)
    local playerIndex <const> = NetworkGetPlayerIndexFromPed(ped)
    local job <const> = playerIndex ~= -1 and next(s:GetJobsActive()) or nil

    if not job then
        return
    end

    m:EmitServerCb('police:surrenderOrder', function(err)
        local errorLabel <const> = err and s.Errors[err]

        if errorLabel then
            GAME.Notification(i18nU(errorLabel))
        end
    end, job.id, GetPlayerServerId(playerIndex))
end

GAME.GetControl('context_primary'):on('pressed', function()
    local now <const> = GetGameTimer()
    if now - lastOrderAt < ORDER_COOLDOWN then
        return
    end

    local ped <const> = getOrderTarget()
    if not ped then
        return
    end

    lastOrderAt = now
    orderSurrender(ped)
end)

m:Thread(function()
    local hints <const> = ui.Hints.New()
    hints:Set({ { i18nU('police_surrender_order'), 'context_primary' } })

    while true do
        local isActive <const> = s:IsActive()
        local canOrder <const> = isActive and getOrderTarget() ~= nil

        hints:Show(canOrder)

        Wait(canOrder and 100 or isActive and 200 or 1000)
    end
end)
