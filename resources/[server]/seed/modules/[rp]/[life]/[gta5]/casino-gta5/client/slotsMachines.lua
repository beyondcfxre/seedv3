--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local rageMenu = Modules.Get('rage-menu')

local AUDIO_BANKS <const> = { 'dlc_vinewood/casino_slot_machines_01', 'dlc_vinewood/casino_slot_machines_02', 'dlc_vinewood/casino_slot_machines_03' }

local drawInstructionalButtons = false
local isPlaying = false
local currentMachineCoords, currentSlotMachineEntity = nil, nil
local currentMachineReelsObjects = {}
local scaleformHandle = nil
local currentBetAmount = nil
local currentSlotMachineData = nil
local canAct = true
local currentBetBar = nil

local function getSlotsDict()
    return CPlayer.IsPedMale() and 'anim_casino_a@amb@casino@games@slots@male' or 'anim_casino_a@amb@casino@games@slots@female'
end

local function playSound(soundName)
    local playerPed = CPlayer().Ped
    PlaySoundFromEntity(-1, soundName, playerPed, currentSlotMachineData.audioRef, false, 20)
end

local function setMessage(message)
    AddTextEntry('slot_machine_message', message)
    BeginScaleformMovieMethod(scaleformHandle, 'SET_MESSAGE')
    BeginTextCommandScaleformString('slot_machine_message')
    EndTextCommandScaleformString()
    EndScaleformMovieMethod()
end

local function startAnim(animName, flags, waitForAnimToFinish, customPhase)
    local playerPed = CPlayer().Ped
    local dict <const> = getSlotsDict()
    local freeAnimDict = m.RequestAnimDict(dict)
    local machineCoords = GetEntityCoords(currentSlotMachineEntity)
    local machineRot = GetEntityRotation(currentSlotMachineEntity)
    local animCoords = GetAnimInitialOffsetPosition(dict, animName, machineCoords.x, machineCoords.y, machineCoords.z, machineRot.x, machineRot.y, machineRot.z, 0.01, 2)

    TaskPlayAnimAdvanced(playerPed, dict, animName, animCoords.x, animCoords.y, animCoords.z, 0.0, 0.0, GetEntityHeading(currentSlotMachineEntity), 8.0, -8.0, -1, flags)

    if waitForAnimToFinish then
        local started = GetGameTimer()
        while GetEntityAnimCurrentTime(playerPed, dict, animName) < (customPhase ~= nil and customPhase or 0.99) do
            if (GetGameTimer() - started) > 15000 then
                IO.Warn(('Slot machine anim timed out (%s, %.3f)'):format(animName, GetEntityAnimCurrentTime(playerPed, dict, animName)))
                break
            end

            Wait(0)
        end
    end

    freeAnimDict()
end

local function leaveSlotMachine()
    local exitAnim <const> = 'exit_left'

    startAnim(exitAnim, rageE.AF.TURN_OFF_COLLISION, true, 0.7)
    StopAnimTask(CPlayer().Ped, getSlotsDict(), exitAnim, 1.0)

    m:Emit('slotMachineLeft')
end

local function startIdleAnim()
    local idleVariation <const> = '_a'
    startAnim('base_idle' .. idleVariation, rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)
end

local function makeSpin()
    m:TriggerServerCallback('spinSlotMachine', function(errorCode, symbols, resultCode)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            return
        end

        canAct = false

        setMessage(CFG.SlotsMachineMessages.START)
        playSound('start_spin')
        playSound('spinning')
        PlayEntityAnim(currentSlotMachineEntity, 'pull_spin_a_slotmachine', getSlotsDict(), 4.0, false, false, false, 0.0, 8)
        startAnim('pull_spin_a', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, true, 0.5)
        startAnim('spinning_a', rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING)

        local speed <const> = 2.0
        local doneRotSymbols = {}
        local doneCount = 0
        local started = GetGameTimer()

        IO.Debug('Got symbols from server', Utils.StringSerializer(symbols))

        while true do
            Wait(0)

            for i = 1, #currentMachineReelsObjects do
                if not doneRotSymbols[i] then
                    local reelObject = currentMachineReelsObjects[i]

                    local reelObjectRot = GetEntityRotation(reelObject)
                    local newXRot = reelObjectRot.x + speed

                    SetEntityRotation(reelObject, newXRot, reelObjectRot.y, currentMachineCoords.w)

                    if (GetGameTimer() - started) > 2000 then
                        local symbolRot = m.ReelsSymbolsRotations[symbols[i]]

                        if newXRot >= symbolRot then
                            doneRotSymbols[i] = true
                            doneCount += 1

                            IO.Debug('Set final reel rot', symbols[i], symbolRot)
                            SetEntityRotation(reelObject, symbolRot, reelObjectRot.y, currentMachineCoords.w)
                        end
                    end
                end
            end

            if doneCount == #currentMachineReelsObjects then
                break
            end
        end

        m:EmitServer('getSlotMachineGains')

        if resultCode == m.SlotMachineResult.LOSE then
            setMessage(CFG.SlotsMachineMessages.LOSE)
            playSound('no_win')
            startAnim('lose_cruel_a', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, true)
        elseif resultCode == m.SlotMachineResult.WIN then
            setMessage(CFG.SlotsMachineMessages.WIN)
            playSound('small_win')
            startAnim('win_a', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, true)
        elseif resultCode == m.SlotMachineResult.JACKPOT then
            setMessage(CFG.SlotsMachineMessages.JACKPOT)
            playSound('jackpot')
            startAnim('win_big_a', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, true)
        end

        startIdleAnim()
        canAct = true
    end, currentBetAmount)
