--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("peds")

local inventoryMod = Modules.Get('inventory')

local audio = Modules.Get('audio')

local rageMenu = Modules.Get('rage-menu')

local weaponsMod = Modules.Get('weapons')

local GUN_FACE_HEAD_ANIM <const> = {
    DICT = 'mp_suicide',
    NAME = 'pistol'
}

local GUN_BARREL_ROLL_ANIM <const> = {
    DICT = 'anim@weapons@first_person@aim_rng@general@pistol@revolver@str',
    NAME = 'reload_aim'
}

local CONTROL_DISABLED_WHILE_RELOAD <const> = {
    45,
    21,
    22,
    23,
    24,
    25,
    26
}

local CANCEL_CONTROL <const> = 194
local INSERT_BULLET_CONTROL <const> = 246

local isPlayerRollingBarrel = false
local playingRussianRouletteUniqueId = nil
local canPullTrigger = true

local function getClosestPlayers()
    local player = CPlayer()
    local activePlayers = GetActivePlayers()
    local players = {}

    for i = 1, #activePlayers do
        local activePlayerId = activePlayers[i]
        local activePlayerPed = GetPlayerPed(activePlayerId)
        local distance = #(GetEntityCoords(activePlayerPed) - player.Coords)

        if distance > 6.5 then
            goto skip
        end

        players[#players + 1] = GetPlayerServerId(activePlayerId)
        ::skip::
    end

    return players
end

local function shoot(invItem)
    local playerPed = CPlayer().Ped

    local russianRouletteSounds = m.RussianRouletteSounds

    if invItem.extra.bulletBarrelChamberIndex == 0 then
        GAME.Notification(i18n("peds_roulette_no_bullet"))
        m:EmitServer('playRussianRouletteSoundSv', russianRouletteSounds.EMPTY_GUN, invItem.uniqueId, getClosestPlayers())
        return false
    end

    if invItem.extra.currentChamberIndex ~= invItem.extra.bulletBarrelChamberIndex then
        m:EmitServer('playRussianRouletteSoundSv', russianRouletteSounds.EMPTY_GUN, invItem.uniqueId, getClosestPlayers())
        return false
    end

    local animDict = GUN_FACE_HEAD_ANIM.DICT
    local animName = GUN_FACE_HEAD_ANIM.NAME

    SetEntityAnimCurrentTime(playerPed, animDict, animName, 0.261)
    SetEntityAnimSpeed(playerPed, animDict, animName, 1.0)

    m:EmitServer('playRussianRouletteSoundSv', russianRouletteSounds.SHOT, invItem.uniqueId, getClosestPlayers())

    local endAtAnimTime = 0.82
    while GetEntityAnimCurrentTime(playerPed, animDict, animName) < endAtAnimTime do
        Wait(0)
    end

    SetEntityHealth(playerPed, 0)
    Wait(100)
    FreezeEntityPosition(playerPed, false)

    return true
end

local function rollBarrel(invItem)
    if isPlayerRollingBarrel then
        return
    end

    isPlayerRollingBarrel = true

    local playerPed = CPlayer().Ped
    local animDict = GUN_BARREL_ROLL_ANIM.DICT
    local animName = GUN_BARREL_ROLL_ANIM.NAME

    local freeAnim = GAME.RequestAnimDict(animDict, 0)

    ClearPedTasksImmediately(playerPed)
    TaskPlayAnim(playerPed, animDict, animName, 8.0, 1.0, -1, 0, 0, false, false, false)

    m:Thread(function()
        local soundPlayed = false
        local animTime = GetEntityAnimCurrentTime(playerPed, animDict, animName)
        while animTime < 0.15 do
            animTime = GetEntityAnimCurrentTime(playerPed, animDict, animName)
            if not soundPlayed and (animTime >= 0.105 or animTime <= 0.11) then
                soundPlayed = true
                m:EmitServer('playRussianRouletteSoundSv', m.RussianRouletteSounds.BARREL_ROLL, invItem.uniqueId, getClosestPlayers())
            end

            Wait(0)
        end

        m:EmitServer('revolver:rollBarrel', invItem.uniqueId)
        SetTimeout(500, function()
            isPlayerRollingBarrel = false
        end)

        freeAnim()
    end)
end

local function insertBullet(invItem)
    isPlayerRollingBarrel = true

    if invItem.extra.bulletBarrelChamberIndex ~= 0 then
        GAME.Notification(i18n("peds_roulette_already_loaded"))
        isPlayerRollingBarrel = false
        return
    end

    m:Thread(function()
        local playerPed = CPlayer().Ped
        local animDict = GUN_BARREL_ROLL_ANIM.DICT
        local animName = GUN_BARREL_ROLL_ANIM.NAME

        local freeAnim = GAME.RequestAnimDict(animDict, 0)

        ClearPedTasksImmediately(playerPed)

        TaskPlayAnim(playerPed, animDict, animName, 1.0, 1.0, -1, 0, 0, false, false, false)
        Wait(0)

        while IsEntityPlayingAnim(playerPed, animDict, animName, 3) do
            Wait(0)
        end

        m:EmitServer('revolver:putBulletInRevolver', invItem.uniqueId)
        SetAmmoInClip(playerPed, m.RussianRouletteWeaponHash, 1)
        freeAnim()
        isPlayerRollingBarrel = false
    end)
end

local function startRussianRoulette(invItem)
    local instructionalButtonsMgr = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18n("cancel"), CANCEL_CONTROL)
    instructionalButtonsMgr:Add(i18n("peds_roulette_spin"), 'context_secondary')
    instructionalButtonsMgr:Add(i18n("shoot"), 'context_primary')
    instructionalButtonsMgr:Add(i18n("peds_roulette_insert_bullet"), INSERT_BULLET_CONTROL)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    local rollControl <const> = GAME.GetControl('context_secondary')
    local shootControl <const> = GAME.GetControl('context_primary')

    local playerPed = CPlayer().Ped
    local lockedRotation = GetEntityRotation(playerPed, 2)
    local animDict = GUN_FACE_HEAD_ANIM.DICT
    local animName = GUN_FACE_HEAD_ANIM.NAME

    local freeAnim = GAME.RequestAnimDict(animDict, 0)

    playingRussianRouletteUniqueId = invItem.uniqueId

    FreezeEntityPosition(playerPed, true)
    Wait(1000)
    TaskPlayAnim(playerPed, animDict, animName, 1.0, 8.0, -1, 0, 0, false, false, false)

    m:Thread(function()
        while playingRussianRouletteUniqueId == invItem.uniqueId and CPlayer().Weapon == m.RussianRouletteWeaponHash do
            SetEntityRotation(playerPed, lockedRotation.x, lockedRotation.y, lockedRotation.z, 2, true)

            local roll <const> = rollControl:JustPressed()
            local shootAsked <const> = shootControl:JustPressed()

            if roll then
                rollBarrel(invItem)
            end

            if not isPlayerRollingBarrel then
                if IsControlJustPressed(0, INSERT_BULLET_CONTROL) then
                    insertBullet(invItem)
                end

                if IsControlJustPressed(0, CANCEL_CONTROL) then
                    ClearPedTasks(playerPed)
                    break
                end

                if shootAsked then
                    if canPullTrigger then
                        canPullTrigger = false

                        SetTimeout(1250, function()
                            canPullTrigger = true
                        end)

                        local shotKilled = shoot(invItem)
                        m:EmitServer('revolver:trigger', invItem.uniqueId, shotKilled)

                        if shotKilled then
                            break
                        end
                    end
                end

                if IsEntityPlayingAnim(playerPed, animDict, animName, 3) then
                    SetEntityAnimSpeed(playerPed, animDict, animName, 0.0)
                    SetEntityAnimCurrentTime(playerPed, animDict, animName, 0.261)
                else
                    TaskPlayAnim(playerPed, animDict, animName, 1.0, 8.0, -1, 0, 0, false, false, false)
                end
            end

            DisablePlayerFiring(CPlayer().ID, true)
            for i = 1, #CONTROL_DISABLED_WHILE_RELOAD do
                local controlId = CONTROL_DISABLED_WHILE_RELOAD[i]
                DisableControlAction(0, controlId, true)
            end

            instructionalButtonsMgr:Draw()
            Wait(0)
        end

        isPlayerRollingBarrel = false
        playingRussianRouletteUniqueId = nil
        canPullTrigger = true
        instructionalButtonsMgr:Destroy()
        freeAnim()

        FreezeEntityPosition(playerPed, false)
    end)
