--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pausemenu")

if not IS_GTA5 then
    return
end

local Frontend = {}
m.Frontend = Frontend

local OWNER <const> = "pausemenu:frontend"

local LANDING_MENU <const> = `FE_MENU_VERSION_LANDING_MENU`
local SETTINGS_UNIQUE_ID <const> = 6

local PM_READY <const> = 15
local PM_SHUTTING_DOWN <const> = 30

local FRONTEND_PAD <const> = 2

local OPEN_TIMEOUT <const> = 5000
local LEVEL_TIMEOUT <const> = 2000
local CLOSE_TIMEOUT <const> = 3000
local CLOSE_RETRY <const> = 500

local ENTER_TIMEOUT <const> = 3000
local FILL_TIMEOUT <const> = 1500
local LEAVE_STEP_TIMEOUT <const> = 1000
local LEAVE_STEPS <const> = 4
local CATEGORY_INPUT_DELAY <const> = 300

local RETURN_TIMEOUT <const> = 1000
local BATCH_MAX <const> = 8
local PENDING_HARD_MAX <const> = 16

local TEXT_CHUNK_FULL_BYTES <const> = 57
local TEXT_MAX_CHUNKS <const> = 40

local INPUT_THROTTLE <const> = 200
local INPUT_FRAMES <const> = 3

local GFX_DIRTY <const> = `GFX_Dirty`

local SILENT_SCENE <const> = "seed_pausemenu_silent_scene"
local SILENT_LINGER <const> = 1500

local WARNING_KINDS <const> = {
    [`GFX_WARNING_BODY`] = "keepSettings",
    [`GFX_RESTART_BODY`] = "restartRequired",
    [`GFX_WARNING_MP`] = "onlineWarning",
    [`MAPPING_CONFLICT_BODY`] = "keymapConflict",
    [`MAPPING_MULTI_CONFLICT_BODY`] = "keymapConflict",
    [`UNMAPPABLE_CONFLICT_BODY`] = "keymapUnmappable",
    [`MAPPING_AUTOSAVE_LOADED`] = "keymapAutosave",
    [`MAPPING_RESTORE_DEFAULTS`] = "keymapRestore",
    [`UNMAPPED_WARNING_NO_ESCAPE`] = "keymapCantLeave",
    [`CONFLICT_WARNING`] = "keymapLeaveConflict",
    [`UNMAPPED_WARNING`] = "keymapLeaveUnmapped",
}

Frontend.Tab = {
    CONTROLLER = 1024,
    KEYBOARD = 1140,
    AUDIO = 1022,
    CAMERA = 1136,
    DISPLAY = 1023,
    GRAPHICS = 1137,
    ADVANCED = 1138,
    VOICE = 1139,
}

Frontend.Input = {
    DOWN = 187,
    UP = 188,
    LEFT = 189,
    RIGHT = 190,
    ACCEPT = 201,
    CANCEL = 202,
    X = 203,
    Y = 204,
    DELETE = 214,
}

local isOpen = false
local isReady = false
local currentTab = nil
local isInKeymap = false
local isFrontendLocked = false
local lastNavigationFrame = -1
local lastCategoryEnterAt = -math.huge
local lastInputAt = 0
local returnSeq = 0
local lastReadySeq = 0
local queuedReturnFrame = -1
local queuedReturnCount = 0
local orphanedHandles = {}
local silenceToken = 0

local isBusy = false

local isSupported = nil

Frontend.OnWarning = nil

Frontend.OnBeforeCloseKeymap = nil

local function trace(...)
    if DEV then
        IO.Debug("[frontend]", ...)
    end
end

Frontend.Trace = trace

local function waitFor(timeout, predicate)
    local limit <const> = GetGameTimer() + timeout

    while not predicate() do
        if GetGameTimer() > limit then
            return false
        end

        Wait(0)
    end

    return true
end

Frontend.WaitFor = waitFor

local function waitFrames(count)
    local target <const> = GetFrameCount() + count

    while GetFrameCount() < target do
        Wait(0)
    end
end

Frontend.WaitFrames = waitFrames

