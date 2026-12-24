--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local chipBar = nil

local animDictRequests = {}

function m.RequestAnimDict(dict)
    animDictRequests[dict] = (animDictRequests[dict] or 0) + 1
    GAME.RequestAnimDict(dict)

    local freed = false

    return function()
        if freed then
            return
        end

        freed = true

        local requests = (animDictRequests[dict] or 1) - 1
        animDictRequests[dict] = requests > 0 and requests or nil

        if requests <= 0 then
            RemoveAnimDict(dict)
        end
    end
end

local TABLE_FLOOR_NEAR_DISTANCE <const> = 20.0
local TABLE_FLOOR_TIMEOUT <const> = 10000

function m.PlaceTableOnceFloorLoaded(objectHandle, coords, tryPlace)
    local nearSince = nil

    while DoesEntityExist(objectHandle) and not tryPlace() do
        if #(CPlayer().Coords - coords) > TABLE_FLOOR_NEAR_DISTANCE then
            nearSince = nil
        elseif not nearSince then
            nearSince = GetGameTimer()
        elseif GetGameTimer() - nearSince > TABLE_FLOOR_TIMEOUT then
            break
        end

        Wait(250)
    end

    return DoesEntityExist(objectHandle)
end

function m.SetDealerVariation(ped, variationIndex)
    local pedModel = GetEntityModel(ped)
    local variation = m.DealerVariations[pedModel][variationIndex]

    if not variation then
        variation = m.DealerVariations[pedModel][1]
        IO.Debug(('Variation %d does not exist for model %d -> fallback to first one'):format(variationIndex, pedModel))
    end

    for i = 1, #variation.vars do
        local component = variation.vars[i]
        SetPedComponentVariation(ped, component[1], component[2], component[3], component[4])
    end

    if variation.customVoiceName then
        SetAmbientVoiceNameHash(ped, variation.customVoiceName)
    end
end

function m.StartDealerAnim(dealerPed, dict, animName, flags, doneCb)
    local freeDealerAnimDict = m.RequestAnimDict(dict)

    TaskPlayAnim(dealerPed, dict, animName, 8.0, -8.0, -1, flags)

    if doneCb then
        m:Thread(function()
            local giveUpAt <const> = GetGameTimer() + 1000
            local started, progress = false, 0.0

            while DoesEntityExist(dealerPed) do
                if IsEntityPlayingAnim(dealerPed, dict, animName, 3) then
                    started = true
                    progress = GetEntityAnimCurrentTime(dealerPed, dict, animName)

                    if progress >= 0.99 then
                        break
                    end
                elseif started or GetGameTimer() > giveUpAt then
                    break
                end

                Wait(0)
            end

            if started and progress >= 0.9 and DoesEntityExist(dealerPed) then
                doneCb()
            end
        end)
    end

    freeDealerAnimDict()
end

function m.PlayDealerSpeech(dealerPed, speechName)
    PlayPedAmbientSpeechNative(dealerPed, speechName, 'SPEECH_PARAMS_FORCE_NORMAL_CLEAR')
end

function m.StartPlayerAnimBasedOnChair(tableEntity, dict, animName, chairIndex, flags, phaseToWaitFor)
    local playerPed = CPlayer().Ped
    local chairCoords, chairRot = m.GetTableChairCoordsAndRot(tableEntity, chairIndex)
    local realChairHeading = chairRot.z - 90.0
    local freeAnimDict = m.RequestAnimDict(dict)
    local animCoords = GetAnimInitialOffsetPosition(dict, animName, chairCoords.x, chairCoords.y, chairCoords.z, chairRot.x, chairRot.y, chairRot.z, 0.01, 2)

    TaskPlayAnimAdvanced(playerPed, dict, animName, animCoords.x, animCoords.y, animCoords.z, 0.0, 0.0, realChairHeading, 8.0, -8.0, -1, flags)

    if phaseToWaitFor then
        while GetEntityAnimCurrentTime(playerPed, dict, animName) < phaseToWaitFor do
            Wait(0)
        end
    end

    freeAnimDict()
