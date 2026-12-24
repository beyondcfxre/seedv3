--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('bar')
local CFG = s:Get('cfg')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local DANCERS <const> = CFG.dancers
local PRIVATE <const> = CFG.privateDance

local ERRORS <const> = {
    [0x1] = 'generic_error',
    [0x2] = 'poledance_stage_dance_wait',
    [0x3] = 'not_enough_money',
    [0x4] = 'not_enough_perms',
    [0x5] = 'too_far',
    [0x6] = 'poledance_dancer_off',
}

local PRIVATE_ERRORS <const> = {
    [0x2] = 'poledance_private_dance_wait',
}

local TIP_ERRORS <const> = {
    [0x7] = 'poledance_tip_show_only',
    [0x8] = 'poledance_tip_no_cash',
    [0x9] = 'poledance_tip_wait',
}

local PRIVATE_TIP_ERRORS <const> = {
    [0x8] = 'poledance_tip_no_cash',
    [0x9] = 'poledance_tip_wait',
}

local SHOW_REACH <const> = 30.0

local syncScene = -1

local function stopDance()
    ClearPedTasks(CPlayer().Ped)
    if syncScene ~= -1 then
        NetworkStopSynchronisedScene(syncScene)
        syncScene = -1

        m:EmitServer("stopPoleDance")
    end
end

local function startDance(pos)
    m:EmitServer("permissionToDance")
    local randomDance = math.random(1, 3)
    local dict = ("mini@strip_club@pole_dance@pole_dance%s"):format(randomDance)
    local freeAnimDict = GAME.RequestAnimDict(dict)
    syncScene = NetworkCreateSynchronisedScene(
        pos.x, pos.y, pos.z,
        0.0, 0.0, 0.0,
        rageE.EulerRotOrder.YXZ,
        false,
        true,
        1.0,
        0.0,
        1.3
    )
    NetworkAddPedToSynchronisedScene(
        PlayerPedId(),
        syncScene,
        dict,
        ("pd_dance_0%s"):format(randomDance),
        1.5,
        -4.0,
        1,
        0,
        1000.0,
        0
    )
    NetworkStartSynchronisedScene(syncScene)
    freeAnimDict()

    m:Thread(function()
        while syncScene ~= -1 do
            if #(GetEntityCoords(CPlayer().Ped) - pos) > CFG.triggerRadius + 2 then
                stopDance()
                break
            end
            Wait(500)
        end
    end)
end

local function notifyError(error, errors)
    GAME.Notification(i18n(errors and errors[error] or ERRORS[error] or 'generic_error'))
end

local function formatPrice(price)
    return Utils.Math.GroupDigits(price)
end

