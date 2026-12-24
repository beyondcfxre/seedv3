--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local focusFrame = function(name, cursor, keepInput)
    local applied = SEED.Frames.AppliedFocus

    local sameTarget = applied and applied.name == name and applied.cursor == cursor

    if sameTarget and applied.keepInput == keepInput then
        return
    end

    SEED.Frames.AppliedFocus = { name = name, cursor = cursor, keepInput = keepInput }

    if not sameTarget then
        SendNUIMessage({ action = 'focus_frame', name = name })
        SetNuiFocus(true, cursor)
    end

    if not IS_RDR3 then
        SetNuiFocusKeepInput(keepInput and SEED.Frames.TypingFrame ~= name)
    else
        SetNuiFocusKeepInput(true)
    end
end

local blurFrame = function(name, _toDestroy)
    SEED.Frames.AppliedFocus = nil
    if SEED.Frames.TypingFrame == name then
        SEED.Frames.TypingFrame = nil
    end

    if not _toDestroy then
        SendNUIMessage({ action = 'blur_frame', name = name })
    end

    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end

local function setTypingFrame(name, typing)
    if typing then
        SEED.Frames.TypingFrame = name
    elseif SEED.Frames.TypingFrame == name then
        SEED.Frames.TypingFrame = nil
    else
        return
    end

    local applied = SEED.Frames.AppliedFocus
    if applied and applied.keepInput and not IS_RDR3 then
        SetNuiFocusKeepInput(applied.name ~= SEED.Frames.TypingFrame)
    end
end

local function refreshFrameFocusState(frame)
    local focusOrder = SEED.Frames.FocusOrder

    for i = #focusOrder, 1, -1 do
        local entry = focusOrder[i]

        if entry.frame == frame then
            frame.hasFocus = true
            frame.hasCursor = entry.cursor
            frame.keepInput = entry.keepInput
            return
        end
    end

    frame.hasFocus = false
    frame.hasCursor = false
    frame.keepInput = false
end

