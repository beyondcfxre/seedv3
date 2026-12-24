--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pausemenu")

local ui = Modules.Get("ui")

if not IS_GTA5 then
    return
end

local Frontend <const> = m.Frontend
local Tab <const> = Frontend.Tab
local Input <const> = Frontend.Input
local trace <const> = Frontend.Trace
local waitFor <const> = Frontend.WaitFor

local SUPPORTED_BUILDS <const> = { [3889] = true }

local LANDING_MENU <const> = `FE_MENU_VERSION_LANDING_MENU`

local CHANGE_TIMEOUT <const> = 1000
local CHANGE_RETRY <const> = 400

local WARNING_TIMEOUT <const> = 8000

local WARNING_COUNTDOWN <const> = `GFX_WARNING_BODY`
local WARNING_RESTART <const> = `GFX_RESTART_BODY`
local WARNING_ONLINE <const> = `GFX_WARNING_MP`
local GFX_COUNTDOWN_SECONDS <const> = 15

local DEVICE_SETTLE <const> = 3000
local DEVICE_STABLE <const> = 1000
local DEVICE_SETTLE_TIMEOUT <const> = 12000
local APPLY_SETTLE <const> = 500
local REVERT_STEPS <const> = 60

local CAUTION_INPUT_DELAY <const> = 300
local CAUTION_TRIES <const> = 8
local CAUTION_TIMEOUT <const> = 500
local CAUTION_TITLES <const> = { [2055607490] = true, [`WRN_AIMING`] = true }

local IDLE_CLOSE <const> = 60000

local OLD_KVPS <const> = { "pausemenu:gameSettings:gfx", "pausemenu:gameSettings:mutedSfx" }