local function formatRemaining(ms)
    local seconds = math.max(0, math.ceil(ms / 1000))
    return ('%d:%02d'):format(seconds // 60, seconds % 60)
end

local function getCashAmount()
    local inventory = CPlayer.GetCharacterInventory()
    local cash = inventory and inventory:GetItem('cash')
    return cash and cash.amount or 0
end

local dancersState = { poles = {}, booths = {}, privatePoles = {}, bars = {} }

local polesById = {}

local boothsById = {}

local servicesMenu = nil

local privateDanceMenu = nil

local function setPoleState(poleId, state)
    local running = (state.remainingMs or 0) > 0
    state.endsAt = running and GetGameTimer() + state.remainingMs or nil
    state.levelAt = running and GetGameTimer() - (state.levelMs or 0) or nil
    dancersState.poles[poleId] = state
end

local function setPrivateDance(store, id, state)
    local now = GetGameTimer()
    state.endsAt = now + state.remainingMs
    state.danceAt = type(state.danceMs) == 'number' and now - state.danceMs or nil
    state.changeAt = type(state.changeMs) == 'number' and now - state.changeMs or nil
    state.toplessAt = type(state.toplessInMs) == 'number' and now + state.toplessInMs or nil
    store[id] = state
end

local function setBoothDance(boothId, state)
    setPrivateDance(dancersState.booths, boothId, state)
end

local refreshInFlight = false
local refreshAgainAfterFlight = false
local refreshPendingCbs = {}
local refreshNextCbs = {}

function s.RefreshDancers(cb)
    if refreshInFlight then
        refreshAgainAfterFlight = true
        if cb then
            refreshNextCbs[#refreshNextCbs + 1] = cb
        end
        return
    end

    if cb then
        refreshPendingCbs[#refreshPendingCbs + 1] = cb
    end

    refreshInFlight = true
    refreshAgainAfterFlight = false

    m:EmitServerCb('getDancers', function(state)
        refreshInFlight = false
        local ok = type(state) == 'table'

        if ok then
            dancersState.bars = state.bars or {}
            dancersState.poles = {}
            for poleId, poleState in pairs(state.poles or {}) do
                setPoleState(poleId, poleState)
            end

            dancersState.booths = {}
            for boothId, dance in pairs(state.booths or {}) do
                setBoothDance(boothId, dance)
            end

            dancersState.privatePoles = {}
            for poleId, dance in pairs(state.privatePoles or {}) do
                setPrivateDance(dancersState.privatePoles, poleId, dance)
            end

            for _, pole in pairs(polesById) do
                pole:RefreshDancer()
            end

            for _, booth in pairs(boothsById) do
                booth:RefreshShow()
            end
        end

        local cbs = refreshPendingCbs
        refreshPendingCbs = {}
        for i = 1, #cbs do
            cbs[i](ok)
        end

        if refreshAgainAfterFlight then
            refreshAgainAfterFlight = false
            refreshPendingCbs = refreshNextCbs
            refreshNextCbs = {}
            s.RefreshDancers()
        end
    end)
end

local refreshQueued = false

local function queueRefresh()
    if refreshQueued then
        return
    end

    refreshQueued = true
    m:Thread(function()
        Wait(150)
        refreshQueued = false
        s.RefreshDancers()
    end)
end

function s.CanManageBar(barId)
    local bar = dancersState.bars[barId]
    return bar ~= nil and bar.canManage == true
end

local function getBarDancerPoles(barId)
    local poles = {}
    for _, pole in pairs(polesById) do
        if pole.dancer and pole.bar == barId then
            poles[#poles + 1] = pole
        end
    end

    table.sort(poles, function(a, b) return tostring(a.id) < tostring(b.id) end)
    return poles
end

function s.HasDancerPoles(barId)
    return #getBarDancerPoles(barId) > 0
end

local function setDancersActive(barId, poleId, active, cb)
    m:EmitServerCb('setDancersActive', function(err)
        if err then
            notifyError(err)
        end

        if cb then cb(err == nil) end
    end, barId, poleId, active)
end

function s.OpenServicesMenu(barId, parentMenu)
    s.RefreshDancers(function(ok)
        if not ok or not s.CanManageBar(barId) then
            notifyError(0x4)
            return
        end

        local bar = dancersState.bars[barId]

        servicesMenu:SetDisablePlayerControls(parentMenu == nil or parentMenu:GetDisablePlayerControls())
        servicesMenu:Reset()

        local priceInput = servicesMenu:AddInput(i18n('poledance_stage_dance_price'), tostring(bar.price), ('1 - %s $'):format(formatPrice(DANCERS.maxPrice))):SetIcon('banknote')
        priceInput:on('inputChange', function(text)
            local price = math.tointeger(tonumber(text))

            if not price or price < 1 or price > DANCERS.maxPrice then
                GAME.Notification(i18n('poledance_invalid_price', formatPrice(DANCERS.maxPrice)))
                priceInput:SetValue(tostring(bar.price))
                return
            end

            m:EmitServerCb('setStageDancePrice', function(err)
                if err then
                    notifyError(err)
                    priceInput:SetValue(tostring(bar.price))
                end
            end, barId, price)
        end)

        servicesMenu:AddSeparator(i18n('poledance_dancers'))

        local checkboxes = {}
        local poles = getBarDancerPoles(barId)

        local function setAll(active)
            setDancersActive(barId, nil, active, function(done)
                if not done then
                    return
                end

                for i = 1, #checkboxes do
                    checkboxes[i]:SetChecked(active)
                end
            end)
        end

        servicesMenu:AddButton(i18n('poledance_dancers_all_on')):SetIcon('power'):on('buttonPress', function()
            setAll(true)
        end)

        servicesMenu:AddButton(i18n('poledance_dancers_all_off')):SetIcon('power-off'):on('buttonPress', function()
            setAll(false)
        end)

        for i, pole in ipairs(poles) do
            local state = dancersState.poles[pole.id]
            local checkbox = servicesMenu:AddCheckbox(i18n('poledance_pole_n', i), state ~= nil and state.active == true):SetIcon('user')
            checkbox:on('checkboxChange', function(checked)
                setDancersActive(barId, pole.id, checked, function(done)
                    if not done then
                        checkbox:SetChecked(not checked)
                    end
                end)
            end)

            checkboxes[#checkboxes + 1] = checkbox
        end

        if parentMenu then
            parentMenu:SwitchTo(servicesMenu)
        else
            servicesMenu:Show(true)
        end
    end)
end

function s.HasPrivateBooths(barId)
    for _, booth in pairs(boothsById) do
        if booth.bar == barId then
            return true
        end
    end

    for _, pole in pairs(polesById) do
        if pole.privateBar == barId then
            return true
        end
    end

    return false
end

local function getBarServices(barId)
    return dancersState.bars[barId]
end

local function addPrivateDanceInput(label, icon, getValue, hint, min, max, invalidText, event, barId)
    local input = privateDanceMenu:AddInput(label, tostring(getValue()), hint):SetIcon(icon)
    input:on('inputChange', function(text)
        local value = math.tointeger(tonumber(text))

        if not value or value < min or value > max then
            GAME.Notification(invalidText)
            input:SetValue(tostring(getValue()))
            return
        end

        m:EmitServerCb(event, function(err)
            if err then
                notifyError(err)
                input:SetValue(tostring(getValue()))
            end
        end, barId, value)
    end)
end

function s.OpenPrivateDanceMenu(barId, parentMenu)
    s.RefreshDancers(function(ok)
        if not ok or not s.CanManageBar(barId) then
            notifyError(0x4)
            return
        end

        privateDanceMenu:SetDisablePlayerControls(parentMenu == nil or parentMenu:GetDisablePlayerControls())
        privateDanceMenu:Reset()

        addPrivateDanceInput(i18n('poledance_private_dance_price'), 'banknote', function()
            local bar = getBarServices(barId)
            return bar and bar.privateDancePrice or PRIVATE.price
        end, ('1 - %s $'):format(formatPrice(DANCERS.maxPrice)), 1, DANCERS.maxPrice,
            i18n('poledance_invalid_price', formatPrice(DANCERS.maxPrice)), 'setPrivateDancePrice', barId)

        addPrivateDanceInput(i18n('poledance_private_dance_seconds'), 'timer', function()
            local bar = getBarServices(barId)
            return bar and bar.privateDanceSeconds or PRIVATE.seconds
        end, ('%d - %d s'):format(PRIVATE.minSeconds, PRIVATE.maxSeconds), PRIVATE.minSeconds, PRIVATE.maxSeconds,
            i18n('poledance_invalid_duration', PRIVATE.minSeconds, PRIVATE.maxSeconds), 'setPrivateDanceSeconds', barId)

        if parentMenu then
            parentMenu:SwitchTo(privateDanceMenu)
        else
            privateDanceMenu:Show(true)
        end
    end)
end

local PublicPoledancePole = s.PublicPoledancePole

function PublicPoledancePole.New(baseNode, coords, dancer, dancerModel, bar, privateBar, dancerPromptDistance)
    local self = PublicPoledancePole:Adopt(baseNode)
    self.coords = coords
    self.privateBar = type(privateBar) == 'string' and privateBar ~= '' and privateBar or nil
    self.dancer = dancer == true and not self.privateBar
    self.dancerModel = type(dancerModel) == 'string' and dancerModel ~= '' and dancerModel or PublicPoledancePole.DEFAULT_DANCER_MODEL
    self.bar = type(bar) == 'string' and bar ~= '' and bar or nil
    self.dancerPromptDistance = PublicPoledancePole.ReadDancerPromptDistance(dancerPromptDistance)
    self.npcToken = 0
    self.playToken = 0

    polesById[self.id] = self
    self:RefreshDancer()

    if self.privateBar and not dancersState.bars[self.privateBar] then
        queueRefresh()
    end

    return self
end

local otherPoleDancers = {}

local function canDanceOn(poleId)
    if syncScene ~= -1 then
        return true
    end

    for _, id in pairs(otherPoleDancers) do
        if id == poleId then
            return false
        end
    end

    return true
end

function PublicPoledancePole:SpawnZone()
    if self.privateBar then
        self:SpawnPrivateZone()
        return
    end

    local zone = target.Circle({ coords = self.coords, radius = CFG.triggerRadius }, { mode = 'prompt' })

    zone:AddOptions({
        {
            label = function()
                return i18n(syncScene ~= -1 and 'poledance_stop_dance_option' or 'poledance_dance_option')
            end,
            icon = 'music',
            showWhen = function()
                return canDanceOn(self.id)
            end,
            onSelect = function()
                if syncScene ~= -1 then
                    stopDance()
                else
                    startDance(self.coords)
                end
            end,
        },
    })

    self.zone = zone
end

function PublicPoledancePole:DestroyZone()
    if not self.zone then
        return
    end

    if syncScene ~= -1 and #(GetEntityCoords(CPlayer().Ped) - self.coords) <= CFG.triggerRadius + 2 then
        stopDance()
    end

    self.zone:Destroy()
    self.zone = nil
end

function PublicPoledancePole:GetDancerState()
    if not self.dancer or not self.bar then
        return nil
    end

    return dancersState.poles[self.id]
end

function PublicPoledancePole:HasActiveDancer()
    if self.privateBar then
        return self:GetPrivateRemainingMs() > 0
    end

    local state = self:GetDancerState()
    return state ~= nil and state.active == true
end

function PublicPoledancePole:GetPrivateDanceState()
    return self.privateBar and dancersState.privatePoles[self.id] or nil
end

function PublicPoledancePole:GetPrivateRemainingMs()
    local state = self:GetPrivateDanceState()
    return state and math.max(0, math.floor(state.endsAt - GetGameTimer())) or 0
end

function PublicPoledancePole:IsPlayerPrivateClient()
    local state = self:GetPrivateDanceState()
    return state ~= nil and self:GetPrivateRemainingMs() > 0 and state.client == CPlayer().ServerID
end

function PublicPoledancePole:GetCashTipOptions(amounts, devAmounts, send, showWhen, lockedWhy)
    local all = {}

    for _, amount in ipairs(amounts) do
        all[#all + 1] = amount
    end

    if DEV == true then
        for _, amount in ipairs(devAmounts or {}) do
            all[#all + 1] = amount
        end
    end

    local options = {}

    for i, amount in ipairs(all) do
        options[i] = {
            label = i18n('poledance_tip_amount', SEED.LocalizeCurrency(amount, 'cash', true)),
            icon = 'banknote',
            showWhen = showWhen,
            unlockWhen = function()
                local reason = lockedWhy and lockedWhy()
                if reason then
                    return false, reason
                end

                if self.tipLockedUntil and GetGameTimer() < self.tipLockedUntil then
                    return false, i18n('poledance_tip_wait')
                end

                if getCashAmount() < amount then
                    return false, i18n('poledance_tip_no_cash')
                end

                return true
            end,
            onSelect = function()
                send(amount)
            end,
        }
    end

    return options
end

function PublicPoledancePole:SendTip(event, errors, cooldownMs, amount)
    if self.tipping then
        return
    end

    self.tipping = true
    m:EmitServerCb(event, function(err)
        self.tipping = false

        if err then
            notifyError(err, errors)
            return
        end

        self.tipLockedUntil = GetGameTimer() + cooldownMs
    end, self.id, amount)
end

function PublicPoledancePole:GetPrivateTipOptions()
    local tips = DANCERS.privateTips

    local function isClient()
        return self:IsPlayerPrivateClient()
    end

    local function isDevClient()
        return DEV == true and self:IsPlayerPrivateClient()
    end

    local options = self:GetCashTipOptions(tips.amounts, tips.devAmounts, function(amount)
        self:SendTip('tipPrivateDancer', PRIVATE_TIP_ERRORS, DANCERS.privateTips.cooldownMs, amount)
    end, isClient)

    options[#options + 1] = {
        label = function()
            local state = self:GetPrivateDanceState()
            return i18n('poledance_dev_tips', formatPrice(state and state.tips or 0), formatPrice(tips.toplessAt))
        end,
        icon = 'banknote',
        showWhen = isDevClient,
    }

    options[#options + 1] = {
        label = function()
            return i18n('poledance_dev_remaining', formatRemaining(self:GetPrivateRemainingMs()))
        end,
        icon = 'timer',
        showWhen = isDevClient,
    }

    return options
end

function PublicPoledancePole:SpawnPrivateZone()
    local zone = target.Circle({ coords = self.coords, radius = math.max(CFG.triggerRadius, PRIVATE.promptRadius) }, { mode = 'prompt' })

    local function isNotClient()
        return not self:IsPlayerPrivateClient()
    end

    local function mayDance()
        return isNotClient() and canDanceOn(self.id)
    end

    local options = {
        {
            label = function()
                return i18n(syncScene ~= -1 and 'poledance_stop_dance_option' or 'poledance_dance_option')
            end,
            icon = 'music',
            showWhen = mayDance,
            unlockWhen = function()
                if self:GetPrivateRemainingMs() > 0 then
                    return false, i18n('poledance_private_dance_wait')
                end

                return true
            end,
            onSelect = function()
                if syncScene ~= -1 then
                    stopDance()
                else
                    startDance(self.coords)
                end
            end,
        },
        {
            label = function()
                local remainingMs = self:GetPrivateRemainingMs()
                if remainingMs > 0 then
                    return i18n('poledance_private_dance_running', formatRemaining(remainingMs))
                end

                return i18n('poledance_private_dance')
            end,
            icon = 'sparkles',
            showWhen = isNotClient,
            onSelect = function()
                if self:GetPrivateRemainingMs() > 0 then
                    notifyError(0x2, PRIVATE_ERRORS)
                    return
                end

                self:OrderPrivateDance()
            end,
        },
    }

    for _, option in ipairs(self:GetPrivateTipOptions()) do
        options[#options + 1] = option
    end

    zone:AddOptions(options)

    self.zone = zone
end

function PublicPoledancePole:OrderPrivateDance()
    local bar = dancersState.bars[self.privateBar]
    local price = bar and bar.privateDancePrice or PRIVATE.price

    Modules.Get('payment-gateway-gta5').OpenPaymentMenu(price, true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        m:EmitServerCb('orderPrivatePoleDance', function(err)
            if not err then
                return
            end

            if err == 0x2 then
                s.RefreshDancers()
            end

            notifyError(err, PRIVATE_ERRORS)
        end, self.id, paymentMethod)
    end)
end

function PublicPoledancePole:GetShowRemainingMs()
    local state = self:GetDancerState()
    return state and state.endsAt and math.max(0, math.floor(state.endsAt - GetGameTimer())) or 0
end

function PublicPoledancePole:GetStageDancePrice()
    local bar = dancersState.bars[self.bar]
    return bar and bar.price or DANCERS.stageDancePrice
end

function PublicPoledancePole:GetShowLevel()
    local state = self:GetDancerState()
    if self:GetShowRemainingMs() <= 0 or not state then
        return 1, 0, 0
    end

    return state.level or 1, state.tips or 0, state.levelAt and math.max(0, math.floor(GetGameTimer() - state.levelAt)) or 0
end

function PublicPoledancePole:RefreshDancer()
    if self.privateBar then
        if not self.zone then
            self:SpawnZone()
        end

        if not self:HasActiveDancer() then
            self:DespawnDancer()
        elseif not self.npc then
            self:SpawnDancer()
        else
            self:PlayDancerState()
        end

        return
    end

    if self:HasActiveDancer() then
        self:DestroyZone()

        if not self.npc then
            self:SpawnDancer()
        else
            self:PlayDancerState()
        end
    else
        self:DespawnDancer()

        if not self.zone then
            self:SpawnZone()
        end
    end
end

function PublicPoledancePole:GetTipOptions()
    return self:GetCashTipOptions(DANCERS.tipAmounts, DANCERS.devTipAmounts, function(amount)
        self:SendTip('tipDancer', TIP_ERRORS, DANCERS.tipCooldownMs, amount)
    end, nil, function()
        if self:GetShowRemainingMs() <= 0 then
            return i18n('poledance_tip_show_only')
        end

        return nil
    end)
end

function PublicPoledancePole:GetDevShowOptions()
    local function isDev()
        return DEV == true
    end

    return {
        {
            label = function()
                local level, tips = self:GetShowLevel()
                return i18n('poledance_dev_tips', formatPrice(tips), formatPrice(level * DANCERS.tipsPerLevel))
            end,
            icon = 'banknote',
            showWhen = isDev,
        },
        {
            label = function()
                return i18n('poledance_dev_remaining', formatRemaining(self:GetShowRemainingMs()))
            end,
            icon = 'timer',
            showWhen = isDev,
        },
    }
end

function PublicPoledancePole:GetDancerInteractions()
    local interactions = {
        {
            label = function()
                local remainingMs = self:GetShowRemainingMs()
                if remainingMs > 0 then
                    return i18n('poledance_stage_dance_running', formatRemaining(remainingMs))
                end

                return i18n('poledance_stage_dance_order', formatPrice(self:GetStageDancePrice()))
            end,
            icon = 'sparkles',
            unlockWhen = function()
                if self:GetShowRemainingMs() > 0 then
                    return false, i18n('poledance_stage_dance_wait')
                end

                return true
            end,
            onSelect = function()
                self:OrderStageDance()
            end,
        },
    }

    for _, option in ipairs(self:GetTipOptions()) do
        interactions[#interactions + 1] = option
    end

    interactions[#interactions + 1] = {
        label = i18n('poledance_manage_services'),
        icon = 'settings',
        showWhen = function()
            return s.CanManageBar(self.bar)
        end,
        onSelect = function()
            s.OpenServicesMenu(self.bar)
        end,
    }

    for _, option in ipairs(self:GetDevShowOptions()) do
        interactions[#interactions + 1] = option
    end

    return interactions
end

function PublicPoledancePole:OrderStageDance()
    Modules.Get('payment-gateway-gta5').OpenPaymentMenu(self:GetStageDancePrice(), true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        m:EmitServerCb('orderStageDance', function(err, remainingMs)
            if not err then
                return
            end

            local state = self:GetDancerState()
            if err == 0x2 and state and type(remainingMs) == 'number' then
                state.endsAt = GetGameTimer() + remainingMs
            end

            notifyError(err)
        end, self.id, paymentMethod)
    end)
end

function PublicPoledancePole:SpawnDancer()
    self.npcToken = self.npcToken + 1
    local token = self.npcToken

    m:Thread(function()
        local first = DANCERS.danceDicts[1]
        local pos = self.coords
        local freeAnimDict = GAME.RequestAnimDict(first.dict)
        local start = GetAnimInitialOffsetPosition(first.dict, first.clip, pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, 0.0, 2)
        local startRotation = GetAnimInitialOffsetRotation(first.dict, first.clip, pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, 0.0, 2)
        freeAnimDict()

        if token ~= self.npcToken or not self:HasActiveDancer() then
            return
        end

        self.idlePose = vector4(start.x, start.y, start.z, startRotation.z)

        local interactions = self.privateBar and {} or self:GetDancerInteractions()
        local npc = Modules.Get('npcs').CreateLocalNpc(self.dancerModel, vector3(start.x, start.y, start.z + 1.0), startRotation.z, nil, interactions, self:GetDancerPromptDistance())
        npc.interactionTitle = i18n('poledance_dancer')
        self.npc = npc

        npc:on('streamedIn', function()
            self:PlayDancerState()
        end)

        if npc.pedHandle then
            self:PlayDancerState()
        end
    end)
end

function PublicPoledancePole:DespawnDancer()
    self.npcToken = self.npcToken + 1
    self.playToken = self.playToken + 1
    self:StopToplessLights()

    if self.scene then
        DisposeSynchronizedScene(self.scene)
        self.scene = nil
    end

    if self.npc then
        self.npc:Destroy()
        self.npc = nil
    end
end

function PublicPoledancePole:PlayScene(token, dict, clip, origin, heading, phase, rate)
    local freeAnimDict = GAME.RequestAnimDict(dict)
    local ped = self.npc and self.npc.pedHandle

    if token ~= self.playToken or not ped or not DoesEntityExist(ped) then
        freeAnimDict()
        return false
    end

    local scene = CreateSynchronizedScene(origin.x, origin.y, origin.z, 0.0, 0.0, heading, 2)
    FreezeEntityPosition(ped, false)
    TaskSynchronizedScene(ped, scene, dict, clip, 2.0, -2.0, 0, 0, 1000.0, 0)
    SetSynchronizedSceneLooped(scene, true)

    if phase and phase > 0 then
        SetSynchronizedScenePhase(scene, phase)
    end

    if rate and rate ~= 1.0 then
        SetSynchronizedSceneRate(scene, rate)
    end

    freeAnimDict()

    if self.scene then
        DisposeSynchronizedScene(self.scene)
    end
    self.scene = scene

    return true
end

function PublicPoledancePole:PlayLevelUpHalos(halos)
    local rig = DANCERS.haloRig
    local fadeMs = DANCERS.lightRig.fadeMs
    local pose = self.idlePose

    if not pose or #(pose.xyz - GetFinalRenderedCamCoord()) > SHOW_REACH then
        return
    end

    local heading = math.rad(pose.w)
    local rightX, rightY = math.cos(heading), math.sin(heading)

    m:Thread(function()
        local startedAt = GetGameTimer()
        local elapsed = 0

        while elapsed < halos.ms do
            local fade = math.min(1.0, elapsed / fadeMs, (halos.ms - elapsed) / fadeMs)
            local wave = math.sin(2.0 * math.pi * rig.passes * elapsed / halos.ms)

            for _, side in ipairs({ -1.0, 1.0 }) do
                local from = vector3(pose.x + rightX * rig.side * side, pose.y + rightY * rig.side * side, pose.z + rig.height)
                local along = rig.sweep * wave * side
                local towards = vector3(pose.x + rightX * along, pose.y + rightY * along, pose.z) - from
                local dir = towards / #towards

                DrawSpotLight(from.x, from.y, from.z, dir.x, dir.y, dir.z, 255, 255, 255, rig.distance, rig.brightness * fade, rig.hardness, rig.angle, rig.falloff)
            end

            Wait(0)
            elapsed = GetGameTimer() - startedAt
        end
    end)
end

function PublicPoledancePole:PlayLevelUpConfetti(jets)
    local confetti = DANCERS.confettiFx
    local pose = self.idlePose

    if not pose or jets < 1 or #(pose.xyz - GetFinalRenderedCamCoord()) > SHOW_REACH then
        return
    end

    m:Thread(function()
        local freePtfxAsset = GAME.RequestNamedPtfxAsset(confetti.asset)
        local heading = math.rad(pose.w)

        for i = 0, jets - 1 do
            local angle = heading + i * 2.0 * math.pi / jets
            UseParticleFxAsset(confetti.asset)
            StartParticleFxNonLoopedAtCoord(confetti.name, pose.x + math.cos(angle) * confetti.radius, pose.y + math.sin(angle) * confetti.radius, pose.z, 0.0, 0.0, 0.0, confetti.scale, false, false, false)
        end

        Wait(confetti.lifeMs)
        freePtfxAsset()
    end)
end

function PublicPoledancePole:PlayLevelUpSounds(sounds, endMs)
    local pose = self.idlePose

    if not sounds or not pose or #(pose.xyz - GetFinalRenderedCamCoord()) > DANCERS.soundRange then
        return
    end

    for _, sound in ipairs(sounds) do
        m:Thread(function()
            local startedAt = GetGameTimer()
            local bankLoaded = false

            if sound.bank then
                repeat
                    bankLoaded = RequestScriptAudioBank(sound.bank, false)
                    if not bankLoaded then Wait(50) end
                until bankLoaded or GetGameTimer() - startedAt > 3000
            end

            Wait(math.max(0, (sound.atEnd and endMs or sound.atMs or 0) - (GetGameTimer() - startedAt)))
            PlaySoundFromCoord(-1, sound.name, pose.x, pose.y, pose.z + 1.0, sound.set or '', false, DANCERS.soundRange, false)

            if bankLoaded then
                Wait(DANCERS.soundBankMs)
                ReleaseNamedScriptAudioBank(sound.bank)
            end
        end)
    end
end

function PublicPoledancePole:PlayLevelUp(level)
    local levelUp = PublicPoledancePole.GetStageLevelUp(level)
    if not levelUp then
        return
    end

    if levelUp.halos then
        self:PlayLevelUpHalos(levelUp.halos)
    end

    self:PlayLevelUpConfetti(levelUp.confetti or 0)
    self:PlayLevelUpLights(levelUp.lights)
    self:PlayLevelUpSounds(levelUp.sounds, levelUp.gesture and levelUp.gesture.ms or 0)
end

local function hueColour(hue)
    local h = (hue % 1.0) * 6.0
    local x = 1.0 - math.abs(h % 2.0 - 1.0)
    local r, g, b

    if h < 1.0 then r, g, b = 1.0, x, 0.0
    elseif h < 2.0 then r, g, b = x, 1.0, 0.0
    elseif h < 3.0 then r, g, b = 0.0, 1.0, x
    elseif h < 4.0 then r, g, b = 0.0, x, 1.0
    elseif h < 5.0 then r, g, b = x, 0.0, 1.0
    else r, g, b = 1.0, 0.0, x end

    return math.floor(r * 255), math.floor(g * 255), math.floor(b * 255)
end

local function drawLightShow(centre, show, elapsed, fade)
    local rig = DANCERS.lightRig
    local turn = elapsed / 1000 * rig.turnsPerSecond * 2.0 * math.pi
    local hue = elapsed / 1000 * rig.turnsPerSecond

    for i = 0, show.spots - 1 do
        local angle = turn + i * 2.0 * math.pi / show.spots
        local from = vector3(centre.x + math.cos(angle) * rig.spotRadius, centre.y + math.sin(angle) * rig.spotRadius, centre.z + rig.spotHeight)
        local towards = vector3(centre.x, centre.y, centre.z + rig.spotAimHeight) - from
        local dir = towards / #towards
        local r, g, b = 255, 255, 255

        if show.colours then
            r, g, b = hueColour(hue + i / show.spots)
        end

        DrawSpotLight(from.x, from.y, from.z, dir.x, dir.y, dir.z, r, g, b, rig.spotDistance, rig.spotBrightness * fade, rig.spotHardness, rig.spotAngle, rig.spotFalloff)
    end

    local orbHeight, orbRadius = show.orbHeight or rig.orbHeight, show.orbRadius or rig.orbRadius
    local orbIntensity = show.orbIntensity or rig.orbIntensity

    for i = 0, show.orbs - 1 do
        local angle = -turn * 1.5 + i * 2.0 * math.pi / show.orbs
        local r, g, b = hueColour(hue + 0.5 + i / show.orbs)

        DrawLightWithRange(centre.x + math.cos(angle) * orbRadius, centre.y + math.sin(angle) * orbRadius, centre.z + orbHeight, r, g, b, rig.orbRange, orbIntensity * fade)
    end

    if show.strobe and elapsed < rig.strobeMs and math.floor(elapsed / 1000 * rig.strobeHz * 2.0) % 2 == 0 then
        DrawLightWithRange(centre.x, centre.y, centre.z + rig.strobeHeight, 255, 255, 255, rig.strobeRange, rig.strobeIntensity)
    end
end

function PublicPoledancePole:PlayLevelUpLights(show)
    local rig = DANCERS.lightRig
    local pose = self.idlePose

    if not show or not pose or #(pose.xyz - GetFinalRenderedCamCoord()) > SHOW_REACH then
        return
    end

    m:Thread(function()
        local startedAt = GetGameTimer()
        local elapsed = 0

        while elapsed < show.ms do
            drawLightShow(pose.xyz, show, elapsed, math.min(1.0, elapsed / rig.fadeMs, (show.ms - elapsed) / rig.fadeMs))
            Wait(0)
            elapsed = GetGameTimer() - startedAt
        end
    end)
end

function PublicPoledancePole:StartToplessLights()
    if self.toplessLightsOn then
        return
    end

    self.toplessLightsOn = true
    self.toplessLightsToken = (self.toplessLightsToken or 0) + 1
    local token = self.toplessLightsToken
    local fadeMs = DANCERS.lightRig.fadeMs
    local centre = self.coords

    m:Thread(function()
        local startedAt = GetGameTimer()
        local stoppedAt = nil

        while token == self.toplessLightsToken do
            local now = GetGameTimer()
            local elapsed = now - startedAt

            if not self.toplessLightsOn and not stoppedAt then
                stoppedAt = now
            end

            local fade = math.min(1.0, elapsed / fadeMs, stoppedAt and 1.0 - (now - stoppedAt) / fadeMs or 1.0)
            if fade <= 0.0 then
                return
            end

            if #(centre - GetFinalRenderedCamCoord()) <= SHOW_REACH then
                drawLightShow(centre, DANCERS.toplessLights, elapsed, fade)
                Wait(0)
            else
                Wait(500)
            end
        end
    end)
end

function PublicPoledancePole:StopToplessLights()
    self.toplessLightsOn = false
end

function PublicPoledancePole:SetTopless(topless)
    local top = DANCERS.tops[self.dancerModel:lower()]
    local ped = self.npc and self.npc.pedHandle

    if not top or not ped or not DoesEntityExist(ped) then
        return
    end

    local drawable = topless and top.topless or top.dressed
    if GetPedDrawableVariation(ped, top.component) ~= drawable then
        SetPedComponentVariation(ped, top.component, drawable, 0, 0)
    end
end

local function getClipSeconds(dict, clip)
    local freeAnimDict = GAME.RequestAnimDict(dict)
    local seconds = GetAnimDuration(dict, clip)
    freeAnimDict()
    return seconds
end

local function isPrivateTopless(state, now)
    return state.toplessAt ~= nil and now >= state.toplessAt and now < state.toplessAt + DANCERS.privateTips.toplessMs
end

function PublicPoledancePole:PlayPrivateDance(token)
    local state = self:GetPrivateDanceState()

    if not state or self:GetPrivateRemainingMs() <= 0 then
        self:RefreshDancer()
        return
    end

    local now = GetGameTimer()
    local gesture = DANCERS.privateTips.gesture
    local kissUntil = gesture and state.changeAt and state.changeAt + gesture.ms or nil

    if kissUntil and now < kissUntil then
        local changeMs = now - state.changeAt
        local rate = gesture.rate or 1.0
        local clipS = getClipSeconds(gesture.dict, gesture.clip)
        local phase = clipS > 0 and math.min(changeMs / 1000 * rate / clipS, 0.99) or 0.0

        if not self:PlayScene(token, gesture.dict, gesture.clip, self.idlePose.xyz, self.idlePose.w, phase, rate) then
            return
        end
    else
        kissUntil = nil

        local dance = DANCERS.danceDicts[state.dance or state.first or 1] or DANCERS.danceDicts[1]
        local clipS = getClipSeconds(dance.dict, dance.clip)
        local danceS = math.max(0, now - (state.danceAt or now)) / 1000
        local phase = clipS > 0 and (danceS % clipS) / clipS or 0.0

        if not self:PlayScene(token, dance.dict, dance.clip, self.coords, 0.0, phase) then
            return
        end
    end

    while token == self.playToken do
        local current = self:GetPrivateDanceState()
        local remainingMs = self:GetPrivateRemainingMs()
        now = GetGameTimer()

        if not current or remainingMs <= 0 or (kissUntil and now >= kissUntil) then
            break
        end

        local topless = isPrivateTopless(current, now)
        self:SetTopless(topless)

        if topless then
            self:StartToplessLights()
        else
            self:StopToplessLights()
        end

        local waitMs = math.min(250, remainingMs)
        if kissUntil then
            waitMs = math.min(waitMs, kissUntil - now)
        end

        if current.toplessAt then
            local toplessEnd = current.toplessAt + DANCERS.privateTips.toplessMs
            if now < current.toplessAt then
                waitMs = math.min(waitMs, current.toplessAt - now)
            elseif now < toplessEnd then
                waitMs = math.min(waitMs, toplessEnd - now)
            end
        end

        Wait(math.max(0, math.floor(waitMs)))
    end

    if token == self.playToken then
        self:PlayDancerState()
    end
end

function PublicPoledancePole:PlayDancerState()
    self.playToken = self.playToken + 1
    local token = self.playToken

    m:Thread(function()
        if not self.idlePose then
            return
        end

        if self.privateBar then
            self:PlayPrivateDance(token)
            return
        end

        local remainingMs = self:GetShowRemainingMs()

        if remainingMs <= 0 then
            local clip = DANCERS.idleClips[math.random(#DANCERS.idleClips)]
            self:PlayScene(token, DANCERS.idleDict, clip, self.idlePose.xyz, self.idlePose.w, nil)
            return
        end

        local level, _, levelMs = self:GetShowLevel()

        local levelUp = PublicPoledancePole.GetStageLevelUp(level)
        local gesture = levelUp and levelUp.gesture
        if gesture and levelMs < gesture.ms then
            local rate = gesture.rate or 1.0
            local clipS = getClipSeconds(gesture.dict, gesture.clip)
            local phase = clipS > 0 and math.min(levelMs / 1000 * rate / clipS, 0.99) or 0.0

            if not self:PlayScene(token, gesture.dict, gesture.clip, self.idlePose.xyz, self.idlePose.w, phase, rate) then
                return
            end

            Wait(math.min(gesture.ms - levelMs, remainingMs))

            if token == self.playToken then
                self:PlayDancerState()
            end

            return
        end

        local danceMs = math.max(0, levelMs - (gesture and gesture.ms or 0))

        local dance = PublicPoledancePole.GetStageLevelDance(level)
        local clipS = getClipSeconds(dance.dict, dance.clip)
        local danceS = danceMs / 1000
        local phase = clipS > 0 and (danceS % clipS) / clipS or 0.0

        if not self:PlayScene(token, dance.dict, dance.clip, self.coords, 0.0, phase) then
            return
        end

        repeat
            Wait(math.max(0, math.min(self:GetShowRemainingMs(), 1000)))
        until token ~= self.playToken or self:GetShowRemainingMs() <= 0

        if token == self.playToken then
            self:PlayDancerState()
        end
    end)
end

function PublicPoledancePole:Destroy()
    PublicPoledancePole.Super.Destroy(self)

    if polesById[self.id] == self then
        polesById[self.id] = nil
    end

    self:DespawnDancer()
    self:DestroyZone()
end

function PublicPoledancePole.FromClientData(clData, privateBar)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords
    return PublicPoledancePole.New(baseNode, coords and vector3(coords.x, coords.y, coords.z) or nil, clData.dancer, clData.dancerModel, clData.bar, privateBar, clData.dancerPromptDistance)
end

local PublicPrivatePole = s.PublicPrivatePole

function PublicPrivatePole.FromClientData(clData, privateBar)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords
    return PublicPrivatePole:Adopt(PublicPoledancePole.New(baseNode, coords and vector3(coords.x, coords.y, coords.z) or nil, false, clData.dancerModel, nil, privateBar))
end

local PublicPrivateBooth = s.PublicPrivateBooth

function PublicPrivateBooth.New(baseNode, coords, bar, dancerModel)
    local self = PublicPrivateBooth:Adopt(baseNode)
    self.coords = coords
    self.bar = type(bar) == 'string' and bar ~= '' and bar or nil
    self.dancerModel = type(dancerModel) == 'string' and dancerModel ~= '' and dancerModel or PRIVATE.dancerModel
    self.npcToken = 0
    self.playToken = 0
    self.endToken = 0

    if self.coords and self.bar then
        boothsById[self.id] = self
        self:SpawnZone()
        self:RefreshShow()

        if not dancersState.bars[self.bar] then
            queueRefresh()
        end
    end

    return self
end

function PublicPrivateBooth:GetDanceState()
    return dancersState.booths[self.id]
end

function PublicPrivateBooth:GetRemainingMs()
    local state = self:GetDanceState()
    return state and math.max(0, math.floor(state.endsAt - GetGameTimer())) or 0
end

function PublicPrivateBooth:IsPlayerClient()
    local state = self:GetDanceState()
    return state ~= nil and state.client == GetPlayerServerId(PlayerId()) and self:GetRemainingMs() > 0
end

function PublicPrivateBooth:GetPrice()
    local bar = getBarServices(self.bar)
    return bar and bar.privateDancePrice or PRIVATE.price
end

function PublicPrivateBooth:SpawnZone()
    local zone = target.Circle({ coords = self.coords.xyz, radius = PRIVATE.promptRadius }, { mode = 'prompt' })

    zone:ShowWhen(function()
        return not self:IsPlayerClient()
    end)

    zone:AddOptions({
        {
            label = function()
                local remainingMs = self:GetRemainingMs()
                if remainingMs > 0 then
                    return i18n('poledance_private_dance_running', formatRemaining(remainingMs))
                end

                return i18n('poledance_private_dance')
            end,
            icon = 'sparkles',
            onSelect = function()
                if self:GetRemainingMs() > 0 then
                    notifyError(0x2, PRIVATE_ERRORS)
                    return
                end

                self:OrderDance()
            end,
        },
    })

    self.zone = zone
end

function PublicPrivateBooth:OrderDance()
    Modules.Get('payment-gateway-gta5').OpenPaymentMenu(self:GetPrice(), true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        m:EmitServerCb('orderPrivateDance', function(err)
            if not err then
                return
            end

            if err == 0x2 then
                s.RefreshDancers()
            end

            notifyError(err, PRIVATE_ERRORS)
        end, self.id, paymentMethod)
    end)
end

function PublicPrivateBooth:GetSpawnPosition()
    if self.floorZ then
        return vector3(self.coords.x, self.coords.y, self.floorZ + 1.0)
    end

    local point = self.coords
    local handle = StartExpensiveSynchronousShapeTestLosProbe(point.x, point.y, point.z + PRIVATE.floorProbeAbove, point.x, point.y, point.z - PRIVATE.floorProbeBelow, 1, 0, 7)
    local _, hit, coords = GetShapeTestResult(handle)

    if hit == true or hit == 1 then
        self.floorZ = coords.z
        return vector3(point.x, point.y, coords.z + 1.0)
    end

    return vector3(point.x, point.y, point.z + 1.0)
end

function PublicPrivateBooth:GetSceneHeading()
    return self.coords.w + PRIVATE.seatTurn
end

function PublicPrivateBooth:GetSceneOriginFor(position)
    local first = PRIVATE.dance[1]
    local freeAnimDict = GAME.RequestAnimDict(first.dict)
    local offset = GetAnimInitialOffsetPosition(first.dict, first.clip, 0.0, 0.0, 0.0, 0.0, 0.0, self:GetSceneHeading(), 0.0, 2)
    freeAnimDict()

    return position - offset
end

function PublicPrivateBooth:RefreshShow()
    self.endToken = self.endToken + 1
    local remainingMs = self:GetRemainingMs()

    if remainingMs <= 0 then
        self:DespawnDancer()
        return
    end

    if not self.npc then
        self:SpawnDancer()
    else
        self:PlayDance()
    end

    local endToken = self.endToken
    m:Thread(function()
        Wait(remainingMs)

        if endToken == self.endToken then
            self:RefreshShow()
        end
    end)
end

function PublicPrivateBooth:SpawnDancer()
    self.npcToken = self.npcToken + 1

    local npc = Modules.Get('npcs').CreateLocalNpc(self.dancerModel, self:GetSpawnPosition(), self:GetSceneHeading())
    self.npc = npc

    npc:on('streamedIn', function()
        self:StandDancer()
    end)

    if npc.pedHandle then
        self:StandDancer()
    end
end

function PublicPrivateBooth:DespawnDancer()
    self.npcToken = self.npcToken + 1
    self.playToken = self.playToken + 1

    if self.scene then
        DisposeSynchronizedScene(self.scene)
        self.scene = nil
    end

    if self.npc then
        self.npc:Destroy()
        self.npc = nil
    end
end

function PublicPrivateBooth:StandDancer()
    local npcToken = self.npcToken
    local ped = self.npc and self.npc.pedHandle

    if not ped or not DoesEntityExist(ped) then
        return
    end

    if self.sceneOrigin then
        self:PlayDance()
        return
    end

    local spawn = self:GetSpawnPosition()
    SetEntityCoords(ped, spawn.x, spawn.y, spawn.z, false, false, false, false)
    SetEntityHeading(ped, self:GetSceneHeading())
    FreezeEntityPosition(ped, false)

    m:Thread(function()
        local deadline = GetGameTimer() + PRIVATE.landingMs
        Wait(250)

        local function isLanding()
            return DoesEntityExist(ped) and (IsPedFalling(ped) or math.abs(GetEntityVelocity(ped).z) > 0.05)
        end

        while GetGameTimer() < deadline and isLanding() do
            Wait(50)
        end

        if npcToken ~= self.npcToken or not self.npc or self.npc.pedHandle ~= ped or not DoesEntityExist(ped) then
            return
        end

        FreezeEntityPosition(ped, true)

        if isLanding() then
            self.fallbackOrigin = self:GetSceneOriginFor(self:GetSpawnPosition())
        else
            self.sceneOrigin = self:GetSceneOriginFor(GetEntityCoords(ped))
        end

        self:PlayDance()
    end)
end

function PublicPrivateBooth:PlayDance()
    self.playToken = self.playToken + 1
    local token = self.playToken
    local origin = self.sceneOrigin or self.fallbackOrigin

    if not origin then
        return
    end

    m:Thread(function()
        local parts = PRIVATE.dance
        local lengths, cycleS = {}, 0.0

        for i = 1, #parts do
            local freeAnimDict = GAME.RequestAnimDict(parts[i].dict)
            lengths[i] = math.max(0.1, GetAnimDuration(parts[i].dict, parts[i].clip))
            cycleS = cycleS + lengths[i]
            freeAnimDict()
        end

        while token == self.playToken do
            local state = self:GetDanceState()
            local remainingMs = self:GetRemainingMs()

            if not state or remainingMs <= 0 then
                return
            end

            local index = lengths[state.first] and state.first or 1
            local intoS = (math.max(0, state.durationMs - remainingMs) / 1000) % cycleS

            while intoS >= lengths[index] do
                intoS = intoS - lengths[index]
                index = index % #lengths + 1
            end

            local part = parts[index]
            if not PublicPoledancePole.PlayScene(self, token, part.dict, part.clip, origin, self:GetSceneHeading(), intoS / lengths[index]) then
                return
            end

            Wait(math.max(0, math.min(remainingMs, math.ceil((lengths[index] - intoS) * 1000))))
        end
    end)
end

function PublicPrivateBooth:Destroy()
    PublicPrivateBooth.Super.Destroy(self)

    if boothsById[self.id] == self then
        boothsById[self.id] = nil
    end

    self.endToken = self.endToken + 1
    self:DespawnDancer()

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicPrivateBooth.FromClientData(clData, barId)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords
    return PublicPrivateBooth.New(baseNode, coords and vector4(coords.x, coords.y, coords.z, coords.w or 0.0) or nil, barId, clData.dancerModel)
end

m:On('settingsChanged', function(changed, settingsId)
    if settingsId and settingsId ~= s:GetSettingsId() then
        return
    end

    if worldEditorMod.HasSettingChanged(changed, 'triggerRadius') then
        worldEditorMod.RebuildNodes('poledance-poles')
        worldEditorMod.RebuildNodes('bar')
    elseif worldEditorMod.HasSettingChanged(changed, 'dancerPromptDistance') then
        for _, pole in pairs(polesById) do
            if pole.npc and not pole.dancerPromptDistance then
                pole:DespawnDancer()
                pole:RefreshDancer()
            end
        end
    end
end)

m:OnNet('dancerActive', function(poleId, active)
    local state = dancersState.poles[poleId]
    if not state then
        s.RefreshDancers()
        return
    end

    state.active = active == true
    if not state.active then
        state.endsAt, state.levelAt, state.level, state.tips = nil, nil, nil, nil
    end

    local pole = polesById[poleId]
    if pole then
        pole:RefreshDancer()
    end
end)

m:OnNet('stageDance', function(poleId, durationMs)
    local state = dancersState.poles[poleId]
    if not state or type(durationMs) ~= 'number' then
        return
    end

    local now = GetGameTimer()
    state.endsAt, state.levelAt, state.level, state.tips = now + durationMs, now, 1, 0

    local pole = polesById[poleId]
    if pole and pole.npc then
        pole:PlayDancerState()
    end
end)

local function playThrow(serverId)
    local emotes = Modules.Get('emotes-gta5')
    local emote = emotes and emotes.GetEmote(DANCERS.throwEmote)
    local player = math.type(serverId) == 'integer' and GetPlayerFromServerId(serverId) or -1

    if not emote or player == -1 then
        return
    end

    local ped = GetPlayerPed(player)
    if not DoesEntityExist(ped) or #(GetEntityCoords(ped) - GetFinalRenderedCamCoord()) > SHOW_REACH then
        return
    end

    local options = emote.options or {}

    m:Thread(function()
        local startedAt = GetGameTimer()

        if serverId == CPlayer().ServerID then
            local freeAnimDict = GAME.RequestAnimDict(emote[1])
            TaskPlayAnim(ped, emote[1], emote[2], 2.0, 2.0, DANCERS.throwMs, emotes.GetEmoteAnimFlags(options), 0.0, false, false, false)
            freeAnimDict()

            Wait(0)
            SetEntityAnimSpeed(ped, emote[1], emote[2], DANCERS.throwRate)
        end

        local prop = nil
        if options.propModel then
            local offset, rotation = emotes.GetPropPlacement(options.propPlacement)
            prop = GAME.SpawnObject(options.propModel, GetEntityCoords(ped), false, false, true, true)
            AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, options.propBone), offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, false, false, false, false, rageE.EulerRotOrder.XZY, true)
        end

        if options.ptfxAsset and options.ptfxPlacement then
            local freePtfxAsset = GAME.RequestNamedPtfxAsset(options.ptfxAsset)
            local offset, rotation = emotes.GetPropPlacement(options.ptfxPlacement)
            local scale = type(options.ptfxPlacement[3]) == 'number' and options.ptfxPlacement[3] or 1.0
            local burstMs = DANCERS.throwBurstMs

            local loopMs = math.floor(getClipSeconds(emote[1], emote[2]) * 1000 / DANCERS.throwRate)
            loopMs = loopMs > burstMs and loopMs or DANCERS.throwMs

            while GetGameTimer() - startedAt + burstMs <= DANCERS.throwMs and DoesEntityExist(ped) do
                local at = prop and DoesEntityExist(prop) and prop or ped
                local jets = {}

                for i = 1, DANCERS.throwBursts do
                    UseParticleFxAsset(options.ptfxAsset)
                    jets[i] = StartParticleFxLoopedOnEntity(options.ptfxName, at, offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, scale, false, false, false)
                end

                Wait(burstMs)

                for i = 1, #jets do
                    StopParticleFxLooped(jets[i], false)
                end

                Wait(loopMs - burstMs)
            end

            freePtfxAsset()
        end

        Wait(math.max(0, DANCERS.throwMs - (GetGameTimer() - startedAt)))

        if prop then
            GAME.DeleteEntity(prop)
        end
    end)
end

m:OnNet('stageDanceTip', function(poleId, tips, level, levelMs, serverId, remainingMs)
    playThrow(serverId)

    local state = dancersState.poles[poleId]
    if not state or not state.endsAt or math.type(level) ~= 'integer' or type(levelMs) ~= 'number' then
        return
    end

    local leveledUp = level > (state.level or 1)
    state.tips, state.level, state.levelAt = tips, level, GetGameTimer() - levelMs

    if type(remainingMs) == 'number' and remainingMs > 0 then
        state.endsAt = GetGameTimer() + remainingMs
    end

    local pole = polesById[poleId]
    if leveledUp and pole and pole.npc then
        pole:PlayLevelUp(level)
        pole:PlayDancerState()
    end
end)

m:OnNet('stageDancePrice', function(barId, price)
    local bar = dancersState.bars[barId]
    if bar and math.type(price) == 'integer' then
        bar.price = price
    end
end)

m:OnNet('privateDance', function(boothId, remainingMs, durationMs, client, first)
    if type(remainingMs) ~= 'number' or type(durationMs) ~= 'number' then
        return
    end

    setBoothDance(boothId, { remainingMs = remainingMs, durationMs = durationMs, client = client, first = first })

    local booth = boothsById[boothId]
    if booth then
        booth:RefreshShow()
    end
end)

m:OnNet('privateDanceEnded', function(boothId)
    dancersState.booths[boothId] = nil

    local booth = boothsById[boothId]
    if booth then
        booth:RefreshShow()
    end
end)

m:OnNet('privatePoleDance', function(poleId, remainingMs, durationMs, client, first)
    if type(remainingMs) ~= 'number' or type(durationMs) ~= 'number' then
        return
    end

    setPrivateDance(dancersState.privatePoles, poleId, { remainingMs = remainingMs, durationMs = durationMs, client = client, first = first, dance = first, danceMs = 0, tips = 0 })

    local pole = polesById[poleId]
    if not pole then
        return
    end

    if syncScene ~= -1 and #(GetEntityCoords(CPlayer().Ped) - pole.coords) <= CFG.triggerRadius + 2 then
        stopDance()
    end

    pole:RefreshDancer()
end)

m:OnNet('privatePoleTip', function(poleId, state, changed)
    if type(state) ~= 'table' or type(state.remainingMs) ~= 'number' or not dancersState.privatePoles[poleId] then
        return
    end

    setPrivateDance(dancersState.privatePoles, poleId, state)
    playThrow(state.client)

    local pole = polesById[poleId]
    if pole and pole.npc and changed == true then
        pole:PlayLevelUpLights(DANCERS.privateTips.changeLights)
        pole:PlayDancerState()
    end
end)

m:OnNet('privatePoleDanceEnded', function(poleId)
    dancersState.privatePoles[poleId] = nil

    local pole = polesById[poleId]
    if pole then
        pole:RefreshDancer()
    end
end)

m:OnNet('privateDancePrice', function(barId, price)
    local bar = dancersState.bars[barId]
    if bar and math.type(price) == 'integer' then
        bar.privateDancePrice = price
    end
end)

m:OnNet('privateDanceSeconds', function(barId, seconds)
    local bar = dancersState.bars[barId]
    if bar and math.type(seconds) == 'integer' then
        bar.privateDanceSeconds = seconds
    end
end)

m:OnNet('refreshDancers', function()
    queueRefresh()
end)

m:OnStart(function()
    servicesMenu = SEED.Classes.xMenu('poledance_services_menu', i18n('poledance_services'), i18n('actions_list'), true, true)
    privateDanceMenu = SEED.Classes.xMenu('poledance_private_dance_menu', i18n('poledance_private_dance'), i18n('actions_list'), true, true)
end)

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then return end

    queueRefresh()
end)

local PLAYER_TIP_ERRORS <const> = {
    [0x7] = 'poledance_player_tip_not_dancing',
    [0x8] = 'poledance_tip_no_cash',
    [0x9] = 'poledance_tip_wait',
}

local playerTipping = false
local playerTipLockedUntil = 0

local function openPlayerTipRadial(dancerId)
    local options = {}

    for _, tip in ipairs({ { kind = 'bill', icon = 'banknote' }, { kind = 'rain', icon = 'money-rain' } }) do
        local amount = CFG.playerDancerTips[tip.kind]

        local reason = nil
        if GetGameTimer() < playerTipLockedUntil then
            reason = i18n('poledance_tip_wait')
        elseif getCashAmount() < amount then
            reason = i18n('poledance_tip_no_cash')
        end

        options[#options + 1] = {
            id = tip.kind,
            label = i18n('poledance_player_tip_' .. tip.kind, SEED.LocalizeCurrency(amount, 'cash', true)),
            icon = tip.icon,
            disabled = reason ~= nil,
            reason = reason,
        }
    end

    Modules.Get('ui').OpenRadial(options, function(kind)
        if playerTipping then
            return
        end

        playerTipping = true
        m:EmitServerCb('tipPoleDancer', function(err)
            playerTipping = false

            if err then
                notifyError(err, PLAYER_TIP_ERRORS)
                return
            end

            playerTipLockedUntil = GetGameTimer() + CFG.playerDancerTips.cooldownMs
        end, dancerId, kind)
    end)
end

local dancerPrompts = {}

local DANCER_PED_TIMEOUT_MS <const> = 10000

AddStateBagChangeHandler('poleDancing', nil, function(bagName, _, value)
    local player = GetPlayerFromStateBagName(bagName)
    if player == 0 or player == PlayerId() then
        return
    end

    local serverId = GetPlayerServerId(player)
    otherPoleDancers[serverId] = type(value) == 'string' and value or nil

    local prompt = dancerPrompts[serverId]
    dancerPrompts[serverId] = nil

    if prompt and not prompt:IsDestroyed() then
        prompt:Destroy()
    end

    if type(value) ~= 'string' then
        return
    end

    m:Thread(function()
        local timeoutAt = GetGameTimer() + DANCER_PED_TIMEOUT_MS
        local ped = GetPlayerPed(player)

        while ped == 0 and GetGameTimer() < timeoutAt do
            Wait(100)
            ped = GetPlayerPed(GetPlayerFromServerId(serverId))
        end

        if ped == 0 or otherPoleDancers[serverId] ~= value or dancerPrompts[serverId] then
            return
        end

        local dancerPrompt = target.Entity(ped, { mode = 'prompt', distance = CFG.playerDancerTips.range })
        dancerPrompt:AddOptions({
            {
                label = i18n('poledance_player_tip'),
                icon = 'banknote',
                onSelect = function()
                    openPlayerTipRadial(serverId)
                end,
            },
        })

        dancerPrompts[serverId] = dancerPrompt
    end)
end)

local function playToss(serverId)
    local toss = CFG.playerDancerTips.toss
    local player = math.type(serverId) == 'integer' and GetPlayerFromServerId(serverId) or -1

    if player == -1 then
        return
    end

    local ped = GetPlayerPed(player)
    if not DoesEntityExist(ped) or #(GetEntityCoords(ped) - GetFinalRenderedCamCoord()) > SHOW_REACH then
        return
    end

    m:Thread(function()
        if serverId == CPlayer().ServerID then
            local freeAnimDict = GAME.RequestAnimDict(toss.dict)
            TaskPlayAnim(ped, toss.dict, toss.clip, 4.0, -4.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
            freeAnimDict()
        end

        local prop = GAME.SpawnObject(toss.prop, GetEntityCoords(ped), false, false, true, true)
        AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, rageE.EulerRotOrder.YXZ, true)

        Wait(math.floor(getClipSeconds(toss.dict, toss.clip) * toss.releasePhase * 1000))

        DetachEntity(prop, true, true)
        SetEntityVelocity(prop, 0.0, 0.0, -1.0)

        Wait(3000)

        GAME.DeleteEntity(prop)
    end)
end

m:OnNet('poleDancerTip', function(serverId, dancerId, kind, amount)
    if kind == 'bill' then
        playToss(serverId)
    else
        playThrow(serverId)
    end

    if dancerId == CPlayer().ServerID then
        GAME.Notification(i18n('poledance_player_tip_received', SEED.LocalizeCurrency(amount, 'cash', true)))
    end
end)