end

local RouletteSoundIID = IID.NewFactory(1, 10)

m:OnNet('playRussianRouletteSoundCl', function(rouletteSoundId, coords)
    local soundId = ('roulette:%u:%u'):format(RouletteSoundIID:NextId(), rouletteSoundId)

    if rouletteSoundId == m.RussianRouletteSounds.EMPTY_GUN then
        audio.CPlayUrlPos(soundId, ('%s/client/sounds/empty_gun.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.8, nil, false, 1.0, 7.0)
    elseif rouletteSoundId == m.RussianRouletteSounds.BARREL_ROLL then
        audio.CPlayUrlPos(soundId, ('%s/client/sounds/barrel_roll.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.8, nil, false, 2.0, 7.0)
    elseif rouletteSoundId == m.RussianRouletteSounds.SHOT then
        audio.CPlayUrlPos(soundId, ('%s/client/sounds/revolver_shot.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.8, nil, false, 1.0, 7.0)
    end
end)

inventoryMod:On('item:addingActionsHook', function(invItem, item, actionAdded)
    if invItem.category ~= 'weapon' then
        return
    end

    local weapon = weaponsMod.GetWeapon(invItem.name)
    if not weapon or invItem.name ~= m.RussianRouletteWeaponItemName or not invItem.extra.isRussianRoulette then
        return
    end

    actionAdded('play_russian_roulette', i18n("peds_roulette_action"), { icon = 'gun' }, function()
        inventoryMod.CloseInventory()
        if CPlayer().Weapon ~= m.RussianRouletteWeaponHash then
            GAME.Notification(i18n("peds_roulette_need_weapon"))
            return
        end

        if CPlayer().InVehicle then
            GAME.Notification(i18n("peds_roulette_in_vehicle"))
            return
        end

        startRussianRoulette(invItem)
    end)
end)

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on('itemRemoved', function(invItem)
        if invItem.name ~= m.RussianRouletteWeaponItemName then
            return
        end

        if not playingRussianRouletteUniqueId or playingRussianRouletteUniqueId ~= invItem.uniqueId then
            return
        end

        playingRussianRouletteUniqueId = nil
        ClearPedTasks(CPlayer().Ped)
    end)
end)
