--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")
local CFG = m:CFG()

local weaponsMod = Modules.Get("weapons")

local rageMenu = Modules.Get('rage-menu')

local inventory = Modules.Get('inventory')

local STATE <const> = {
    IDLE = 'idle',
    CASTING = 'casting',
    WAITING = 'waiting',
    FIGHTING = 'fighting',
    LANDING = 'landing',
}

local LINE_OUT_STATES <const> = {
    [STATE.CASTING] = true,
    [STATE.WAITING] = true,
    [STATE.FIGHTING] = true,
}

local DISABLED_CONTROLS <const> = {
    24,
    25,
    140,
    141,
    142,
    257,
    263,
    264,
}

local FIGHT_DISABLED_CONTROLS <const> = {
    1,
    2,
}

local ATTACK_CONTROL <const> = 24
local LOOK_LR_CONTROL <const> = 1
local CANCEL_CONTROL <const> = 177
local NEXT_CONTROL <const> = 201

local MINIGAME_BUTTONS <const> = {
    strike = { label = "Ferrer", control = ATTACK_CONTROL },
    reel = { label = "Contrer le poisson", control = LOOK_LR_CONTROL },
}

local NEXT_BUTTON <const> = { label = "Suivant", control = NEXT_CONTROL }

local INSTANT_BLEND <const> = 1000.0

local ANIM_DICT <const> = 'seed@fishing'
local CAST_ANIM <const> = { dict = ANIM_DICT, anim = 'cast' }
local FIGHT_ANIM <const> = { dict = ANIM_DICT, anim = 'fight' }
local CARRY_ANIM <const> = { dict = ANIM_DICT, anim = 'carry' }
local LAND_ANIM <const> = { dict = ANIM_DICT, anim = 'land' }

local CAST_ANIM_FALLBACK <const> = { dict = 'melee@large_wpn@streamed_core', anim = 'long_-90_attack' }
local IDLE_ANIM <const> = { dict = 'amb@world_human_stand_fishing@base', anim = 'base' }
local TIDY_ANIM <const> = { dict = 'amb@prop_human_movie_bulb@idle_a', anim = 'idle_a' }

local CAST_ANIM_DURATION <const> = 2900
local CAST_ANIM_FALLBACK_DURATION <const> = 1500

local CARRY_FLAGS <const> = 49
local CARRY_RETRY <const> = 250

local FIGHT_SWAY <const> = 28.0
local FIGHT_SWAY_EASE <const> = 3.0

local LINE_ANIMS <const> = { CAST_ANIM, CAST_ANIM_FALLBACK, IDLE_ANIM, TIDY_ANIM, FIGHT_ANIM, CARRY_ANIM, LAND_ANIM }

local LANDED_WAIT <const> = 2500
local landed = nil

local fightCursor = 0.0
local fightBaseHeading = nil

local function hasCustomAnims()
    return DoesAnimDictExist(ANIM_DICT)
end

local TIDY_ANIM_DURATION <const> = 2500

local UNHOOK_SOUND_DELAY <const> = 450

local NIBBLE_INTERVAL <const> = { min = 4000, max = 12000 }

local YANK_FORCE <const> = vec3(0.0, 10.0, 10.0)

m.state = STATE.IDLE

local isFishingRodEquipped = false

local rodGeneration = 0

local castGeneration = 0

local minigamePhase = 'strike'
local minigameGated = false

local isInFrontOfWater = false
local hasBaitInInventory = false

local putRodAway

local dropLine

local dropRod

local function endMinigame()
    fightBaseHeading = nil
    m.HideMinigame()
    inventory.SetInventoryOpenable(true)
end

local function playIdleFishingAnim()
    m.PlayFishingAnim(CPlayer().Ped, IDLE_ANIM.dict, IDLE_ANIM.anim, -1, 11)
end

local function nibbleThread()
    local generation <const> = castGeneration

    m:Thread(function()
        while true do
            Wait(math.random(NIBBLE_INTERVAL.min, NIBBLE_INTERVAL.max))

            if m.state ~= STATE.WAITING or generation ~= castGeneration then
                return
            end

            m.LineNibble()
        end
    end)
end

