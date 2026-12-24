local m <const> = iAm("orbis-event-gta5")

local CFG <const> = m:CFG()

local isGlitchTimecycleRunning = false
local areGlitchEffectsEnabled = true
local glitchTimecycleId = 0
local isEventTimecycleActive = false
local moonTexture = nil
local isMoonHidden = false

local MOON_TEXTURE_DICTIONARY <const> = "platform:/textures/skydome"
local MOON_TEXTURE_NAME <const> = "moon-new"
local MOON_RUNTIME_DICTIONARY <const> = "orbis_event_moon"
local MOON_TRANSPARENT_TEXTURE <const> = "transparent"
local MOON_TRANSPARENT_URL <const> = "https://cdn.slanting.io/global/unityrp/events/orbis/transparent.png"
local MOON_MORSE_MESSAGE <const> = { "...-", "...--" }

function m.AreGlitchEffectsEnabled()
    return areGlitchEffectsEnabled
end

function m.RestoreMoonTexture()
    isMoonHidden = false
    RemoveReplaceTexture(MOON_TEXTURE_DICTIONARY, MOON_TEXTURE_NAME)
end

function m.HideMoonTexture()
    isMoonHidden = true

    if moonTexture then
        AddReplaceTexture(MOON_TEXTURE_DICTIONARY, MOON_TEXTURE_NAME, MOON_RUNTIME_DICTIONARY, MOON_TRANSPARENT_TEXTURE)
        return
    end

    moonTexture = CreateRuntimeTxd(MOON_RUNTIME_DICTIONARY)
    SEED.ImageToBase64(MOON_TRANSPARENT_URL, function(err, base64)
        if err then
            IO.Debug("Failed to load transparent moon texture: ", MOON_TRANSPARENT_URL)
            moonTexture = nil
            return
        end

        CreateRuntimeTextureFromImage(moonTexture, MOON_TRANSPARENT_TEXTURE, base64)

        if isMoonHidden then
            AddReplaceTexture(MOON_TEXTURE_DICTIONARY, MOON_TEXTURE_NAME, MOON_RUNTIME_DICTIONARY, MOON_TRANSPARENT_TEXTURE)
        end
    end, 80, 80, 1.0, nil, true)
end

function m.StartEventTimecycle()
    isEventTimecycleActive = true
    SetTimecycleModifier("cops")
    SetTimecycleModifierStrength(1.0)
end

function m.StopEventTimecycle()
    isEventTimecycleActive = false
    ClearTimecycleModifier()
end

function m.PlayWakeUpTimecycle(duration)
    CreateThread(function()
        local startedAt <const> = GetGameTimer()
        SetTimecycleModifier("PlayerWakeUp")

        while true do
            local progress = (GetGameTimer() - startedAt) / duration
            if progress >= 1 then
                break
            end

            SetTimecycleModifierStrength(1.0 - progress)
            Wait(0)
        end

        ClearTimecycleModifier()
    end)
end

function m.SetGlitchEffectsEnabled(enabled)
    areGlitchEffectsEnabled = enabled

    if enabled then
        return
    end

    ClearTimecycleModifier()

    if isEventTimecycleActive then
        m.StartEventTimecycle()
    end
end

local function playMoonBlink()
    CreateThread(function()
        if isMoonHidden then
            return
        end

        for letterIndex, letter in ipairs(MOON_MORSE_MESSAGE) do
            for symbolIndex = 1, #letter do
                if isMoonHidden then
                    m.HideMoonTexture()
                    return
                end

                if not m.AreGlitchEffectsEnabled() then
                    m.RestoreMoonTexture()
                    return
                end

                AddReplaceTexture(MOON_TEXTURE_DICTIONARY, MOON_TEXTURE_NAME, MOON_RUNTIME_DICTIONARY, MOON_TRANSPARENT_TEXTURE)
                Wait(letter:sub(symbolIndex, symbolIndex) == "-" and 300 or 100)
                m.RestoreMoonTexture()

                if symbolIndex < #letter then
                    Wait(100)
                end
            end

            if letterIndex < #MOON_MORSE_MESSAGE then
                Wait(300)
            end
        end

        m.RestoreMoonTexture()
    end)
end

function m.PlayMoonGlitch()
    if isMoonHidden or not m.AreGlitchEffectsEnabled() then
        return
    end

    if moonTexture then
        playMoonBlink()
        return
    end

    moonTexture = CreateRuntimeTxd(MOON_RUNTIME_DICTIONARY)

    SEED.ImageToBase64(MOON_TRANSPARENT_URL, function(err, base64)
        if err then
            IO.Debug("Failed to load transparent moon texture: ", MOON_TRANSPARENT_URL)
            moonTexture = nil
            return
        end

        CreateRuntimeTextureFromImage(moonTexture, MOON_TRANSPARENT_TEXTURE, base64)
        playMoonBlink()
    end, 80, 80, 1.0, nil, true)
end

function m.PlayGlitchTimecycle(force)
    if not force and not areGlitchEffectsEnabled then
        return
    end

    CreateThread(function()
        PlaySoundFrontend(-1, "End_Squelch", "CB_RADIO_SFX", false)
        SetTimecycleModifier("ArenaEMP")
        SetTimecycleModifierStrength(1.3)
        Wait(250)

        if not force and not areGlitchEffectsEnabled then
            ClearTimecycleModifier()

            if isEventTimecycleActive then
                m.StartEventTimecycle()
            end

            return
        end

        m.PlayMoonGlitch()
        Wait(250)

        if not force and not areGlitchEffectsEnabled then
            ClearTimecycleModifier()

            if isEventTimecycleActive then
                m.StartEventTimecycle()
            end

            return
        end

        ClearTimecycleModifier()

        if isEventTimecycleActive then
            m.StartEventTimecycle()
        end
    end)
end

function m.StartGlitchTimecycles()
    if isGlitchTimecycleRunning then
        return
    end

    isGlitchTimecycleRunning = true
    glitchTimecycleId = glitchTimecycleId + 1
    local currentGlitchTimecycleId <const> = glitchTimecycleId

    CreateThread(function()
        while isGlitchTimecycleRunning and currentGlitchTimecycleId == glitchTimecycleId do
            Wait(math.random(CFG.glitch.minDelayMs, CFG.glitch.maxDelayMs))

            if not isGlitchTimecycleRunning or currentGlitchTimecycleId ~= glitchTimecycleId then
                break
            end

            m.PlayGlitchTimecycle()
        end
    end)
end

function m.StopGlitchTimecycles()
    isGlitchTimecycleRunning = false
    areGlitchEffectsEnabled = true
    glitchTimecycleId = glitchTimecycleId + 1

    ClearTimecycleModifier()
    m.RestoreMoonTexture()
end