local function begin(name, args)
    if not BeginScaleformMovieMethodOnFrontend(name) then
        return false
    end

    for _, arg in ipairs(args or {}) do
        local kind <const> = type(arg)

        if kind == "boolean" then
            ScaleformMovieMethodAddParamBool(arg)
        elseif kind == "string" then
            ScaleformMovieMethodAddParamTextureNameString(arg)
        elseif math.type(arg) == "integer" then
            ScaleformMovieMethodAddParamInt(arg)
        else
            ScaleformMovieMethodAddParamFloat(arg)
        end
    end

    return true
end

local function drainOrphanedHandles()
    if #orphanedHandles == 0 then
        return
    end

    local nowFrame <const> = GetFrameCount()
    local kept = {}

    for i = #orphanedHandles, 1, -1 do
        local entry <const> = orphanedHandles[i]

        if IsScaleformMovieMethodReturnValueReady(entry.handle) then
            GetScaleformMovieMethodReturnValueInt(entry.handle)
            if entry.seq > lastReadySeq then
                lastReadySeq = entry.seq
            end
        elseif entry.seq > lastReadySeq and nowFrame - entry.frame < 30 then
            kept[#kept + 1] = entry
        end
    end

    local n <const> = #kept
    for i = 1, n // 2 do
        kept[i], kept[n - i + 1] = kept[n - i + 1], kept[i]
    end

    orphanedHandles = kept
end

local function reserveReturnSlots(count)
    drainOrphanedHandles()

    local frame <const> = GetFrameCount()
    if frame == queuedReturnFrame and queuedReturnCount + count > BATCH_MAX then
        Wait(0)
        drainOrphanedHandles()
    end

    local nowFrame <const> = GetFrameCount()
    if nowFrame ~= queuedReturnFrame then
        queuedReturnFrame = nowFrame
        queuedReturnCount = 0
    end

    return math.max(0, PENDING_HARD_MAX - #orphanedHandles)
end

local function trackReturnQueued()
    returnSeq = returnSeq + 1
    queuedReturnCount = queuedReturnCount + 1
    return returnSeq, GetFrameCount()
end

local function markReturnReady(seq)
    if seq > lastReadySeq then
        lastReadySeq = seq
        drainOrphanedHandles()
    end
end

local function recordOrphanedHandle(handle, seq, frame)
    if seq > lastReadySeq then
        orphanedHandles[#orphanedHandles + 1] = { handle = handle, seq = seq, frame = frame }
    end
end

local function call(name, args, asInt)
    if reserveReturnSlots(1) < 1 then
        trace("return queue full, skipping call", name)
        return nil
    end

    if not begin(name, args) then
        return nil
    end

    local handle <const> = EndScaleformMovieMethodReturnValue()
    local seq <const>, frame <const> = trackReturnQueued()

    if not waitFor(RETURN_TIMEOUT, function() return IsScaleformMovieMethodReturnValueReady(handle) end) then
        recordOrphanedHandle(handle, seq, frame)
        return nil
    end

    markReturnReady(seq)

    if asInt then
        return GetScaleformMovieMethodReturnValueInt(handle)
    end

    return GetScaleformMovieMethodReturnValueString(handle) or ""
end

function Frontend.Call(name, args)
    return call(name, args)
end

function Frontend.CallInt(name, args)
    return call(name, args, true)
end

Frontend.STOPPED = "frontend: read stopped"

Frontend.ShouldStop = nil

function Frontend.StopIfAsked()
    if Frontend.ShouldStop and Frontend.ShouldStop() then
        error(Frontend.STOPPED, 0)
    end
end

function Frontend.Batch(calls, asInt)
    local results = {}

    local function ask(from, to)
        Frontend.StopIfAsked()

        local requested <const> = to - from + 1
        local budget <const> = reserveReturnSlots(requested)
        if budget < 1 then
            trace("return queue saturated, aborting batch", calls[from][1], #orphanedHandles)
            return true, 0
        end

        local actualTo <const> = math.min(to, from + budget - 1)
        local handles = {}
        local seqs = {}
        local frames = {}
        local asked = 0

        for i = from, actualTo do
            if begin(calls[i][1], calls[i][2]) then
                local handle <const> = EndScaleformMovieMethodReturnValue()
                handles[i] = handle
                seqs[i], frames[i] = trackReturnQueued()
                asked = asked + 1
            end
        end

        if asked == 0 then
            return true, 0
        end

        waitFor(RETURN_TIMEOUT, function()
            for _, handle in pairs(handles) do
                if not IsScaleformMovieMethodReturnValueReady(handle) then
                    return false
                end
            end

            return true
        end)

        local answered = 0
        local maxReadySeq = 0

        for i = from, actualTo do
            local handle <const> = handles[i]

            if handle and IsScaleformMovieMethodReturnValueReady(handle) then
                results[i] = asInt and GetScaleformMovieMethodReturnValueInt(handle)
                    or (GetScaleformMovieMethodReturnValueString(handle) or "")
                answered = answered + 1
                if seqs[i] > maxReadySeq then
                    maxReadySeq = seqs[i]
                end
            end
        end

        if maxReadySeq > 0 then
            markReturnReady(maxReadySeq)
        end

        for i = from, actualTo do
            local handle <const> = handles[i]

            if handle and results[i] == nil then
                recordOrphanedHandle(handle, seqs[i], frames[i])
            end
        end

        return answered == 0, actualTo - from + 1
    end

    local stalled = false
    local from = 1

    while from <= #calls do
        local isStalled <const>, consumed <const> = ask(from, math.min(from + BATCH_MAX - 1, #calls))
        if isStalled or consumed <= 0 then
            stalled = true
            break
        end

        from = from + consumed
    end

    if not stalled then
        for i = 1, #calls do
            if results[i] == nil then
                local isStalled <const> = ask(i, i)
                if isStalled then
                    break
                end

                if results[i] == nil then
                    trace("no answer", calls[i][1], table.concat(calls[i][2] or {}, ","))
                end
            end
        end
    end

    return results
end

local function isError(result)
    return result == nil or result:sub(1, 4) == "ERR|"
end

Frontend.IsError = isError

function Frontend.ReadTexts(name, argLists)
    local texts, pending = {}, {}

    for i = 1, #argLists do
        texts[i] = ""
        pending[i] = i
    end

    for _ = 1, TEXT_MAX_CHUNKS do
        if #pending == 0 then
            break
        end

        local calls = {}

        for k, i in ipairs(pending) do
            local args <const> = { table.unpack(argLists[i]) }

            args[#args + 1] = utf8.len(texts[i]) or #texts[i]
            calls[k] = { name, args }
        end

        local chunks <const> = Frontend.Batch(calls)
        local nextPending = {}

        for k, i in ipairs(pending) do
            local chunk <const> = chunks[k]

            if chunk and not isError(chunk) then
                texts[i] = texts[i] .. chunk

                if #chunk >= TEXT_CHUNK_FULL_BYTES then
                    nextPending[#nextPending + 1] = i
                end
            end
        end

        pending = nextPending
    end

    return texts
end

function Frontend.Navigate(name, args)
    if IsWarningMessageActive() then
        return "ERR|warning"
    end

    while GetFrameCount() == lastNavigationFrame do
        Wait(0)
    end

    lastNavigationFrame = GetFrameCount()

    local result <const> = call(name, args)

    if name == "ENTER_KEYMAP_CATEGORY" and result == "ENTERED" then
        lastCategoryEnterAt = GetGameTimer()
    end

    return result
end

local function lockFrontend()
    if not isFrontendLocked then
        TakeControlOfFrontend()
        isFrontendLocked = true
    end
end

local function unlockFrontend()
    if isFrontendLocked then
        ReleaseControlOfFrontend()
        isFrontendLocked = false
    end
end

local isTakingInput = false

local function withInput(action, skipThrottle)
    if not skipThrottle then
        local remaining <const> = lastInputAt + INPUT_THROTTLE - GetGameTimer()

        if remaining > 0 then
            Wait(remaining)
        end
    end

    isTakingInput = true

    unlockFrontend()
    Wait(0)

    local result <const> = action()

    lastInputAt = GetGameTimer()
    waitFrames(INPUT_FRAMES)

    isTakingInput = false

    if isOpen and IsPauseMenuActive() then
        lockFrontend()
    end

    return result
end

function Frontend.Press(control, settleFrames)
    withInput(function()
        for _ = 1, 2 do
            EnableControlAction(FRONTEND_PAD, control, true)
            SetControlNormal(FRONTEND_PAD, control, 1.0)
            Wait(0)
        end

        waitFrames((settleFrames or 2) + 1)
    end)
end

function Frontend.Tap(control, skipThrottle)
    withInput(function()
        EnableControlAction(FRONTEND_PAD, control, true)
        SetControlNormal(FRONTEND_PAD, control, 1.0)
        Wait(0)
    end, skipThrottle)
end

function Frontend.MenuState()
    local raw <const> = call("GET_MENU_STATE")

    if isError(raw) or raw == "" then
        return nil
    end

    local parts = {}

    for part in (raw .. "|"):gmatch("(.-)|") do
        parts[#parts + 1] = math.tointeger(tonumber(part)) or -1
    end

    return {
        menuId = parts[1],
        level = parts[2],
        uniqueId = parts[3],
        categoryRow = parts[4],
        settingRow = parts[5],
        highlightedPref = parts[6],
        revision = parts[9] or -1,
    }
end

function Frontend.IsGfxDirty()
    return isOpen and PauseMenuIsContextActive(GFX_DIRTY) == true
end

function Frontend.IsOpen()
    return isOpen
end

function Frontend.IsSupported()
    return isSupported
end

function Frontend.Warning()
    if not IsWarningMessageActive() then
        return nil
    end

    return WARNING_KINDS[GetWarningMessageTitleHash()] or "unknown"
end

local function markClosed()
    local wasWarning <const> = isOpen and IsWarningMessageActive()

    isOpen = false
    isReady = false
    currentTab = nil
    isInKeymap = false

    unlockFrontend()
    SetMouseCursorVisibleInMenus(true)
    SEED.KeepFramesOverFrontend(OWNER, false)

    silenceToken = silenceToken + 1

    local token <const> = silenceToken

    SEED.SetTimeout(SILENT_LINGER, function()
        if token == silenceToken then
            StopAudioScene(SILENT_SCENE)
        end
    end)

    if wasWarning and Frontend.OnWarning then
        Frontend.OnWarning(false, nil)
    end
end

local watchToken = 0

local function watchMenu()
    watchToken = watchToken + 1

    local token <const> = watchToken

    m:Thread(function()
        local wasWarning = false

        while isOpen and token == watchToken do
            if not isTakingInput then
                SuppressFrontendRenderingThisFrame()
            end

            SetMouseCursorVisible(false)

            if isReady and not IsPauseMenuActive() then
                trace("closed by someone else")
                markClosed()
                return
            end

            local warning <const> = IsWarningMessageActive()

            if warning ~= wasWarning then
                wasWarning = warning

                if Frontend.OnWarning then
                    Frontend.OnWarning(warning, warning and Frontend.Warning() or nil)
                end
            end

            Wait(0)
        end
    end)
end

function Frontend.Close()
    isReady = false

    if IsPauseMenuActive() then
        unlockFrontend()

        if GetPauseMenuState() ~= PM_SHUTTING_DOWN then
            SetFrontendActive(false)
        end
    end

    local nextTry = GetGameTimer() + CLOSE_RETRY

    local isClosed <const> = waitFor(CLOSE_TIMEOUT, function()
        SuppressFrontendRenderingThisFrame()

        if IsPauseMenuActive() and GetGameTimer() >= nextTry then
            SetFrontendActive(false)
            nextTry = GetGameTimer() + CLOSE_RETRY
        end

        return not IsPauseMenuActive()
    end)

    if not isClosed then
        trace("close: the menu stays open", Frontend.Warning() or "no warning")
        SetFrontendActive(false)
    end

    markClosed()

    return isClosed
end

function Frontend.Open()
    if isOpen and IsPauseMenuActive() then
        return true
    end

    if isOpen then
        markClosed()
    end

    if IsPauseMenuActive() or GetPauseMenuState() ~= 0 then
        SetFrontendActive(false)
        waitFor(CLOSE_TIMEOUT, function() return not IsPauseMenuActive() and GetPauseMenuState() == 0 end)
    end

    SEED.KeepFramesOverFrontend(OWNER, true)

    silenceToken = silenceToken + 1

    if not IsAudioSceneActive(SILENT_SCENE) then
        StartAudioScene(SILENT_SCENE)
        Wait(0)
    end

    ActivateFrontendMenu(LANDING_MENU, false, SETTINGS_UNIQUE_ID)
    SuppressFrontendRenderingThisFrame()
    SetMouseCursorVisibleInMenus(false)

    isOpen = true
    isReady = false
    currentTab = nil
    isInKeymap = false

    watchMenu()

    local isStealthy <const> = waitFor(OPEN_TIMEOUT, function() return call("SET_STEALTH", { true }) == "OK" end)

    local isLoaded <const> = isStealthy
        and waitFor(OPEN_TIMEOUT, function()
            return GetPauseMenuState() == PM_READY and IsFrontendReadyForControl() == true
        end)
        and waitFor(LEVEL_TIMEOUT, function()
            local state <const> = Frontend.MenuState()
            return state ~= nil and state.level >= 1
        end)

    isSupported = isStealthy

    if not isLoaded then
        trace("open: did not load", isStealthy and "stealth" or "no stealth", GetPauseMenuState())
        Frontend.Close()
        return false
    end

    isReady = true
    lockFrontend()
    lastInputAt = GetGameTimer()

    return true
end

local function isFatal(result)
    return isError(result) and result ~= "ERR|list_not_ready"
end

function Frontend.EnterTab(tab)
    if isInKeymap then
        if Frontend.OnBeforeCloseKeymap then
            pcall(Frontend.OnBeforeCloseKeymap)
        end

        trace("tab: menu opened again", "from the key bindings", currentTab, tab)
        Frontend.Close()
    elseif currentTab ~= nil and currentTab ~= tab and Frontend.IsGfxDirty() then
        trace("tab: menu opened again", "a value is pending", currentTab, tab)
        Frontend.Close()
    end

    if not Frontend.Open() then
        return false
    end

    local limit <const> = GetGameTimer() + ENTER_TIMEOUT

    while GetGameTimer() < limit do
        local result <const> = Frontend.Navigate("ENTER_TAB", { tab })

        if result == "ENTERED" or result == "ALREADY" then
            if result == "ENTERED" then
                call("SET_STEALTH", { true })
            end

            currentTab = tab

            waitFor(FILL_TIMEOUT, function() return (call("GET_SETTINGS_COUNT", nil, true) or 0) > 0 end)

            return true
        end

        if isFatal(result) then
            trace("tab: not entered", tab, result)
            return false
        end
    end

    trace("tab: timeout", tab)

    return false
end

function Frontend.CurrentTab()
    return currentTab
end

local function controlOf(style)
    if style == 1 or (style >= 10 and style < 20) then
        return "list"
    end

    if style == 2 or (style >= 20 and style < 30) then
        return "slider"
    end

    return "none"
end

function Frontend.ReadRows()
    local count <const> = call("GET_SETTINGS_COUNT", nil, true)

    if count == nil or count <= 0 then
        return {}
    end

    local calls = {}

    for i = 1, count do
        calls[i] = { "GET_SETTINGS_ROW", { i - 1 } }
    end

    local raws <const> = Frontend.Batch(calls)
    local rows = {}

    for i = 1, count do
        local raw <const> = raws[i]

        if raw and not isError(raw) then
            local parts = {}

            for part in (raw .. "|"):gmatch("(.-)|") do
                parts[#parts + 1] = part
            end

            if #parts >= 9 then
                local style <const> = math.tointeger(tonumber(parts[2])) or 0

                rows[#rows + 1] = {
                    row = i - 1,
                    pref = math.tointeger(tonumber(parts[1])) or -1,
                    style = style,
                    value = math.tointeger(tonumber(parts[3])) or 0,
                    max = math.tointeger(tonumber(parts[4])) or 0,
                    active = math.tointeger(tonumber(parts[5])) or 0,
                    optionCount = math.tointeger(tonumber(parts[7])) or 0,
                    codeBuilt = parts[8] == "1",
                    kind = parts[9],
                    control = controlOf(style),
                }
            end
        end
    end

    return rows
end

function Frontend.RowsByPref()
    local byPref = {}

    for _, row in ipairs(Frontend.ReadRows()) do
        if row.kind == "pref" then
            byPref[row.pref] = row
        end
    end

    return byPref
end

function Frontend.ReadRowTexts(requests)
    local argLists = {}

    for i, request in ipairs(requests) do
        argLists[i] = { request.row, request.part }
    end

    return Frontend.ReadTexts("GET_SETTINGS_TEXT", argLists)
end

function Frontend.SetPref(pref, value)
    return Frontend.Navigate("SET_PREF", { pref, value })
end

function Frontend.StepPref(pref, direction)
    return withInput(function()
        return Frontend.Navigate("STEP_PREF", { pref, direction < 0 and -1 or 1 })
    end)
end

function Frontend.KeymapState()
    local raw <const> = call("GET_KEYMAP_STATE")
    local parts = {}

    for part in ((raw or "") .. "|"):gmatch("(.-)|") do
        parts[#parts + 1] = math.tointeger(tonumber(part)) or -1
    end

    return {
        inKeymap = parts[1] == 1,
        level = parts[2] or -1,
        categoryRow = parts[3] or -1,
        capturing = parts[6] == 1,
    }
end

function Frontend.NavigateUntil(name, args, done)
    local limit <const> = GetGameTimer() + ENTER_TIMEOUT

    while GetGameTimer() < limit do
        local result <const> = Frontend.Navigate(name, args)

        if result and done[result] then
            return result
        end

        if isFatal(result) then
            trace(name, result)
            return nil
        end
    end

    trace(name, "timeout")

    return nil
end

function Frontend.EnterKeymap()
    if isInKeymap and isOpen and IsPauseMenuActive() and Frontend.KeymapState().inKeymap then
        return true
    end

    if currentTab ~= nil and Frontend.IsGfxDirty() then
        Frontend.Close()
    end

    if not Frontend.Open() then
        return false
    end

    if not Frontend.NavigateUntil("ENTER_KEYMAP", {}, { ENTERED = true, ALREADY = true }) then
        return false
    end

    if not waitFor(ENTER_TIMEOUT, function() return Frontend.KeymapState().inKeymap end) then
        trace("keymap: the page did not load")
        return false
    end

    isInKeymap = true
    currentTab = nil
    call("SET_STEALTH", { true })

    return true
end

function Frontend.LeaveKeymap()
    local settle <const> = lastCategoryEnterAt + CATEGORY_INPUT_DELAY - GetGameTimer()

    if settle > 0 then
        Wait(settle)
    end

    for _ = 1, LEAVE_STEPS do
        if IsWarningMessageActive() then
            return Frontend.Warning() or "unknown"
        end

        local state <const> = Frontend.KeymapState()

        if not state.inKeymap then
            isInKeymap = false
            return "left"
        end

        Frontend.Tap(Frontend.Input.CANCEL, true)

        waitFor(LEAVE_STEP_TIMEOUT, function()
            local now <const> = Frontend.KeymapState()
            return IsWarningMessageActive() or not now.inKeymap or now.level ~= state.level
        end)

        Wait(0)
    end

    if IsWarningMessageActive() then
        return Frontend.Warning() or "unknown"
    end

    if Frontend.KeymapState().inKeymap then
        return "stuck"
    end

    isInKeymap = false
    return "left"
end

function Frontend.IsInKeymap()
    return isInKeymap
end

function Frontend.Acquire()
    if isBusy then
        return false
    end

    isBusy = true

    return true
end

function Frontend.Release()
    isBusy = false
end

function Frontend.IsBusy()
    return isBusy
end

m:OnStop(function()
    if isOpen then
        unlockFrontend()
        SetFrontendActive(false)
        SetMouseCursorVisibleInMenus(true)
    end

    StopAudioScene(SILENT_SCENE)

    SEED.KeepFramesOverFrontend(OWNER, false)
end)