local function castLine()
    m.state = STATE.CASTING
    castGeneration = castGeneration + 1

    local playerPed = CPlayer().Ped
    local castDuration = CAST_ANIM_DURATION

    if hasCustomAnims() then
        StopAnimTask(playerPed, CARRY_ANIM.dict, CARRY_ANIM.anim, INSTANT_BLEND)
        m.PlayFishingAnim(playerPed, CAST_ANIM.dict, CAST_ANIM.anim, CAST_ANIM_DURATION, 0, 1.5, INSTANT_BLEND)
    else
        castDuration = CAST_ANIM_FALLBACK_DURATION
        m.PlayFishingAnim(playerPed, CAST_ANIM_FALLBACK.dict, CAST_ANIM_FALLBACK.anim, castDuration, 48)
    end

    local target <const> = m.GetCastTarget(playerPed)
    if target then
        m.LineCast(target)
    end

    local castStartedAt = GetGameTimer()

    m:EmitServerCb('castLine', function(err)
        if m.state ~= STATE.CASTING then
            return
        end

        if err then
            m.state = STATE.IDLE
            m.LineClear()
            ClearPedTasks(CPlayer().Ped)
            GAME.Notification(type(err) == 'string' and err or "Vous ne pouvez pas lancer votre ligne.")
            return
        end

        hasBaitInInventory = m.HasBait()
        m.state = STATE.WAITING
        nibbleThread()

        local remaining = castDuration - (GetGameTimer() - castStartedAt)
        if remaining > 0 then
            Wait(remaining)
        end

        if m.state == STATE.WAITING then
            playIdleFishingAnim()
        end
    end)
end

local function inputForwardingThread()
    m:Thread(function()
        local wasHolding = nil
        local wasAxis = 0.0

        local buttons <const> = rageMenu.InstructionalButton.New()
        local shownHint = nil

        while m.state == STATE.FIGHTING do
            local hint <const> = minigameGated and 'next' or minigamePhase

            if shownHint ~= hint then
                shownHint = hint

                local button <const> = minigameGated and NEXT_BUTTON or MINIGAME_BUTTONS[hint]
                buttons:RemoveAll()
                buttons:Add(button.label, button.control)
                buttons:Add("Abandonner", CANCEL_CONTROL)
                buttons:Refresh()
                buttons:Visible(true)
            end

            if minigameGated and IsControlJustPressed(0, NEXT_CONTROL) then
                m.SendNext()
            end

            if fightBaseHeading and minigamePhase == 'reel' then
                local ped <const> = CPlayer().Ped
                local target <const> = fightBaseHeading - fightCursor * FIGHT_SWAY
                local current <const> = GetEntityHeading(ped)
                local delta <const> = ((target - current + 540.0) % 360.0) - 180.0

                SetEntityHeading(ped, current + delta * math.min(1.0, GetFrameTime() * FIGHT_SWAY_EASE))
            end

            buttons:Draw()

            for i = 1, #FIGHT_DISABLED_CONTROLS do
                DisableControlAction(0, FIGHT_DISABLED_CONTROLS[i], true)
            end

            local holding = IsDisabledControlPressed(0, ATTACK_CONTROL) or IsControlPressed(0, ATTACK_CONTROL)
            local axis = GetDisabledControlNormal(0, LOOK_LR_CONTROL) * GAME.GetMouseSensitivity()

            local frameTime = GetFrameTime()
            local axisRate = frameTime > 0.0 and (axis / frameTime) or 0.0

            if holding ~= wasHolding or axisRate ~= 0.0 or wasAxis ~= 0.0 then
                wasHolding = holding
                wasAxis = axisRate
                m.SendInput(holding, axisRate)
            end

            Wait(0)
        end

        buttons:Visible(false)
        buttons:Destroy()
    end)
end

local function surroundingsThread()
    local generation <const> = rodGeneration
    m:Thread(function()
        while isFishingRodEquipped and generation == rodGeneration do
            isInFrontOfWater = m.WaterCheck(CPlayer().Ped)
            hasBaitInInventory = m.HasBait()
            Wait(1000)
        end

        isInFrontOfWater = false
        hasBaitInInventory = false
    end)
end

