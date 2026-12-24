--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')
local CFG = m:CFG()

local eco = Modules.Get('economy')

local paymentGateway = Modules.Get('payment-gateway-gta5')

local entityStreamer = Modules.Get('entity-streamer')

local target = Modules.Get('target')

local worldEditorMod = Modules.Get('world-editor')

local currentChipsZone = nil
local buyChipsList, tradeChipsList = nil, nil

local function chipsPriceDescription()
    local chipPrice = eco.SA(CFG.CasinoChipPrice, eco.AT.MIXED, true)
    return i18n('casino_chip_price', SEED.LocalizeCurrency(chipPrice, 'cash', true))
end

local function refreshChipsPrice()
    local chipsPriceDesc = chipsPriceDescription()

    if buyChipsList then
        buyChipsList:SetDescription(chipsPriceDesc)
    end

    if tradeChipsList then
        tradeChipsList:SetDescription(chipsPriceDesc)
    end
end

m:On('settingsInit', refreshChipsPrice)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'CasinoChipPrice') then
        refreshChipsPrice()
    end
end)

m.sharedPlayerDict = 'anim_casino_b@amb@casino@games@shared@player@'
m.sharedDealerDict = 'anim_casino_b@amb@casino@games@shared@dealer@'
m.dealerCamOffset = vec3(0.0, 0.05, 1.4)

local function tradeChips(amount)
    if not currentChipsZone then
        return
    end
    
    m:TriggerServerCallback('tradeChips', function(errorCode)
        if errorCode then
            GAME.Notification(m.Errors[errorCode])
            return
        end

        local totalPrice = math.floor(amount * eco.SA(CFG.CasinoChipPrice, eco.AT.MIXED, true))
        GAME.Notification(i18n('casino_chips_traded', amount, SEED.LocalizeCurrency(totalPrice, 'cash', true)))
    end, currentChipsZone.casinoId, amount)
end

local function buyChips(amount)
    if not currentChipsZone then
        return
    end

    local totalPrice = math.ceil(eco.SA(CFG.CasinoChipPrice, eco.AT.MIXED, true) * amount)

    paymentGateway.OpenPaymentMenu(totalPrice, true, m.chipsMenu, function(selectedMethod)
        if not selectedMethod then
            return
        end

        m:TriggerServerCallback('buyChips', function(errorCode)
            if errorCode then
                GAME.Notification(m.Errors[errorCode])
                return
            end

            GAME.Notification(i18n('casino_chips_bought', amount, SEED.LocalizeCurrency(totalPrice, 'cash', true)))
        end, currentChipsZone.casinoId, selectedMethod, amount)
    end, true, false)
end

m:OnStart(function()
    m.chipsMenu = SEED.Classes.xMenu('chips_menu', i18n('cashier'), i18n('actions'), true, true)

    m.chipsMenu:on('open', function()
        currentChipsZone.zone:PauseHelp()
    end)

    m.chipsMenu:on('close', function(_, goingToMenu)
        if goingToMenu then return end

        currentChipsZone.zone:ResumeHelp()
        currentChipsZone = nil
    end)

    local chipsPriceDesc = chipsPriceDescription()

    local valuesPerIndexes = { 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 500 }

    local buyChipsListIndex = 1
    local buyList = { i18n('manual') }

    for i = 1, #valuesPerIndexes do
        buyList[#buyList + 1] = valuesPerIndexes[i]
    end

    buyChipsList = m.chipsMenu:AddList(i18n('casino_buy_chips'), buyList, chipsPriceDesc):SetIcon('coins')

    buyChipsList:on('listChange', function(listIndex)
        buyChipsListIndex = listIndex
    end)

    buyChipsList:on('buttonPress', function()
        if buyChipsListIndex == 1 then
            local inputBox = SEED.Classes.InputBox(i18nU('amount'), { type = 'number' })

            inputBox:on('confirmed', function(result)
                inputBox:Close()

                if result == 0 then return end
                buyChips(result)
            end)
        else
            buyChips(valuesPerIndexes[buyChipsListIndex - 1])
        end
    end)

    local tradeChipsListIndex = 1
    local tradeList = { i18n('all'), i18n('manual') }

    for i = 1, #valuesPerIndexes do
        tradeList[#tradeList + 1] = valuesPerIndexes[i]
    end

    tradeChipsList = m.chipsMenu:AddList(i18n('casino_convert_chips'), tradeList, chipsPriceDesc):SetIcon('arrow-left-right')

    tradeChipsList:on('listChange', function(listIndex)
        tradeChipsListIndex = listIndex
    end)

    tradeChipsList:on('buttonPress', function()
        if tradeChipsListIndex == 1 then
            if not currentChipsZone then
                return
            end
            
            m:TriggerServerCallback('tradeAllChips', function(errorCode, tradedChipsAmount)
                if errorCode then
                    GAME.Notification(m.Errors[errorCode])
                    return
                end

                local totalPrice = math.floor(tradedChipsAmount * eco.SA(CFG.CasinoChipPrice, eco.AT.MIXED, true))
                GAME.Notification(i18n('casino_chips_traded', tradedChipsAmount, SEED.LocalizeCurrency(totalPrice, 'cash', true)))
            end, currentChipsZone.casinoId)
        elseif tradeChipsListIndex == 2 then
            local inputBox = SEED.Classes.InputBox(i18nU('amount'), { type = 'number' })

            inputBox:on('confirmed', function(result)
                inputBox:Close()

                if result == 0 then return end
                tradeChips(result)
            end)
        elseif tradeChipsListIndex >= 3 then
            tradeChips(valuesPerIndexes[tradeChipsListIndex - 2])
        end
    end)
end)

function m.SpawnCasinoChips(casino)
    casino.chipsPed = entityStreamer.StreamableEntity(rageE.EntityType.Ped, casino.chipsPedModel, casino.chipsPedCoords)

    casino.chipsPed:on('streamedIn', function(pedHandle)
        SetPedCanLegIk(pedHandle, false)
        SetPedLegIkMode(pedHandle, 0)
        SetEntityCollision(pedHandle, false)
        SetBlockingOfNonTemporaryEvents(pedHandle, true)
        SetEntityInvincible(pedHandle, true)

        local dict <const> = 'anim@amb@casino@peds@'
        local freeAnimDict = m.RequestAnimDict(dict)
        TaskPlayAnim(pedHandle, dict, 'anim_amb_prop_human_seat_bar_female_elbows_on_bar_idle_d_v2', 8.0, -8.0, -1, 1)
        freeAnimDict()

        FreezeEntityPosition(pedHandle, true)
    end)

    casino.chipsZone = target.Circle({ coords = casino.chipsPedCoords.xyz, radius = 2.0 }, { helpText = i18n('casino_talk_cashier') })

    local zone <const> = casino.chipsZone

    zone:OnControl('context_primary', 'released', function()
        currentChipsZone = { casinoId = casino.id, zone = zone }
        m.chipsMenu:Show(true)
    end)
end

function m.DestroyCasinoChips(casino)
    if currentChipsZone and currentChipsZone.casinoId == casino.id then
        m.chipsMenu:Show(false, false)
        currentChipsZone = nil
    end

    if casino.chipsPed then
        casino.chipsPed:Delete()
        casino.chipsPed = nil
    end

    if casino.chipsZone then
        casino.chipsZone:Destroy()
        casino.chipsZone = nil
    end
end