local PREFS <const> = {
    [0] = { key = "controllerLayout" },
    [1] = { key = "controllerLayoutFps" },
    [3] = { key = "vibration", toggle = true },
    [4] = { key = "targetConfig", cautions = true },
    [5] = { key = "invertLook", toggle = true },
    [6] = { key = "controllerSensitivity" },
    [47] = { key = "sniperZoom", toggle = true },
    [127] = { key = "fpsLookSensitivity" },
    [128] = { key = "fpsAimSensitivity" },
    [129] = { key = "fpsAimDeadzone" },
    [130] = { key = "fpsAimAcceleration" },
    [131] = { key = "aimDeadzone" },
    [132] = { key = "aimAcceleration" },
    [140] = { key = "lookAroundSensitivity" },
    [170] = { key = "alternateHandbrake", toggle = true },
    [171] = { key = "alternateDriveby" },
    [112] = { key = "mouseType" },
    [113] = { key = "mouseDrive" },
    [114] = { key = "mouseFly" },
    [115] = { key = "mouseSub" },
    [116] = { key = "mouseOnFootScale" },
    [117] = { key = "mouseDrivingScale" },
    [118] = { key = "mousePlaneScale" },
    [119] = { key = "mouseHeliScale" },
    [120] = { key = "mouseSubScale" },
    [121] = { key = "mouseWeightScale" },
    [122] = { key = "mouseAcceleration", toggle = true },
    [123] = { key = "kbmToggleAim", toggle = true },
    [141] = { key = "invertMouse", toggle = true },
    [142] = { key = "invertMouseFlying", toggle = true },
    [143] = { key = "invertMouseSub", toggle = true },
    [144] = { key = "swapRollYawMouseFlying" },
    [145] = { key = "mouseAutocenterBike" },
    [146] = { key = "mouseAutocenterCar" },
    [147] = { key = "mouseAutocenterPlane" },
    [179] = { key = "fpsDefaultAimType" },
    [8] = { key = "sfxVolume" },
    [9] = { key = "musicVolume" },
    [11] = { key = "speakerOutput" },
    [43] = { key = "diagBoost" },
    [175] = { key = "audioMuteOnFocusLoss", toggle = true },
    [17] = { key = "cameraHeight" },
    [125] = { key = "fpsPersistantView", toggle = true },
    [126] = { key = "fpsFieldOfView" },
    [133] = { key = "fpsAutoLevel", toggle = true },
    [134] = { key = "fpsRagdoll", toggle = true },
    [135] = { key = "fpsCombatroll", toggle = true },
    [136] = { key = "fpsHeadbob", toggle = true },
    [137] = { key = "fpsThirdPersonCover", toggle = true },
    [138] = { key = "hoodCamera", toggle = true },
    [139] = { key = "fpsVehAutoCenter", toggle = true },
    [180] = { key = "fpsRelativeVehicleCameraDrivebyAiming", toggle = true },
    [15] = { key = "gamma" },
    [27] = { key = "skfx", toggle = true },
    [28] = { key = "subtitles", toggle = true },
    [29] = { key = "radarMode", hidden = true },
    [30] = { key = "displayHud", toggle = true },
    [31] = { key = "reticule" },
    [32] = { key = "reticuleSize" },
    [33] = { key = "displayGps", toggle = true },
    [34] = { key = "safezoneSize" },
    [178] = { key = "measurementSystem" },
    [62] = { key = "vidVsync", reset = true },
    [64] = { key = "gfxTextureBudget", arrowsOnly = true },
    [66] = { key = "vidPauseOnFocusLoss", toggle = true },
    [67] = { key = "gfxDxVersion", readonly = true },
    [68] = { key = "gfxTextureQuality", restart = true },
    [69] = { key = "gfxShaderQuality", restart = true },
    [70] = { key = "gfxShadowQuality", reset = true },
    [71] = { key = "gfxReflectionQuality", reset = true },
    [72] = { key = "gfxReflectionMsaa", reset = true },
    [73] = { key = "gfxWaterQuality", reset = true },
    [74] = { key = "gfxParticlesQuality", restart = true },
    [75] = { key = "gfxGrassQuality", restart = true },
    [76] = { key = "gfxShadowSoftness", reset = true },
    [77] = { key = "gfxCityDensity" },
    [78] = { key = "gfxPopVariety" },
    [79] = { key = "gfxFxaa", toggle = true },
    [80] = { key = "gfxMsaa", reset = true, confirm = true },
    [81] = { key = "vidRenderResolution", reset = true },
    [83] = { key = "gfxAnisotropicFiltering" },
    [84] = { key = "gfxAmbientOcclusion", reset = true },
    [85] = { key = "gfxTessellation" },
    [86] = { key = "gfxPostFx", reset = true, confirm = true },
    [87] = { key = "gfxDof", toggle = true },
    [88] = { key = "gfxMbStrength" },
    [89] = { key = "gfxDistScale" },
    [96] = { key = "gfxIgnoreLimits", toggle = true, cautions = true },
    [56] = {
        key = "vidScreenType",
        reset = true,
        confirm = true,
        labels = { "VID_FULLSCREEN", "VID_SCR_WIN", "VID_SCR_BORDERLESS" },
        texts = { "Full Screen (Exclusive)", "Windowed", "Windowed (Borderless)", [0] = "Full Screen" },
    },
    [57] = { key = "vidResolution", reset = true, confirm = true },
    [58] = { key = "vidRefreshRate", reset = true, confirm = true },
    [60] = { key = "vidMonitor", readonly = true },
    [61] = { key = "vidAspect", reset = true },
    [90] = { key = "advGfxLongShadows", toggle = true },
    [91] = { key = "advGfxUltraShadows", toggle = true, reset = true },
    [92] = { key = "advGfxHdFlight", toggle = true },
    [94] = { key = "advGfxShadowsDistMult" },
}

local CATEGORY_TABS <const> = {
    controller = Tab.CONTROLLER,
    keyboardMouse = Tab.KEYBOARD,
    audio = Tab.AUDIO,
    camera = Tab.CAMERA,
    display = Tab.DISPLAY,
    graphics = Tab.GRAPHICS,
    advanced = Tab.ADVANCED,
}

local TAB_CATEGORIES <const> = {}

for category, tab in pairs(CATEGORY_TABS) do
    TAB_CATEGORIES[tab] = category