local function removeFocusEntries(frame, owner)
    local focusOrder = SEED.Frames.FocusOrder
    local newFocusOrder = {}
    local removed = {}

    for i = 1, #focusOrder do
        local entry = focusOrder[i]

        if entry.frame ~= frame or (owner ~= nil and entry.owner ~= owner) then
            newFocusOrder[#newFocusOrder + 1] = entry
        else
            removed[#removed + 1] = entry
        end
    end

    SEED.Frames.FocusOrder = newFocusOrder
    refreshFrameFocusState(frame)

    return removed
end

local temporarilyHiddenFrames = {}

local function forgetHiddenFocusEntries(frame, owner)
    for i = 1, #temporarilyHiddenFrames do
        local hiddenFrame = temporarilyHiddenFrames[i]

        if hiddenFrame.frame == frame then
            hiddenFrame.entries = Utils.Table.Filter(hiddenFrame.entries, function(entry)
                return owner ~= nil and entry.owner ~= owner
            end)
        end
    end
end

local function setFrameFocusOwner(frame, owner)
    if frame.focusOwner == owner then
        return
    end

    frame.focusOwner = owner

    if not frame.destroyed then
        frame:SendMessage({ action = 'setFocusOwner', owner = owner })
    end
end

local function applyFocus(previousTop, _toDestroy)
    local focusOrder = SEED.Frames.FocusOrder
    local top = focusOrder[#focusOrder]

    if top then
        focusFrame(top.frame.name, top.cursor, top.keepInput)
    elseif previousTop then
        blurFrame(previousTop.frame.name, _toDestroy)
    end

    if previousTop and (not top or top.frame ~= previousTop.frame) then
        setFrameFocusOwner(previousTop.frame, false)
    end

    if top then
        setFrameFocusOwner(top.frame, top.owner)
    end
end

local CONTROL_ACTIONS_COUNT <const> = 400

local function disableAllControlActions()
    if not (IS_GTA5 and IsRecording()) then
        DisableAllControlActions(0)
        return
    end

    for action = 0, CONTROL_ACTIONS_COUNT do
        DisableControlAction(0, action, true)
    end
end

local framesOverFrontend = {}

local FRONTEND_DRIVEN_CONTROLS <const> = { 187, 188, 189, 190, 201, 202, 203, 214 }

function SEED.KeepFramesOverFrontend(owner, keep)
    framesOverFrontend[owner] = keep or nil
end

function SEED.ClearTemporarilyHiddenFrames()
    temporarilyHiddenFrames = {}
end

function SEED.DescribeFocusState()
    local order = {}
    for i = 1, #SEED.Frames.FocusOrder do
        local e = SEED.Frames.FocusOrder[i]
        order[i] = {
            frame = e.frame and e.frame.name or '?',
            owner = e.owner,
            cursor = e.cursor,
            keepInput = e.keepInput,
        }
    end

    local hidden = {}
    for i = 1, #temporarilyHiddenFrames do
        local h = temporarilyHiddenFrames[i]
        hidden[i] = {
            frame = h.frame and h.frame.name or '?',
            entries = #h.entries,
        }
    end

    local overFrontend = {}
    for owner in pairs(framesOverFrontend) do
        overFrontend[#overFrontend + 1] = owner
    end

    return {
        appliedFocus = SEED.Frames.AppliedFocus,
        typingFrame = SEED.Frames.TypingFrame,
        focusOrder = order,
        temporarilyHidden = hidden,
        framesOverFrontend = overFrontend,
    }
end

SEED.Thread(function()
    local function hideTemporarily(frame, previousTop)
        frame:Hide()

        local entries = removeFocusEntries(frame)
        applyFocus(previousTop)

        temporarilyHiddenFrames[#temporarilyHiddenFrames + 1] = {
            frame = frame,
            entries = entries
        }
    end

    while true do
        Wait(0)

        local isFrontendActive = (toboolean(IsPauseMenuActive()) and next(framesOverFrontend) == nil) or SEED.IsExitWarningActive()

        local focusedEntry = SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder]
        if focusedEntry then
            local focusedFrame = focusedEntry.frame

            if not focusedEntry.keepInput then
                disableAllControlActions()

                if next(framesOverFrontend) ~= nil then
                    for i = 1, #FRONTEND_DRIVEN_CONTROLS do
                        EnableControlAction(0, FRONTEND_DRIVEN_CONTROLS[i], true)
                    end
                end
            end

            if not focusedFrame.canOpenChat then
                DisableControlAction(0, IS_RDR3 and `INPUT_MP_TEXT_CHAT_ALL` or 245, true)
            end

            if focusedFrame.name ~= "main" and focusedFrame.visible and isFrontendActive then
                hideTemporarily(focusedFrame, focusedEntry)
            end
        end

        if SEED.IsExitWarningActive() then
            for _, frame in pairs(SEED.Frames.List) do
                if frame.visible then
                    hideTemporarily(frame, SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder])
                end
            end
        end

        if not isFrontendActive then
            for i = #temporarilyHiddenFrames, 1, -1 do
                local hiddenFrame = temporarilyHiddenFrames[i]

                if not hiddenFrame.frame.destroyed then
                    hiddenFrame.frame:Show()

                    for j = 1, #hiddenFrame.entries do
                        local entry = hiddenFrame.entries[j]
                        hiddenFrame.frame:Focus(entry.cursor, entry.keepInput, entry.owner)
                    end
                end
            end

            table.wipe(temporarilyHiddenFrames)
        end
    end
end)

function SEED.IsAnyFrameFocused()
    return #SEED.Frames.FocusOrder > 0
end

local createFrame = function(name, url, visible)
    if visible == nil then
        visible = true
    end

    SendNUIMessage({
        action = 'create_frame',
        name = name,
        url = url,
        visible = visible,
        locale = getCurrentLocale(),
        language = SEED.GetLanguageCode(),
        serverTheme = SEED.GetTheme(),
        cdnUrl = GET_CDN_URL(),
        masterApiUrl = GetConvar("seed_apiUrl", "http://127.0.0.1:3101/api/v1"),
    })
end

local frameEnvelope = { target = nil, data = nil }
local sendFrameMessage = function(name, msg)
    frameEnvelope.target = name
    frameEnvelope.data = msg
    SendNUIMessage(frameEnvelope)
    frameEnvelope.target = nil
    frameEnvelope.data = nil
end

local showFrame = function(name)
    SendNUIMessage({ action = 'show_frame', name = name })
end

local hideFrame = function(name)
    SendNUIMessage({ action = 'hide_frame', name = name })
end

local topFrame = function(name)
    SendNUIMessage({ action = 'top_frame', name = name })
end

local destroyFrame = function(name)
    SendNUIMessage({ action = 'destroy_frame', name = name })
end

local registeredFrameNuiCallbacks <const> = {}

local Frame = {}
local __instance = {
    __index = Frame,
    __type = "Frame"
}

function Frame.New(name, url, visible)
    local self = setmetatable(EventBase(), __instance)

    self.name = name
    self.url = url
    self.handlers = {}
    self.loaded = false
    self.pendingMessages = nil
    self.hasFocus = false
    self.hasCursor = false
    self.keepInput = false
    self.focusOwner = false
    self.visible = visible
    self.destroyed = false
    self.canOpenChat = false

    if not registeredFrameNuiCallbacks[name] then
        RegisterRawNuiCallback(('frame:%s:load'):format(name), function(requestData, cb)
            local nuiCallbackFrame = registeredFrameNuiCallbacks[name]
            if type(nuiCallbackFrame) ~= 'Frame' or nuiCallbackFrame.loaded then
                cb({ body = 'ok' })
                return
            end

            nuiCallbackFrame.loaded = true

            local pending <const> = nuiCallbackFrame.pendingMessages
            if pending then
                nuiCallbackFrame.pendingMessages = nil
                for i = 1, #pending do
                    sendFrameMessage(name, pending[i])
                end
            end

            nuiCallbackFrame:emit('load')
            nuiCallbackFrame:removeListeners('load')
            cb({ body = 'ok' })
        end)

        RegisterRawNuiCallback(('frame:%s:typing'):format(name), function(requestData, cb)
            local data = json.decode(requestData.body)

            setTypingFrame(name, data and data.typing == true)
            cb({ body = 'ok' })
        end)

        RegisterRawNuiCallback(('frame:%s:message'):format(name), function(requestData, cb)
            local nuiCallbackFrame = registeredFrameNuiCallbacks[name]
            if type(nuiCallbackFrame) ~= 'Frame' then
                cb({ body = 'ok' })
                return
            end

            local cbCalled = false
            local data = json.decode(requestData.body)

            local listeners <const> = nuiCallbackFrame.listeners and nuiCallbackFrame.listeners['message']
            if not listeners then
                return
            end

            local function respond(body)
                if cbCalled then
                    IO.Warn(("[frame] Frame '%s' callback can only be called once, data: %s"):format(name, Utils.StringSerializer(data)))
                    return
                end

                cbCalled = true
                cb({ body = json.encode(body), headers = { ["Content-Type"] = "application/json; charset=utf-8" } })
            end

            if type(listeners) == 'function' then
                local ok, err = xpcall(listeners, debug.traceback, data, respond)
                if not ok then
                    Citizen.Trace(('^1SCRIPT ERROR: %s^7\n'):format(tostring(err)))
                end
            else
                for i = 1, #listeners do
                    local listener <const> = listeners[i]
                    local isFn <const> = type(listener) == 'function'
                    local fn <const> = isFn and listener or listener.fn

                    if not isFn and listener.once then
                        nuiCallbackFrame:removeListener('message', fn)
                    end

                    local ok, err = xpcall(fn, debug.traceback, data, respond)
                    if not ok then
                        Citizen.Trace(('^1SCRIPT ERROR: %s^7\n'):format(tostring(err)))
                    end
                end
            end
        end)
    end

    registeredFrameNuiCallbacks[name] = self
    createFrame(name, url, visible)

    return self
end

function Frame:SendMessage(msg)

    if self.loaded then
        sendFrameMessage(self.name, msg)
    else
        local pending = self.pendingMessages
        if not pending then
            pending = {}
            self.pendingMessages = pending
        end
        pending[#pending + 1] = msg
    end

    return self
end

function Frame:Focus(cursor, input, owner)
    owner = owner or self.name

    local previousTop = SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder]

    removeFocusEntries(self, owner)

    local focusOrder = SEED.Frames.FocusOrder
    focusOrder[#focusOrder + 1] = { frame = self, owner = owner, cursor = cursor, keepInput = input }

    refreshFrameFocusState(self)
    applyFocus(previousTop)

    self:emit('focus')
    return self
end

function Frame:Unfocus(owner)
    local previousTop = SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder]

    removeFocusEntries(self, owner or self.name)
    forgetHiddenFocusEntries(self, owner or self.name)
    applyFocus(previousTop)

    self:emit('unfocus')
    return self
end

function Frame:Show()
    self.visible = true
    showFrame(self.name)
    self:emit('show')
    return self
end

function Frame:Top()
    topFrame(self.name)
    self:emit('top')
    return self
end

function Frame:Hide()
    self.visible = false
    setTypingFrame(self.name, false)
    hideFrame(self.name)
    self:emit('hide')
    return self
end

function Frame:Destroy()
    registeredFrameNuiCallbacks[self.name] = true

    local previousTop = SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder]

    setTypingFrame(self.name, false)
    removeFocusEntries(self)
    forgetHiddenFocusEntries(self)
    self.destroyed = true
    self.pendingMessages = nil
    applyFocus(previousTop, true)

    destroyFrame(self.name)
    self:emit('unfocus')
    self:emit('destroyed')
    self:removeAllListeners()
    return self
end

function Frame:SetCanOpenChat(state)
    self.canOpenChat = state
end

setmetatable(Frame, {
    __index = EventBase,
    __call = function(self, ...)
        return Frame.New(...)
    end
})

SEED.Classes.Frame = Frame