end

function m.GetChipModelFromAmount(amount)
    if amount >= 50 and amount < 100 then
        return `vw_prop_chip_50dollar_x1`
    elseif amount >= 100 and amount < 500 then
        return `vw_prop_chip_100dollar_x1`
    elseif amount >= 500 and amount < 1000 then
        return `vw_prop_chip_500dollar_x1`
    elseif amount >= 1000 and amount < 2000 then
        return `vw_prop_plaq_1kdollar_x1`
    elseif amount >= 2000 and amount < 6000 then
        return `vw_prop_plaq_5kdollar_x1`
    elseif amount >= 6000 and amount < 10000 then
        return `vw_prop_plaq_5kdollar_st`
    elseif amount >= 10000 and amount < 20000 then
        return `vw_prop_plaq_10kdollar_x1`
    elseif amount >= 20000 then
        return `vw_prop_plaq_10kdollar_st`
    end

    return `vw_prop_chip_10dollar_x1`
end

function m.IsDealerMale(dealerPed)
    return GetEntityModel(dealerPed) == `s_m_y_casino_01`
end

function m.GetTableChairCoordsAndRot(tableEntity, chairIndex)
    local chairBoneIndex = GetEntityBoneIndexByName(tableEntity, ('Chair_Base_0%d'):format(chairIndex))
    local chairCoords = GetEntityBonePosition_2(tableEntity, chairBoneIndex)
    local chairRot = GetEntityBoneRotation(tableEntity, chairBoneIndex)

    return chairCoords, chairRot
end

function m.RequestAudioBank()
    local audioBank <const> = 'DLC_VINEWOOD/CASINO_GENERAL'
    while not RequestScriptAudioBank(audioBank, false) do
        Wait(0)
    end

    return function()
        ReleaseNamedScriptAudioBank(audioBank)
    end
end

function m.GetChipSoundNameFromAmount(amount)
    if amount >= 50 and amount < 100 then
        return 'DLC_VW_CHIP_BET_SML_SINGLE'
    elseif amount >= 100 and amount < 500 then
        return 'DLC_VW_CHIP_BET_SML_SINGLE'
    elseif amount >= 500 and amount < 1000 then
        return 'DLC_VW_CHIP_BET_SML_SINGLE'
    elseif amount >= 1000 and amount < 2000 then
        return 'DLC_VW_CHIP_BET_LRG_SINGLE'
    elseif amount >= 2000 and amount < 6000 then
        return 'DLC_VW_CHIP_BET_LRG_SINGLE'
    elseif amount >= 6000 and amount < 10000 then
        return 'DLC_VW_CHIP_BET_LRG_LARGE'
    elseif amount >= 10000 and amount < 20000 then
        return 'DLC_VW_CHIP_BET_LRG_SINGLE'
    elseif amount >= 20000 then
        return 'DLC_VW_CHIP_BET_LRG_LARGE'
    end

    return 'DLC_VW_CHIP_BET_SML_SINGLE'
end

function m.GetNearestTable(tableModels, coords)
    local tableEntity = nil

    for i = 1, #tableModels do
        local object = GetClosestObjectOfType(coords.x, coords.y, coords.z, 5.0, tableModels[i], false)

        if object ~= 0 then
            tableEntity = object
            break
        end
    end

    return tableEntity
end

function m.StartDealerIdleAnim(dealerPed)
    m.StartDealerAnim(dealerPed, m.sharedDealerDict, m.IsDealerMale(dealerPed) and 'idle' or 'female_idle', rageE.AF.LOOPING)
end

function m.SetupDealer(dealerPed, variation, ignoreIdleAnim)
    FreezeEntityPosition(dealerPed, true)
    SetBlockingOfNonTemporaryEvents(dealerPed, true)
    SetEntityInvincible(dealerPed, true)
    SetPedCanLegIk(dealerPed, false)
    SetPedLegIkMode(dealerPed, 0)

    m.SetDealerVariation(dealerPed, variation)

    if not ignoreIdleAnim then
        m.StartDealerIdleAnim(dealerPed)
    end