end

local GFX_TABS <const> = { [Tab.GRAPHICS] = true, [Tab.ADVANCED] = true }

local isBuildSupported <const> = SUPPORTED_BUILDS[GetGameBuildNumber()] == true

local pendingDecision = nil

local textCache = {}

local cleanValues = {}

local moves = {}

local heldValues = {}

local lastUseAt = 0

for _, kvp in ipairs(OLD_KVPS) do
    DeleteResourceKvp(kvp)
end

local function isServerSet(key)
    local forced <const> = GlobalState.forcedProfile

    return type(forced) == "table" and forced[key] == true
end

local function isSupported()
    return isBuildSupported and Frontend.IsSupported() ~= false
end

local function okCaution()
    for _ = 1, CAUTION_TRIES do
        if not IsWarningMessageActive() then
            return true
        end

        Wait(CAUTION_INPUT_DELAY)
        Frontend.Press(Input.ACCEPT, 4)
    end

    return not IsWarningMessageActive()
end

local function closeFrontend()
    if not Frontend.IsOpen() then
        return
    end

    if IsWarningMessageActive() then
        local title <const> = GetWarningMessageTitleHash()

        trace("close: a question is up", title)

        if CAUTION_TITLES[title] and not okCaution() then
            trace("close: the caution stays up", title)
        end
    end

    Frontend.Close()
end

local function enterCategory(category)
    local tab <const> = CATEGORY_TABS[category]
    local current <const> = Frontend.CurrentTab()

    for heldTab, held in pairs(heldValues) do
        if heldTab ~= tab and next(held) ~= nil then
            return false, TAB_CATEGORIES[heldTab]
        end
    end

    if Frontend.IsOpen() and not Frontend.IsInKeymap() and current ~= nil and current ~= tab and Frontend.IsGfxDirty() then
        return false, TAB_CATEGORIES[current]
    end

    if not Frontend.EnterTab(tab) then
        error(("page %s not entered"):format(category))
    end

    return true, nil
end

local function isStepped(row)
    return row.codeBuilt and row.control == "list"
end

local function valueOf(row, text)
    return isStepped(row) and ("t:" .. (text or "")) or tostring(row.value)
end

local function indexOf(list, text)
    for i, entry in ipairs(list) do
        if entry == text then
            return i - 1
        end
    end

    return nil
end

local function textIndexOf(info, text)
    if not info then
        return nil
    end

    if info.labels then
        for i, label in ipairs(info.labels) do
            if GetLabelText(label) == text then
                return i - 1
            end
        end
    end

    if not info.texts then
        return nil
    end

    if info.texts[0] == text then
        return #info.texts - 1
    end

    return indexOf(info.texts, text)
end

