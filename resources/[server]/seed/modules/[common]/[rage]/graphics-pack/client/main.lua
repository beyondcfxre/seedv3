--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("graphics-pack")

local ui = Modules.Get("ui")

local pausemenu = Modules.Get("pausemenu")

local SETTING <const> = "graphics.preset"
local KVP_PRESET <const> = "graphics-pack:preset"
local DEFAULT_PRESET <const> = "auto"
local PRESETS <const> = { "auto", "none", "limited", "full" }
local PRESET_FILES <const> = { limited = "mid", full = "high" }
local VANILLA_FILE <const> = "gta"

local MISSING_KEYS_PRESET <const> = "limited"

local TIMECYCLE_KEYS <const> = { "^Tonemapping%.", "^Exposure%.", "^Adaptation%." }

local CALLS_PER_FRAME <const> = 4
local CALLS_PER_FRAME_HIDDEN <const> = 30

local READS_PER_FRAME <const> = 20
local READS_PER_FRAME_HIDDEN <const> = 200

local PATCH_PER_FRAME <const> = 100
local PATCH_PER_FRAME_HIDDEN <const> = 800

local PROGRESS_INTERVAL <const> = 200

local SKIPPED <const> = { ["weather.CycleDuration"] = true }

local PLATFORMS <const> = { x64 = true, ps3 = true, ps4 = true, ps5 = true, xb1 = true, xbsx = true, xenon = true, durango = true, orbis = true }

local valid = {}
for _, name in ipairs(PRESETS) do
    valid[name] = true
end

local presets = {}

local applied = {}

local base = {}

local extraKeys = {}
local extraRead = true

local selected
local target
local custom = false
local ready = false
local initializing = true
local loading = false
local progress = 0
local worker = false

local function isTimecycleKey(key)
    for i = 1, #TIMECYCLE_KEYS do
        if key:match(TIMECYCLE_KEYS[i]) then
            return true
        end
    end

    return false
end

local function isScreenHidden()
    return GetIsLoadingScreenActive() or IsScreenFadedOut()
end

local function toFloat32(value)
    return (string.unpack("f", string.pack("f", value)))
end

local function getSetting(key)
    local ok, value = pcall(GetVisualSettingFloat, key)
    if ok then
        return value
    end
end

