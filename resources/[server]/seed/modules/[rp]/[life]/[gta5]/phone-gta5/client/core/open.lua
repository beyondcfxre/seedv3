--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

local state <const> = m.phoneState

local toggling = false

function m.impl.IsOpen()
    return state.open
end

function m.impl.ToggleOpen(open, noFocus)
    if toggling then
        return
    end

    if type(open) ~= 'boolean' then
        open = not state.open
    end

    if open and state.disabled then
        return
    elseif open == state.open then
        return
    elseif open and not m.bridge.IsReady() then
        IO.Warn('phone: cannot open before the character inventory and the UI are ready')
        return
    elseif open and IsPedDeadOrDying(PlayerPedId(), true) then
        return
    elseif open and m:CFG().DisableOpenNUI and IsNuiFocused() then
        IO.Debug('phone: not opening while another frame has the NUI focus')
        return
    end

    if state.fetching then
        toggling = true
        while state.fetching do
            Wait(0)
        end
        toggling = false
    end

    if open and not state.number then
        m.impl.FetchPhone()

        if not state.number then
            return
        end
    end

    if open and not m.bridge.HasPhoneItem(state.number) then
        IO.Debug(('phone: the phone item %s is gone'):format(tostring(state.number)))
        m:EmitServer('phone:togglePhone')
        m.UI.Send('closePhone')
        return
    end

    if not open and impl('IsWalkingCamEnabled') and impl('IsSelfieCam') then
        impl('ToggleSelfieCam', false)
    end

    if not open and m:CFG().EndLiveClose then
        local live = impl('IsWatchingLive')
        impl('EndLive')
        if live then
            m.UI.Send('instagram:liveEnded', live)
        end
    end

    state.open = open
    toggling = true

    if open then
        m:EmitServer('phone:togglePhone', true)
        m.UI.Send('openPhone')

        if not noFocus then
            m.UI.Focus(m:CFG().KeepInput)
        end

        if impl('IsWalkingCamEnabled') then
            impl('SetPhoneAction', 'camera')
        elseif impl('IsInCall') then
            impl('SetPhoneAction', 'call')
        else
            impl('SetPhoneAction', 'default')
        end
    else
        m.UI.Unfocus()
        m.UI.Send('closePhone')

        m:ThreadNow(function()
            impl('PlayCloseAnim')
        end)
        m:EmitServer('phone:togglePhone', false)
    end

    m:Emit('phoneToggled', open)
    toggling = false
end

function m.impl.ToggleDisabled(disabled)
    state.disabled = disabled == true

    if state.disabled and state.open then
        m.impl.ToggleOpen(false)
    end
end

function m.impl.SetPhonePartiallyVisible(amount)
    amount = amount or 25
    assert(type(amount) == 'number', 'Amount must be a number')
    assert(amount >= 0 and amount <= 100, 'Amount must be between 0-100')

    m.UI.Send('setPartiallyVisible', amount)
end

local lastInteraction = 0

function m.impl.CanInteract()
    if lastInteraction + 500 > GetGameTimer() then
        return false
    end

    lastInteraction = GetGameTimer()
    return true
end

local function matchesJob(rules)
    if not rules then
        return nil
    end

    local jobs = Modules.Get('jobsbuilder').GetCurrentJobs()

    for i = 1, #jobs do
        local jobId = tostring(jobs[i].id)

        if rules[jobId] ~= nil or m.util.contains(rules, jobId) then
            return true
        end
    end

    return false
end

function m.impl.HasAccessToApp(identifier)
    local cfg = m:CFG()

    if matchesJob(cfg.BlacklistApps and cfg.BlacklistApps[identifier]) then
        return false
    end

    local whitelisted = matchesJob(cfg.WhitelistApps and cfg.WhitelistApps[identifier])

    return whitelisted ~= false
end

m:OnNet('phone:toggleOpen', m.impl.ToggleOpen)

m.UI.On('exitFocus', function(_, cb)
    m.UI.Unfocus()
    m.impl.ToggleOpen(false)
    cb('ok')
end)

local PEEK_OWNER <const> = 'phone-peek'

local peekRect
local peekHovered = false

local function setPeekHovered(hovered)
    if peekHovered == hovered then
        return
    end

    peekHovered = hovered

    local frame <const> = Modules.Get('ui').vueUi

    if hovered then
        frame:Focus(true, true, PEEK_OWNER)
    else
        frame:Unfocus(PEEK_OWNER)
    end
end

local peekHover <const> = m.interval.new(function()
    local target <const> = Modules.Get('target')
    local hovered = false

    if peekRect and target and target.IsActive() then
        local x <const>, y <const> = GetNuiCursorPosition()
        local width <const>, height <const> = GetActiveScreenResolution()
        local u <const>, v <const> = x / width, y / height

        hovered = u >= peekRect.left and u <= peekRect.right and v >= peekRect.top and v <= peekRect.bottom
    end

    if hovered then
        target.IgnoreThisFrame()
    end

    setPeekHovered(hovered)
end, 0, false)

function peekHover.onStop()
    setPeekHovered(false)
end

local function refreshPeekHover()
    peekHover:toggle(state.onScreen and not state.open)
end

m:On('phoneToggled', refreshPeekHover)

m.UI.On('setPeekRect', function(rect, cb)
    peekRect = type(rect) == 'table' and rect or nil
    cb('ok')
end)

m.UI.On('peekOpen', function(_, cb)
    cb('ok')
    setPeekHovered(false)

    local target <const> = Modules.Get('target')

    if target and target.IsActive() then
        target.Close()
    end

    local timeout <const> = GetGameTimer() + 500
    while IsNuiFocused() and GetGameTimer() < timeout do
        Wait(0)
    end

    m.impl.ToggleOpen(true)
end)

m.UI.On('setOnScreen', function(onScreen, cb)
    state.onScreen = onScreen == true
    refreshPeekHover()
    cb('ok')
end)

m.UI.On('restartPhone', function(_, cb)
    cb('ok')
    m.impl.ToggleOpen(false)
    Wait(1000)
    m.impl.ToggleOpen(true)
end)