local function fishingRodEquippedThread()
    local generation <const> = rodGeneration
    m:Thread(function()
        local buttons <const> = rageMenu.InstructionalButton.New()

        local shownSet = nil

        local function setButtons(set)
            if shownSet == set then
                return
            end

            shownSet = set
            buttons:RemoveAll()

            if set then
                if set == 'cast' then
                    buttons:Add("Lancer la ligne", ATTACK_CONTROL)
                end

                buttons:Add("Ranger la canne", CANCEL_CONTROL)
            end

            buttons:Refresh()
            buttons:Visible(set ~= nil)
        end

        local carryTriedAt = 0

        while isFishingRodEquipped and generation == rodGeneration do
            for i = 1, #DISABLED_CONTROLS do
                DisableControlAction(0, DISABLED_CONTROLS[i], true)
            end

            if m.state == STATE.IDLE and hasCustomAnims() and GetGameTimer() - carryTriedAt > CARRY_RETRY then
                local ped <const> = CPlayer().Ped

                if not IsEntityPlayingAnim(ped, CARRY_ANIM.dict, CARRY_ANIM.anim, 3) and not IsPedRagdoll(ped) and not IsPedInAnyVehicle(ped, false) then
                    carryTriedAt = GetGameTimer()
                    m.PlayFishingAnim(ped, CARRY_ANIM.dict, CARRY_ANIM.anim, -1, CARRY_FLAGS, 1.0, INSTANT_BLEND)
                end
            end

            local canCast = m.state == STATE.IDLE and isInFrontOfWater and hasBaitInInventory

            local canCancel = m.state == STATE.IDLE or m.state == STATE.WAITING or m.state == STATE.FIGHTING
            local ownsButtons = m.state == STATE.IDLE or m.state == STATE.WAITING

            setButtons(ownsButtons and (canCast and 'cast' or 'cancel') or nil)

            if ownsButtons then
                buttons:Draw()
            end

            local playerPed = CPlayer().Ped

            if IsPedSwimming(playerPed) then
                dropRod()
                break
            end

            if LINE_OUT_STATES[m.state] and IsPedRagdoll(playerPed) then
                dropLine()
            end

            if canCast then
                if IsDisabledControlJustPressed(0, ATTACK_CONTROL) and not inventory.IsUiVisible() then
                    castLine()
                end
            elseif m.state == STATE.IDLE then
                if not isInFrontOfWater then
                    GAME.HelpText("Approchez-vous de l'eau pour pêcher")
                else
                    GAME.HelpText("Il vous faut un ~r~appât~s~ pour lancer votre ligne")
                end
            end

            if canCancel and IsControlJustPressed(0, CANCEL_CONTROL) then
                putRodAway()
            end

            Wait(0)
        end

        setButtons(nil)
        buttons:Destroy()
    end)
end

local function takeRod()
    local playerPed = CPlayer().Ped

    if hasCustomAnims() then
        m.PlayFishingAnim(playerPed, CARRY_ANIM.dict, CARRY_ANIM.anim, -1, CARRY_FLAGS, 1.0, INSTANT_BLEND)
    end

    rodGeneration = rodGeneration + 1
    isFishingRodEquipped = true
    m.state = STATE.IDLE

    isInFrontOfWater = m.WaterCheck(playerPed)
    hasBaitInInventory = m.HasBait()

    m:EmitServer('spawnFishingRod')

    surroundingsThread()
    fishingRodEquippedThread()
end

local function yankPed()
    local playerPed = CPlayer().Ped
    ApplyForceToEntity(playerPed, 1, YANK_FORCE.x, YANK_FORCE.y, YANK_FORCE.z, 0.0, 0.0, 0.0, 0, true, false, true, false, true)
end

function m.TidyFish()
    m.state = STATE.LANDING

    local playerPed = CPlayer().Ped

    local waitedFrom <const> = GetGameTimer()
    while landed == nil and m.state == STATE.LANDING and GetGameTimer() - waitedFrom < LANDED_WAIT do
        Wait(0)
    end

    if m.state ~= STATE.LANDING then
        return
    end

    if landed and hasCustomAnims() and m.GetFishVisual and m.GetFishVisual(landed) then
        m.LineReel(true, landed)

        Wait(math.max(0, m.GetReelFishDuration() - m.GetLand().grabAt))

        if m.state ~= STATE.LANDING then
            return
        end

        m.LandCatch(landed)

        if m.state == STATE.LANDING then
            m.state = STATE.IDLE
        end

        return
    end

    ClearPedTasks(playerPed)
    m.LineReel(landed and true or false)

    if landed == false then
        m.state = STATE.IDLE
        return
    end

    m.PlayFishingAnim(playerPed, TIDY_ANIM.dict, TIDY_ANIM.anim, TIDY_ANIM_DURATION, 11, 1.4)

    Wait(UNHOOK_SOUND_DELAY)
    if m.state == STATE.LANDING then
        m.EmitSound('unhook')
    end

    Wait(TIDY_ANIM_DURATION - UNHOOK_SOUND_DELAY)

    if m.state ~= STATE.LANDING then
        return
    end

    ClearPedTasks(playerPed)
    m.state = STATE.IDLE
end

function dropLine()
    if m.state == STATE.FIGHTING then
        endMinigame()
    end

    if LINE_OUT_STATES[m.state] then
        m:EmitServer('catchFishFailure')

        m.LineReel(m.state == STATE.FIGHTING and false or nil)
    end

    m.state = STATE.IDLE
end