end

local function setBet(bet)
    currentBetAmount = bet

    if currentBetBar then
        currentBetBar:Caption(currentBetAmount)
    end

    BeginScaleformMovieMethod(scaleformHandle, 'SET_BET')
    ScaleformMovieMethodAddParamInt(currentBetAmount)
    EndScaleformMovieMethod()

    playSound(bet < CFG.MaxSlotsMachineBet and 'place_bet' or 'place_max_bet')
end

local function setLastWin(lastWin)
    BeginScaleformMovieMethod(scaleformHandle, 'SET_LAST_WIN')
    ScaleformMovieMethodAddParamInt(lastWin)
    EndScaleformMovieMethod()
end

local function openBetInputBox()
    local maxBet <const> = CFG.MaxSlotsMachineBet
    local inputBox = SEED.Classes.InputBox(i18n('casino_slots_bet_max', maxBet), { type = 'number' })

    inputBox:on('confirmed', function(result)
        if result <= 0 then return end
        if result > maxBet then
            GAME.Notification(i18n('casino_slots_max_bet', maxBet))
            return
        end

        inputBox:Close()

        if result ~= currentBetAmount then
            canAct = false

            startAnim('press_betone_a', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, true)
            startIdleAnim()
            setBet(result)

            canAct = true
        end
    end)
end

local function setupInstructionalButtons()
    drawInstructionalButtons = true

    local instructionalButtonsMgr = rageMenu.InstructionalButton.New()

    instructionalButtonsMgr:Add(i18n('layouts.words.leave'), m.LeaveControl)
    instructionalButtonsMgr:Add(i18n('casino_slots_spin'), m.MakeSpinControl)
    instructionalButtonsMgr:Add(i18n('casino_change_bet'), m.ChangeBetControl)

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    local drawBars = m.SetupBars()
    currentBetBar = GAME.TextTimerBar(i18n('casino_bet_amount'), currentBetAmount)

    m:Thread(function()
        while drawInstructionalButtons do
            if canAct then
                instructionalButtonsMgr:Draw()

                if IsControlJustReleased(0, m.LeaveControl) then
                    leaveSlotMachine()
                elseif IsControlJustReleased(0, m.MakeSpinControl) then
                    makeSpin()
                elseif IsControlJustReleased(0, m.ChangeBetControl) then
                    openBetInputBox()
                end
            end

            drawBars()
            currentBetBar:Draw(24.0)

            GAME.DisableAllAddonControlActions()

            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)

    return instructionalButtonsMgr
end

local function startEnterAnim()
    local playerPed = CPlayer().Ped

    SetPedCanLegIk(playerPed, false)
    SetPedLegIkMode(playerPed, 0)

    startAnim('enter_left', rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME, true)
    startIdleAnim()
end

local function getRenderTarget()
    local slotMachineModel = GetEntityModel(currentSlotMachineEntity)
    local renderTargetName = currentSlotMachineData.renderTargetName

    IO.Debug('Render target name', renderTargetName)

    if not IsNamedRendertargetRegistered(renderTargetName) then
        RegisterNamedRendertarget(renderTargetName)

        if not IsNamedRendertargetLinked(slotMachineModel) then
            LinkNamedRendertarget(slotMachineModel)
        end
    end

    return GetNamedRendertargetRenderId(renderTargetName)
end

local function startScaleform()
    local tempScaleformHandle = RequestScaleformMovie('SLOT_MACHINE')
    while not HasScaleformMovieLoaded(tempScaleformHandle) do
        IO.Debug('Waiting for scaleform to load ...')
        Wait(0)
    end

    local renderTarget = getRenderTarget()
    if not renderTarget then
        IO.Warn('Cannot get render target')
        return
    end

    scaleformHandle = tempScaleformHandle
    IO.Debug('Render target', renderTarget)

    setMessage(CFG.SlotsMachineMessages.WELCOME)
    setBet(CFG.DefaultSlotsMachineBet)
    setLastWin(0)

    BeginScaleformMovieMethod(scaleformHandle, 'SET_THEME')
    ScaleformMovieMethodAddParamInt(currentSlotMachineData.theme)
    EndScaleformMovieMethod()

    m:Thread(function()
        while isPlaying do
            Wait(0)

            SetScaleformFitRendertarget(scaleformHandle, true)
            SetTextRenderId(renderTarget)
            SetScriptGfxDrawOrder(4)
            SetScriptGfxDrawBehindPausemenu(true)
            DrawScaleformMovie(scaleformHandle, 0.401, 0.09, 0.805, 0.195, 255, 255, 255, 255, 0)
            SetTextRenderId(GetDefaultScriptRendertargetRenderId())
        end
    end)