end

function m.WaitForSynchronizedScene(scene)
    while GetSynchronizedScenePhase(scene) < 0.99 do
        Wait(0)
    end
end

function m.GetPlayerAnimIdAsDealerFromChairIndex(chairIndex)
    local animPlayerId = nil

    if chairIndex == 4 then
        animPlayerId = '01'
    elseif chairIndex == 3 then
        animPlayerId = '02'
    elseif chairIndex == 2 then
        animPlayerId = '03'
    elseif chairIndex == 1 then
        animPlayerId = '04'
    end

    return animPlayerId
end

function m.CreateDealerCam(tableEntity)
    local tableCoords = GetEntityCoords(tableEntity)
    local tableHeading = GetEntityHeading(tableEntity)
    local coords = GetOffsetFromCoordAndHeadingInWorldCoords(tableCoords.x, tableCoords.y, tableCoords.z, tableHeading, m.dealerCamOffset.x, m.dealerCamOffset.y, m.dealerCamOffset.z)
    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

    SetCamCoord(cam, coords.x, coords.y, coords.z)
    SetCamRot(cam, -75.0, 0.0, tableHeading)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, false)

    return cam
end

function m.CleanChipDelete(chipObject)
    m:Thread(function()
        while GetEntityAlpha(chipObject) > 0 do
            SetEntityAlpha(chipObject, GetEntityAlpha(chipObject) - 10)
            Wait(0)
        end

        GAME.DeleteEntity(chipObject)
    end)
end

function m.GetPlayerChipsAmount(notFormatted)
    local playerInventory = CPlayer.GetCharacterInventory()
    if not playerInventory then
        return 0
    end

    local invItems = playerInventory.items

    for i = 1, #invItems do
        local invItem = invItems[i]
        if invItem.name == 'casino_chips' then
            return not notFormatted and SEED.LocalizeCurrency(invItem.amount, 'casino_chips') or invItem.amount
        end
    end

    return 0
end

function m.SetupBars(nextTimer)
    local timerBar, remainingMilliseconds = nil, nil
    local showTimerBar = false

    if nextTimer ~= nil then
        remainingMilliseconds = nextTimer - GetGameTimer()
        timerBar = GAME.TextTimerBar(i18n('time'), Utils.FormatTimeToTimer(remainingMilliseconds))
    end

    chipBar = GAME.TextTimerBar(i18n('chips'), SEED.LocalizeCurrency(m.GetPlayerChipsAmount(), 'casino_chips', false), 'success')

    return function(updatedNextTimer)
        if timerBar then
            showTimerBar = remainingMilliseconds >= 1000

            if showTimerBar then
                timerBar:Caption(Utils.FormatTimeToTimer(remainingMilliseconds))
                timerBar:Color(remainingMilliseconds > 10000 and 'default' or 'danger')
                timerBar:Draw(14.0)
            end

            if updatedNextTimer then
                remainingMilliseconds = updatedNextTimer - GetGameTimer()
            else
                remainingMilliseconds = 0
            end
        end

        chipBar:Draw(showTimerBar and 24.0 or 14.0)
    end
end

local function refreshChipBar()
    if not chipBar then return end
    chipBar:Caption(m.GetPlayerChipsAmount())
end

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on('itemAdded', function(invItem)
        if invItem.name ~= 'casino_chips' then
            return
        end

        refreshChipBar()
    end)

    inventory:on('itemRemoved', function(invItem)
        if invItem.name ~= 'casino_chips' then
            return
        end

        refreshChipBar()
    end)

    inventory:on('item:amountUpdated', function(invItem, amount, oldAmount)
        if invItem.name ~= 'casino_chips' then
            return
        end

        refreshChipBar()
    end)
end)