local function stopFishing(instant)
    dropLine()

    local playerPed = CPlayer().Ped
    local blendOut <const> = instant and INSTANT_BLEND or 1.0

    if instant then
        local rod <const> = m.GetRodHandle(CPlayer().ServerID)

        if rod then
            SetEntityVisible(rod, false, false)
        end
    end

    for i = 1, #LINE_ANIMS do
        StopAnimTask(playerPed, LINE_ANIMS[i].dict, LINE_ANIMS[i].anim, blendOut)
    end

    m.LineClear()
end

function putRodAway()
    isFishingRodEquipped = false
    m:EmitServer('deleteFishingRod')
    stopFishing(true)
end

function dropRod()
    isFishingRodEquipped = false
    stopFishing(false)
    m:EmitServer('deleteFishingRod')
end

function m.OnMinigameGate(open)
    minigameGated = open == true
end

function m.OnMinigamePhase(phase)
    if MINIGAME_BUTTONS[phase] then
        minigamePhase = phase
    end

    if phase == 'reel' and m.state == STATE.FIGHTING then
        m.LineHooked()

        if hasCustomAnims() then
            local ped <const> = CPlayer().Ped
            fightCursor = 0.0
            fightBaseHeading = GetEntityHeading(ped)
            m.PlayFishingAnim(ped, FIGHT_ANIM.dict, FIGHT_ANIM.anim, -1, 1, 1.5)
        end
    end
end

function m.OnMinigameResult(outcome)
    if m.state ~= STATE.FIGHTING then
        return
    end

    endMinigame()
    fightBaseHeading = nil

    if outcome == 'caught' then
        m.state = STATE.LANDING
        landed = nil
        m:EmitServer('catchFish')
        m.TidyFish()
        return
    end

    m.state = STATE.IDLE
    ClearPedTasks(CPlayer().Ped)

    if outcome == 'snapped' then
        m:EmitServer('catchFishFailure')
        m.LineSnap()
        GAME.Notification("Vous avez ~r~cassé votre ligne~s~ !")
        yankPed()
        return
    end

    m:EmitServer('catchFishFailure')
    m.LineReel(false)
    GAME.Notification("Le poisson s'est ~r~échappé~s~ !")
end

m:OnNet('fishLanded', function(fishName)
    landed = fishName or false
end)

function m.OnFightInput(data)
    fightCursor = math.max(-1.0, math.min(1.0, tonumber(data.cursor) or 0.0))
end

m:OnNet('fishBite', function(difficulty, showTutorial)
    if m.state ~= STATE.WAITING then
        m:EmitServer('catchFishFailure')
        return
    end

    m.state = STATE.FIGHTING
    minigamePhase = 'strike'

    m.LineBite(difficulty)

    minigameGated = showTutorial == true

    inventory.SetInventoryOpenable(false)
    m.ShowMinigame(difficulty, showTutorial)
    inputForwardingThread()
end)

m:OnNet('speciesDiscovered', function(fish)
    m.ShowDiscovery(fish)
end)

local function drawRod()
    if IsPedSwimming(CPlayer().Ped) then
        GAME.Notification("Vous ne pouvez pas sortir votre canne en nageant.")
        return false
    end

    if IsPedInAnyVehicle(CPlayer().Ped, false) then
        GAME.Notification(i18n('property_in_vehicle'))
        return false
    end

    local weaponActive = weaponsMod.activeWeapon

    if weaponActive then
        weaponsMod.UnequipWeapon(weaponActive.name)
        weaponsMod:EmitServer('unequipped', weaponActive.name, weaponActive.uid, `REASON_UNKNOWN`)
    end

    takeRod()
    return true
end

m:OnNet("takeFishingRod", function()
    inventory.CloseInventory()

    if isFishingRodEquipped then
        putRodAway()
        return
    end

    drawRod()
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group ~= `fishing_fishing_rod` or netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID or not isFishingRodEquipped then
        return
    end

    isFishingRodEquipped = false
    stopFishing(false)
end)

weaponsMod:OnNet('equip', function()
    if not isFishingRodEquipped then
        return
    end

    isFishingRodEquipped = false
    m:EmitServer('deleteFishingRod')
    stopFishing(true)
end)

SEED.On('playerDied', function()
    if not isFishingRodEquipped then
        return
    end

    isFishingRodEquipped = false
    dropLine()
    m.LineClear()
    m:EmitServer('deleteFishingRod')
end)

SEED.On('playerEnteredVehicle', function()
    if not isFishingRodEquipped then
        return
    end

    dropRod()
end)

SEED.On('handcuffs:cuffed', function()
    if not isFishingRodEquipped then
        return
    end

    dropRod()
end)