local function parseFile(name, skipTimecycle)
    local raw <const> = m.ReadPackFile(("visualsettings/%s.dat"):format(name))
    if not raw then
        return nil
    end

    local settings = {}
    for line in raw:gmatch("[^\r\n]+") do
        line = line:gsub("#.*", ""):gsub("//.*", "")
        local key, value = line:match("^%s*(%S+)%s+(%S+)")
        value = value and tonumber((value:gsub("f$", "")))

        if key and value and not SKIPPED[key] and not PLATFORMS[key:match("%.(%w+)$")]
            and not (skipTimecycle and isTimecycleKey(key)) then
            settings[#settings + 1] = { key, toFloat32(value) }
        end
    end

    return settings
end

local function isCustom(base, vanilla)
    local accepted = {}
    for _, setting in ipairs(vanilla) do
        accepted[setting[1]] = accepted[setting[1]] or {}
        accepted[setting[1]][setting[2]] = true
    end

    for key, values in pairs(accepted) do
        local value = base[key]
        if value == nil or not values[value] then
            return true, key
        end
    end

    return false
end

local function buildNone()
    local none, seen = {}, {}

    for _, name in ipairs({ MISSING_KEYS_PRESET, "full" }) do
        for _, setting in ipairs(presets[name] or {}) do
            local key <const> = setting[1]

            if not seen[key] then
                seen[key] = true

                local value <const> = base[key]
                none[#none + 1] = { key, value or setting[2], value == nil }
            end
        end
    end

    presets.none = none
end

local function resolve(name)
    if GetConvar("nve", "true") == "false" then
        return "none"
    end

    if name == "auto" then
        return custom and "none" or "limited"
    end

    return name
end

local function init()
    if not m.WaitForPack() then
        return false
    end

    local timecycle <const> = m.LoadTimecycleData()

    for name, file in pairs(PRESET_FILES) do
        presets[name] = parseFile(file, not timecycle)
        if not presets[name] then
            valid[name] = nil
        end
    end

    local vanilla <const> = parseFile(VANILLA_FILE)
    if not vanilla then
        return false
    end

    local keys, seen = {}, {}
    for _, setting in ipairs(vanilla) do
        if not seen[setting[1]] then
            seen[setting[1]] = true
            keys[#keys + 1] = setting[1]
        end
    end

    base = {}
    for i = 1, #keys do
        base[keys[i]] = getSetting(keys[i])
    end

    local differingKey
    custom, differingKey = isCustom(base, vanilla)
    if custom then
        IO.Info(("graphics-pack: player visual settings differ from vanilla GTA (%s = %s), \"auto\" resolves to \"none\""):format(differingKey, tostring(base[differingKey])))
    end

    extraKeys = {}
    for _, name in ipairs({ MISSING_KEYS_PRESET, "full" }) do
        for _, setting in ipairs(presets[name] or {}) do
            if not seen[setting[1]] then
                seen[setting[1]] = true
                extraKeys[#extraKeys + 1] = setting[1]
            end
        end
    end
    extraRead = not custom or #extraKeys == 0

    buildNone()

    for key, value in pairs(base) do
        applied[key] = value
    end

    if timecycle then
        m.DetectPatchState()
    end

    return true
end

local function pendingFor(name)
    local pending = {}
    for _, setting in ipairs(presets[name]) do
        local current = applied[setting[1]]
        if current ~= setting[2] and not (setting[3] and current == nil) then
            pending[#pending + 1] = setting
        end
    end

    return pending
end

local function run()
    worker = true

    while true do
        local name <const> = target

        m.SetTier(name)

        local reads <const> = (name ~= "none" and not extraRead) and #extraKeys or 0
        local read = 0

        while target == name and read < reads do
            for _ = 1, isScreenHidden() and READS_PER_FRAME_HIDDEN or READS_PER_FRAME do
                if read >= reads then
                    break
                end

                read = read + 1
                local key <const> = extraKeys[read]
                local value <const> = getSetting(key)

                if value ~= nil then
                    base[key] = value
                    applied[key] = value
                end
            end

            Wait(0)
        end

        if read > 0 then
            buildNone()
            extraRead = read >= reads
        end

        local pending <const> = pendingFor(name)
        local patch <const> = m.HasTimecycleData() and m.NeedsPatch(name) and m.NewPatch(name) or nil

        local total <const> = #pending + (patch and patch.total or 0)
        local i = 0

        while target == name and (i < #pending or (patch and not patch.finished)) do
            local hidden <const> = isScreenHidden()

            for _ = 1, hidden and CALLS_PER_FRAME_HIDDEN or CALLS_PER_FRAME do
                if i >= #pending then
                    break
                end

                i = i + 1
                local key, value = pending[i][1], pending[i][2]
                SetVisualSettingFloat(key, value)
                applied[key] = value
            end

            if patch then
                m.StepPatch(patch, hidden and PATCH_PER_FRAME_HIDDEN or PATCH_PER_FRAME)
            end

            progress = total > 0 and math.min(1.0, (i + (patch and patch.done or 0)) / total) or 1.0
            Wait(0)
        end

        if target == name then
            break
        end
    end

    loading = false
    progress = 1
    worker = false
end

local function request(name)
    target = name
    loading = true
    progress = 0

    if not worker then
        CreateThread(run)
    end
end

function m.IsLoading()
    return initializing or loading
end

function m.GetPreset()
    return selected
end

function m.SetPreset(name)
    if not ready or not valid[name] then
        return false
    end

    selected = name
    SetResourceKvp(KVP_PRESET, name)

    local resolved <const> = resolve(name)
    if resolved ~= target then
        request(resolved)
    end

    return true
end

function m.GetState()
    return { preset = selected, resolved = target, custom = custom, naturalVision = m.IsNaturalVision(), loading = m.IsLoading(), progress = progress }
end

local function sendProgress(value)
    ui.SendHud({ action = "pauseMenu_setSettingProgress", id = SETTING, progress = value })
end

local isWatching = false

local function watchProgress()
    if isWatching then
        return
    end

    isWatching = true

    m:Thread(function()
        local sent = nil

        while loading do
            local percent <const> = math.floor(progress * 100)
            if percent ~= sent then
                sent = percent
                sendProgress(progress)
            end

            Wait(PROGRESS_INTERVAL)
        end

        isWatching = false
        sendProgress(nil)
    end)
end

local function applyFromMenu(preset)
    if not m.SetPreset(preset) then
        IO.Warn("graphics-pack: preset refused", preset)
        pausemenu.SendSettings()
        return
    end

    watchProgress()
end

pausemenu.RegisterSetting(SETTING, DEFAULT_PRESET, applyFromMenu, m.GetPreset)

m:Thread(function()
    ready = init()

    if ready then
        local saved = GetResourceKvpString(KVP_PRESET)
        if not valid[saved] then
            saved = DEFAULT_PRESET
        end

        selected = saved
        request(resolve(saved))
    end

    initializing = false

    AddConvarChangeListener("nve", function()
        if not selected then
            return
        end

        local resolved <const> = resolve(selected)
        if resolved ~= target then
            request(resolved)
        end
    end)
end)