local function readPage(category)
    local tab <const> = CATEGORY_TABS[category]
    local isGfx <const> = GFX_TABS[tab] == true
    local rows <const> = Frontend.ReadRows()
    local requests, entries = {}, {}

    for _, row in ipairs(rows) do
        if row.kind == "pref" and row.control ~= "none" then
            local cacheKey <const> = ("%d|%d|%d|%d|%d"):format(tab, row.row, row.pref, row.style, row.optionCount)
            local entry = { row = row, cacheKey = cacheKey }

            if textCache[cacheKey] == nil then
                entry.labelAt = #requests + 1
                requests[#requests + 1] = { row = row.row, part = -1 }

                if row.control == "list" and not row.codeBuilt then
                    entry.optionsAt = #requests + 1

                    for part = 0, row.optionCount - 1 do
                        requests[#requests + 1] = { row = row.row, part = part }
                    end
                end
            end

            if isStepped(row) then
                entry.textAt = #requests + 1
                requests[#requests + 1] = { row = row.row, part = 0 }
            end

            entries[#entries + 1] = entry
        end
    end

    local texts <const> = Frontend.ReadRowTexts(requests)
    local isDirty <const> = isGfx and Frontend.IsGfxDirty()
    local clean <const> = isGfx and cleanValues[tab] or nil
    local held <const> = heldValues[tab] or {}
    local values = {}
    local settings = {}

    for _, entry in ipairs(entries) do
        local row <const> = entry.row

        if entry.labelAt then
            local options = {}

            for part = 0, (entry.optionsAt and row.optionCount or 0) - 1 do
                options[part + 1] = texts[entry.optionsAt + part]
            end

            textCache[entry.cacheKey] = { label = texts[entry.labelAt], options = options }
        end

        local cached <const> = textCache[entry.cacheKey]
        local text <const> = entry.textAt and texts[entry.textAt] or nil
        local info <const> = PREFS[row.pref]
        local key <const> = info and info.key or ("pref" .. row.pref)
        local value <const> = valueOf(row, text)
        local isRowStepped <const> = isStepped(row)

        values[row.pref] = value

        if info and info.hidden then
            goto continue
        end

        local kind = "list"

        if row.control == "slider" then
            kind = "slider"
        elseif info and info.toggle and not row.codeBuilt and #cached.options == 2 then
            kind = "toggle"
        end

        local lock = nil

        if info and info.readonly then
            lock = "native"
        elseif isServerSet(key) then
            lock = "server"
        elseif row.active == 0 then
            lock = "game"
        end

        settings[#settings + 1] = {
            key = key,
            pref = row.pref,
            kind = kind,
            label = cached.label,
            options = isRowStepped and { text or "" } or (kind ~= "slider" and cached.options or nil),
            stepped = isRowStepped,
            textIndex = isRowStepped and textIndexOf(info, text or "") or nil,
            value = isRowStepped and 0 or (held[row.pref] or row.value),
            max = kind == "slider" and row.max or nil,
            lock = lock,
            changed = held[row.pref] ~= nil
                or (isDirty and not (info and info.arrowsOnly) and clean ~= nil and clean[row.pref] ~= nil
                    and clean[row.pref] ~= value),
            confirm = info ~= nil and info.confirm == true,
            restart = info ~= nil and info.restart == true,
        }

        ::continue::
    end

    if isGfx and not isDirty then
        cleanValues[tab] = values
        moves[tab] = nil
    end

    return { id = category, gfx = isGfx, dirty = isDirty or next(held) ~= nil, settings = settings }
end

local function findRow(pref)
    return Frontend.RowsByPref()[pref]
end

local function noteMove(move)
    local tab <const> = Frontend.CurrentTab()

    if not GFX_TABS[tab] then
        return
    end

    local list <const> = moves[tab] or {}

    moves[tab] = list
    list[#list + 1] = move
end

local function change(give, isRepeatable)
    local tries <const> = isRepeatable and 2 or 1

    for try = 1, tries do
        local revision <const> = Frontend.CallInt("GET_SETTINGS_REVISION")

        if Frontend.IsError(give()) then
            return false
        end

        local isDrawn <const> = waitFor(try < tries and CHANGE_RETRY or CHANGE_TIMEOUT, function()
            return Frontend.CallInt("GET_SETTINGS_REVISION") ~= revision
        end)

        if isDrawn then
            return true
        end
    end

    return false
end

local function stepTo(pref, target)
    local row <const> = findRow(pref)

    if row == nil then
        return false
    end

    local direction <const> = target > row.value and 1 or -1

    for _ = 1, math.abs(target - row.value) do
        if not change(function() return Frontend.StepPref(pref, direction) end, false) then
            return false
        end
    end

    return true
end

local function answerCaution(pref)
    local info <const> = PREFS[pref]

    if not (info and info.cautions) or not waitFor(CAUTION_TIMEOUT, IsWarningMessageActive) then
        return
    end

    if not okCaution() then
        trace("caution: still up", info.key)
    end
end

local function isChangeable(row)
    if row == nil or row.kind ~= "pref" or row.control == "none" or row.active == 0 then
        return false
    end

    local info <const> = PREFS[row.pref]

    return not (info and (info.readonly or isServerSet(info.key)))
end

local function waitDeviceSettled(isBack)
    if not isBack then
        Wait(DEVICE_SETTLE)
    end

    local width, height = GetActiveScreenResolution()
    local stableSince = GetGameTimer()
    local limit <const> = GetGameTimer() + DEVICE_SETTLE_TIMEOUT

    while GetGameTimer() < limit and GetGameTimer() - stableSince < DEVICE_STABLE do
        Wait(250)

        local nextWidth <const>, nextHeight <const> = GetActiveScreenResolution()

        if nextWidth ~= width or nextHeight ~= height then
            width, height = nextWidth, nextHeight
            stableSince = GetGameTimer()
        end
    end
end

local function askPlayer(kind)
    local isPreview <const> = kind == "confirm"
    local decision <const> = promise.new()

    pendingDecision = decision

    if isPreview then
        m.SetMenuBackdrop(false)
    end

    ui.vueUi:SendMessage({ action = "gameSettings_prompt", kind = kind, seconds = isPreview and GFX_COUNTDOWN_SECONDS or nil })

    local endsAt <const> = GetGameTimer() + GFX_COUNTDOWN_SECONDS * 1000

    m:Thread(function()
        while pendingDecision == decision do
            if not m.IsMenuOpen() or (isPreview and GetGameTimer() >= endsAt) or (not isPreview and not IsWarningMessageActive()) then
                decision:resolve(false)
                return
            end

            Wait(100)
        end
    end)

    local accepted <const> = Citizen.Await(decision)
    pendingDecision = nil

    ui.vueUi:SendMessage({ action = "gameSettings_prompt", kind = nil })

    if isPreview then
        m.SetMenuBackdrop(true)
    end

    return accepted == true
end

local function applyGraphics(resets, isRevert)
    if not Frontend.IsGfxDirty() then
        return "applied"
    end

    Frontend.Press(Input.X, 4)

    for _ = 1, 4 do
        waitFor(WARNING_TIMEOUT, function() return IsWarningMessageActive() or not Frontend.IsGfxDirty() end)

        if not IsWarningMessageActive() then
            if resets then
                waitDeviceSettled()
            else
                Wait(APPLY_SETTLE)
            end

            if not IsWarningMessageActive() then
                return Frontend.IsGfxDirty() and "failed" or "applied"
            end
        end

        local warning <const> = GetWarningMessageTitleHash()

        if warning == WARNING_COUNTDOWN then
            Frontend.Press(Input.ACCEPT, 8)
            waitFor(WARNING_TIMEOUT, function() return not IsWarningMessageActive() end)

            waitDeviceSettled(true)

            return isRevert and "applied" or "kept"
        elseif warning == WARNING_RESTART then
            local restart <const> = not isRevert and askPlayer("restart")

            if IsWarningMessageActive() then
                Frontend.Press(restart and Input.ACCEPT or Input.CANCEL, 8)
            end

            return restart and "restart" or "reverted"
        elseif warning ~= WARNING_ONLINE then
            trace("apply: unknown warning", warning)
            Frontend.Press(Input.CANCEL, 8)

            return "failed"
        end

        Frontend.Press(Input.ACCEPT, 8)
        waitFor(WARNING_TIMEOUT, function() return GetWarningMessageTitleHash() ~= WARNING_ONLINE or not IsWarningMessageActive() end)
    end

    return "failed"
end

local function currentValues()
    local requests, rows = {}, {}

    for _, row in ipairs(Frontend.ReadRows()) do
        if row.kind == "pref" then
            rows[#rows + 1] = row

            if isStepped(row) then
                requests[#requests + 1] = { row = row.row, part = 0 }
            end
        end
    end

    local texts <const> = Frontend.ReadRowTexts(requests)
    local values <const> = {}
    local at = 0

    for _, row in ipairs(rows) do
        local text = nil

        if isStepped(row) then
            at = at + 1
            text = texts[at]
        end

        values[row.pref] = valueOf(row, text)
    end

    return values
end

local function pendingResets(tab)
    local clean <const> = cleanValues[tab]

    if clean == nil then
        return true
    end

    for pref, value in pairs(currentValues()) do
        local info <const> = PREFS[pref]

        if clean[pref] ~= value and (info == nil or info.reset or info.confirm or info.restart) then
            return true
        end
    end

    return false
end

local function revertGraphics(undo, clean)
    for i = #undo, 1, -1 do
        local move <const> = undo[i]

        if move.from then
            change(function() return Frontend.SetPref(move.pref, move.from) end, true)
        else
            change(function() return Frontend.StepPref(move.pref, -move.step) end, false)
        end

        answerCaution(move.pref)
    end

    if clean then
        for pref, value in pairs(currentValues()) do
            local old <const> = clean[pref]
            local info <const> = PREFS[pref]

            if old ~= nil and old ~= value and not (info and info.arrowsOnly) and isChangeable(findRow(pref)) then
                trace("revert: still off", pref, value, old)

                if old:sub(1, 2) == "t:" then
                    for _ = 1, REVERT_STEPS do
                        change(function() return Frontend.StepPref(pref, 1) end, false)

                        if currentValues()[pref] == old then
                            break
                        end
                    end
                else
                    change(function() return Frontend.SetPref(pref, math.tointeger(tonumber(old))) end, true)
                end

                answerCaution(pref)
            end
        end
    end

    local status <const> = applyGraphics(true, true)

    return status == "applied" or status == "reverted"
end

local function runJob(job, cb)
    if not isBuildSupported then
        cb({ status = "unsupported" })
        return
    end

    if not Frontend.Acquire() then
        cb({ status = "busy" })
        return
    end

    lastUseAt = GetGameTimer()

    m:Thread(function()
        local ok <const>, result = pcall(job)

        lastUseAt = GetGameTimer()
        Frontend.Release()

        if not ok then
            IO.Warn("pausemenu: game settings", result)
            result = { status = isSupported() and "failed" or "unsupported" }
        end

        cb(result)
    end)
end

local function categoryOf(data)
    return CATEGORY_TABS[data.category] and data.category or nil
end

local function changeOn(category, apply)
    local isEntered <const>, pending <const> = enterCategory(category)

    if not isEntered then
        return { status = "pending", category = pending }
    end

    local isGiven <const> = apply()

    return { status = isGiven == false and "failed" or "ok", page = readPage(category) }
end

local UiReceivers = m.UiReceivers

UiReceivers["gameSettings_get"] = function(_, cb)
    cb({ supported = isSupported() })
end

UiReceivers["gameSettings_page"] = function(data, cb)
    local category <const> = categoryOf(data)

    if category == nil then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        return changeOn(category, function() return nil end)
    end, cb)
end

UiReceivers["gameSettings_set"] = function(data, cb)
    local category <const>, pref <const>, value <const> = categoryOf(data), math.tointeger(data.pref), math.tointeger(data.value)

    if category == nil or pref == nil or value == nil then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        return changeOn(category, function()
            local row <const> = findRow(pref)

            if not isChangeable(row) or isStepped(row) or value < 0 or (row.control == "list" and value >= row.optionCount)
                or (row.control == "slider" and value > row.max) then
                trace("set: refused", pref, value)
                return false
            end

            local info <const> = PREFS[pref]
            if info and info.arrowsOnly then
                local tab <const> = CATEGORY_TABS[category]
                local held <const> = heldValues[tab] or {}

                held[pref] = row.value ~= value and value or nil
                heldValues[tab] = held

                return true
            end

            if row.value == value then
                return true
            end

            local from <const> = row.value
            local isDrawn <const> = change(function() return Frontend.SetPref(pref, value) end, true)

            if isDrawn then
                noteMove({ pref = pref, from = from })
            end

            answerCaution(pref)

            return isDrawn
        end)
    end, cb)
end

UiReceivers["gameSettings_step"] = function(data, cb)
    local category <const>, pref <const> = categoryOf(data), math.tointeger(data.pref)
    local direction <const> = (tonumber(data.direction) or 1) < 0 and -1 or 1

    if category == nil or pref == nil then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        return changeOn(category, function()
            if not isChangeable(findRow(pref)) then
                trace("step: refused", pref)
                return false
            end

            local isDrawn <const> = change(function() return Frontend.StepPref(pref, direction) end, false)

            if isDrawn then
                noteMove({ pref = pref, step = direction })
            end

            answerCaution(pref)

            return isDrawn
        end)
    end, cb)
end

UiReceivers["gameSettings_apply"] = function(data, cb)
    local category <const> = categoryOf(data)

    if category == nil or not GFX_TABS[CATEGORY_TABS[category]] then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        local isEntered <const>, pending <const> = enterCategory(category)

        if not isEntered then
            return { status = "pending", category = pending }
        end

        local tab <const> = CATEGORY_TABS[category]
        local undo <const>, clean <const> = moves[tab] or {}, cleanValues[tab]
        local heldFrom <const> = {}

        for pref, value in pairs(heldValues[tab] or {}) do
            local row <const> = findRow(pref)

            if row and stepTo(pref, value) then
                heldFrom[pref] = row.value
            end
        end

        heldValues[tab] = nil

        local status = applyGraphics(pendingResets(tab))

        if status == "restart" then
            return { status = status }
        end

        local function reenter()
            if not (Frontend.IsOpen() and Frontend.CurrentTab() == tab) then
                enterCategory(category)
            end
        end

        if status == "kept" then
            reenter()

            if askPlayer("confirm") then
                status = "applied"
            else
                reenter()
                status = revertGraphics(undo, clean) and "reverted" or "failed"
            end
        end

        reenter()

        if status == "reverted" then
            for pref, value in pairs(heldFrom) do
                stepTo(pref, value)
            end
        end

        return { status = status, page = readPage(category) }
    end, cb)
end

UiReceivers["gameSettings_discard"] = function(data, cb)
    local category <const> = categoryOf(data)

    if category == nil then
        cb({ status = "failed" })
        return
    end

    runJob(function()
        heldValues = {}
        closeFrontend()

        return changeOn(category, function() return nil end)
    end, cb)
end

UiReceivers["gameSettings_close"] = function(_, cb)
    cb({})

    heldValues = {}

    if Frontend.IsOpen() and not Frontend.IsInKeymap() and Frontend.Acquire() then
        m:Thread(function()
            pcall(closeFrontend)
            Frontend.Release()
        end)
    end
end

UiReceivers["gameSettings_decide"] = function(data, cb)
    cb({})

    if pendingDecision then
        pendingDecision:resolve(data.accept == true)
    end
end

local NATIVE_ACQUIRE_TIMEOUT <const> = 5000

local NATIVE_OPEN_TIMEOUT <const> = 5000

UiReceivers["gameSettings_openNative"] = function(_, cb)
    cb({})

    m:Thread(function()
        if not waitFor(NATIVE_ACQUIRE_TIMEOUT, Frontend.Acquire) then
            trace("openNative: the menu stays taken")
            return
        end

        local ok <const>, isShown = pcall(function()
            pcall(closeFrontend)
            m.OpenFrontendMenu(LANDING_MENU)

            if not waitFor(NATIVE_OPEN_TIMEOUT, IsPauseMenuActive) then
                trace("openNative: the game's menu did not show")
                return false
            end

            while IsPauseMenuActive() do
                Wait(100)
            end

            return true
        end)

        Frontend.Release()

        if not ok then
            IO.Warn("pausemenu: game's menu", isShown)
            return
        end

        if isShown and m.IsMenuOpen() then
            ui.vueUi:SendMessage({ action = "gameSettings_nativeClosed" })
        end
    end)
end

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(1000)

            if Frontend.IsOpen() and not Frontend.IsInKeymap() and not IsWarningMessageActive() then
                local isIdle <const> = GetGameTimer() - lastUseAt > IDLE_CLOSE and not Frontend.IsGfxDirty()

                if (not m.IsMenuOpen() or isIdle) and Frontend.Acquire() then
                    trace("settings: closed", isIdle and "idle" or "the pause menu closed")
                    pcall(closeFrontend)
                    Frontend.Release()
                end
            end
        end
    end)
end)
