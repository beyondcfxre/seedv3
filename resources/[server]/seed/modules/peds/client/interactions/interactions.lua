--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")
local CFG = m:CFG()

local target = Modules.Get('target')
local environment = Modules.Get('environment')
local emotes = Modules.Get('emotes-gta5')
local items = Modules.Get('items')
local inventory = Modules.Get('inventory')

local animThreadRunning = false
local currentAnim = nil

m.AttachInfos = {
    pairId = nil,
    isHolder = false,
    isHolded = false,
}

m.ERRORS = {
    [0x0] = i18n("generic_error"),
    [0x1] = i18n("you_are_too_far_away"),
    [0x2] = i18n("peds_error_playtime"),
    [0x3] = i18n("peds_error_request_pending"),
    [0x4] = i18n("peds_error_situation"),
    [0x5] = i18n("the_player_must_be_handcuffed"),
    [0x6] = i18n("sitprops_person_attached"),
    [0x7] = i18n("peds_error_vehicle_moving"),
    [0x8] = i18n("police_no_player_in_vehicle"),
    [0x9] = i18n("peds_hostage_need_pistol")
}

local function maintainAnim(plyPed, animDict, animName, blendIn, blendOut, duration, flags)
    currentAnim = SEED.Classes.Animation(plyPed, animDict, animName, blendIn, blendOut, duration, flags)
    currentAnim:RequestDict()

    if animThreadRunning then return end

    m:Thread(function()
        animThreadRunning = true

        while currentAnim do
            if not currentAnim:IsPlaying() then
                currentAnim:Play()
            end

            Wait(0)
        end

        animThreadRunning = false

        if currentAnim then
            currentAnim:Destroy()
            currentAnim = nil
        end
    end)
end

function m.PlayAnim(plyPed, animDict, animName, blendIn, blendOut, duration, flags, shouldMaintain)
    if currentAnim then
        currentAnim:Destroy()
        currentAnim = nil
    end

    if shouldMaintain then
        maintainAnim(plyPed, animDict, animName, blendIn, blendOut, duration, flags)
        return
    end

    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(plyPed, animDict, animName, blendIn, blendOut, duration, flags, 0.0, false, false, false)
    freeAnimDict()
end

function m.StopAnim(plyPed)
    if currentAnim then
        currentAnim:Destroy()
        currentAnim = nil
    end

    ClearPedTasks(plyPed)
end

function m.ChecksBeforeAction(entity)
    local Player = CPlayer()
    local playerPed = Player.Ped
    if Player.Dead then
        return false
    end

    if not Player.OnFoot then
        GAME.Notification(i18n("peds_action_in_air"))
        return false
    end

    if items.IsPlayerCuffed() then
        GAME.Notification(i18n("peds_action_cuffed"))
        return false
    end

    if CPlayer.GetFlag(E.PlayerFlags.IsUsingVendingMachine) then
        GAME.Notification(i18n("peds_action_target_invalid"))
        return false
    end

    if GAME.IsPedAttachedToAnyPlayerPed(entity) then
        GAME.Notification(i18n("peds_action_target_attached"))
        return false
    end

    if GAME.IsPedAttachedToAnyPlayerPed(playerPed) then
        GAME.Notification(i18n("peds_action_self_attached"))
        return false
    end

    if GetIsTaskActive(playerPed, rageE.TaskTypes.EnterVehicle) or IsPedInAnyVehicle(playerPed, true) then
        GAME.Notification(i18n("peds_action_in_vehicle"))
        return false
    end

    for i = 1, #m.BlacklistedAnimations do
        local animation = m.BlacklistedAnimations[i]
        local isPlayingAnim = IsEntityPlayingAnim(entity, animation.dict, animation.anim, 3)
        if isPlayingAnim then
            GAME.Notification(i18n("peds_action_target_invalid"))
            return false
        end
    end

    return true
end

m:OnStart(function()
    if not MATCH_PROJECT('squidgame') then
        local players = target.Player({ distance = 3.0 })

        players:AddOption(i18n("carry"), 'package')
            :UnlockWhen(function()
                return m.CanHandleSomeone(), i18n("peds_option_carry_busy")
            end)
            :on('select', function(ctx)
                m.HandleSomeone(ctx.entity)
            end)

        players:AddOption(i18n("greet"), 'hand')
            :SetDistance(1.7)
            :on('select', function(ctx)
                local playerId = NetworkGetPlayerIndexFromPed(ctx.entity)
                local playerServerId = GetPlayerServerId(playerId)
                emotes.PlayLastSaluteEmote(playerServerId)
            end)

        players:AddOption(i18n("peds_option_copy_anim"), 'hand')
            :UnlockWhen(function(ctx)
                local playerPed = ctx.entity

                return GetScriptTaskStatus(playerPed, `SCRIPT_TASK_PLAY_ANIM`) ~= 7 or
                    GetScriptTaskStatus(playerPed, `SCRIPT_TASK_START_SCENARIO_IN_PLACE`) ~= 7 or
                    GetScriptTaskStatus(playerPed, `SCRIPT_TASK_START_SCENARIO_AT_POSITION`) ~= 7,
                    i18n("peds_option_copy_anim_none")
            end)
            :on('select', function(ctx)
                local playerId = NetworkGetPlayerIndexFromPed(ctx.entity)
                local playerServerId = GetPlayerServerId(playerId)

                emotes.CopyTargetEmote(playerServerId)
            end)

        target.Player({ distance = 3.0 })
            :AddOption(i18n("peds_option_hostage"), 'hand-coins')
            :ShowWhen(function()
                return CFG.HostageInteraction
            end)
            :UnlockWhen(function()
                return m.IsHostageAllowedWeapon(CPlayer().Weapon), i18n("peds_option_hostage_weapon")
            end)
            :on('select', function(ctx)
                m.TakeHostage(ctx.entity)
            end)
    end

    target.Player({ distance = 5.0, includeSelf = true })
        :AddOption(i18n('copy_player_id'), 'id-card')
        :ShowWhen(function()
            return not GlobalState.PlayerReportsEnabled
        end)
        :on('select', function(ctx)
            local player = NetworkGetPlayerIndexFromPed(ctx.entity)
            local playerServerId = GetPlayerServerId(player)
            if playerServerId < 1 then
                return
            end

            SEED.CopyToClipboard(tostring(playerServerId))
            GAME.Notification(('%s ~s~(ID: %s)'):format(i18n('player_id_copied'), tostring(playerServerId)))
        end)

    if CHECK_SERVER(eServerType.HURRICANE) then
        target.Player({ distance = 2.5, includeSelf = true })
            :AddOption(i18nU('search_player'), 'search')
            :on('select', function(ctx)
                local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
                local targetPlayerServerId = GetPlayerServerId(targetPlayer)
                if not Player(targetPlayerServerId).state.hasHandsUp then
                    GAME.Notification(i18n('target_needs_hands_up'))
                    return
                end

                inventory.SearchCharacterInventory(targetPlayerServerId, inventory.SEARCHING_PLAYER_AS.CIVILIAN)
            end)
    end
end)