end

local function setupMachineSlots()
    local model = currentSlotMachineData.reelModel

    local coords = GetOffsetFromCoordAndHeadingInWorldCoords(currentMachineCoords.x, currentMachineCoords.y, currentMachineCoords.z, currentMachineCoords.w, -0.115, 0.047, 0.906)
    currentMachineReelsObjects[1] = GAME.SpawnObject(model, coords, false)

    coords = GetOffsetFromCoordAndHeadingInWorldCoords(currentMachineCoords.x, currentMachineCoords.y, currentMachineCoords.z, currentMachineCoords.w, 0.005, 0.047, 0.906)
    currentMachineReelsObjects[2] = GAME.SpawnObject(model, coords, false)

    coords = GetOffsetFromCoordAndHeadingInWorldCoords(currentMachineCoords.x, currentMachineCoords.y, currentMachineCoords.z, currentMachineCoords.w, 0.125, 0.047, 0.906)
    currentMachineReelsObjects[3] = GAME.SpawnObject(model, coords, false)

    for i = 1, #currentMachineReelsObjects do
        local reelObject = currentMachineReelsObjects[i]

        if reelObject ~= 0 then
            FreezeEntityPosition(reelObject, true)
            SetEntityCollision(reelObject, false, false)
            SetEntityRotation(reelObject, 0.0, 0.0, currentMachineCoords.w, 2, true)

            IO.Debug(('Created reel object %d %d'):format(i, reelObject))
        end
    end
end

local function requestAudioBanks()
    for i = 1, #AUDIO_BANKS do
        local audioBank = AUDIO_BANKS[i]
        while not RequestScriptAudioBank(audioBank, false) do
            IO.Debug(('Loading %s audio bank ...'):format(audioBank))
            Wait(0)
        end
    end
end

local function releaseAudioBanks()
    for i = 1, #AUDIO_BANKS do
        local audioBank = AUDIO_BANKS[i]
        ReleaseNamedScriptAudioBank(audioBank)
        IO.Debug(('Released %s audio bank'):format(audioBank))
    end
end

local function getNearestCasinoId()
    local playerCoords = CPlayer().Coords

    for casinoId, casino in pairs(m.GetAllCasinos()) do
        if #(playerCoords - casino.insideCoords) <= 200.0 then
            return casinoId
        end
    end

    return nil
end

local function playSlotMachine(slotMachineEntity)
    local nearestCasinoId = getNearestCasinoId()
    if not nearestCasinoId then
        GAME.Notification(i18n('generic_error'))
        return
    end

    local slotMachineCoords = GetEntityCoords(slotMachineEntity)
    local slotMachineUniqueId = Utils.CoordsToUniqueId(slotMachineCoords.x, slotMachineCoords.y, slotMachineCoords.z)

    m:TriggerServerCallback('useSlotMachine', function(errorCode)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            return
        end

        local machineCoords = GetEntityCoords(slotMachineEntity)
        local machineHeading = GetEntityHeading(slotMachineEntity)

        currentMachineCoords = vec4(machineCoords.x, machineCoords.y, machineCoords.z, machineHeading)
        currentSlotMachineEntity = slotMachineEntity

        isPlaying = true

        currentSlotMachineData = m.SlotsMachinesData[GetEntityModel(slotMachineEntity)]

        requestAudioBanks()
        playSound('welcome_stinger')
        startScaleform()
        setupMachineSlots()
        startEnterAnim()
        setupInstructionalButtons()
    end, slotMachineUniqueId, nearestCasinoId)
end

m:On('slotMachineLeft', function()
    for i = 1, #currentMachineReelsObjects do
        local reelObject = currentMachineReelsObjects[i]
        IO.Debug(('Deleted reel object %d'):format(reelObject))
        GAME.DeleteEntity(reelObject)
    end

    table.wipe(currentMachineReelsObjects)

    releaseAudioBanks()

    drawInstructionalButtons = false
    currentMachineCoords = nil
    currentSlotMachineEntity = nil
    isPlaying = false
    currentBetAmount = nil
    canAct = true

    local playerPed = CPlayer().Ped
    SetPedCanLegIk(playerPed, true)
    SetPedLegIkMode(playerPed, 2)

    m:EmitServer('leftSlotMachine')
end)

SEED.On('playerDied', function()
    if not isPlaying then
        return
    end
    
    m:Emit('slotMachineLeft')
end)

m:OnStart(function()
    target.Model(m.SlotsMachinesModels, { distance = 1.5 }):AddOption(i18n('play'), 'dices')
        :on('select', function(ctx)
            if isPlaying then return end
            playSlotMachine(ctx.entity)
        end)
        :UnlockWhen(function()
            return not isPlaying, i18n('already_in_progress')
        end)
end)