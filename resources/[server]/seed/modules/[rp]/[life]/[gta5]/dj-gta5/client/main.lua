--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('dj-gta5')
local CFG = m:CFG()

local music = Modules.Get('music-gta5')

local jobsBuilder = Modules.Get('jobsbuilder')

local djMenu = nil
local playListMenu = nil
local soundOptionsMenu = nil
local co2Menu = nil
local confettiMenu = nil

local lastTurntable = nil
local djMenuOnClose = nil

local PLAYLIST_KVP <const> = 'dj_playlist_sounds'

local ERRORS <const> = {
    [0x1] = i18n('generic_error'),
    [0x2] = i18n('dj_name_invalid'),
    [0x3] = i18n('dj_not_permission'),
    [0x4] = i18n('dj_volume_not_valid'),
    [0x5] = i18n('dj_playlist_full'),
    [0x7] = i18n('not_enough_space'),
    [0x8] = i18n('too_much_boomboxs'),
    [0x9] = i18nU('action_repeated_too_fast'),
    [0xB] = i18n('dj_track_unavailable'),
    [0xC] = i18n('too_far'),
    [0xD] = i18n('dj_no_co2_machine'),
    [0xE] = i18n('dj_confetti_running'),
    [0xF] = i18n('dj_no_confetti_zone')
}

m.playlistSounds = {}

function m.HandleGenericError(err)
    if err then
        local errorMessage = ERRORS[err]

        if errorMessage then
            GAME.Notification(errorMessage)
        end

        return true
    end

    return false
end

local handleGenericError = m.HandleGenericError

m:OnNet('notifyError', handleGenericError)

local function savePlaylist()
    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(PLAYLIST_KVP), json.encode(m.playlistSounds))
end

local function updatePlaylistSound(soundId, options, delete)
    local sound = m.playlistSounds[soundId]
    if not sound then
        return
    end

    for optionName, optionValue in pairs(options) do
        sound[optionName] = optionValue
    end

    if delete then
        m.playlistSounds[soundId] = nil
    end

    savePlaylist()
end

function m.AddSoundToPlaylist(soundId, label, trackId, volume)
    m.playlistSounds[soundId] = { label = label, trackId = trackId, volume = volume }
    savePlaylist()
end

local function dropUnavailableTracks()
    if #music.GetCatalogue() == 0 then
        return
    end

    for soundId, sound in pairs(m.playlistSounds) do
        if not music.GetTrack(sound.trackId) then
            updatePlaylistSound(soundId, {}, true)
        end
    end
end

local function playRandomVehicleRadioSound(id)
    dropUnavailableTracks()

    local sounds = {}
    for _, sound in pairs(m.playlistSounds) do
        sounds[#sounds + 1] = sound
    end

    if #sounds == 0 then
        GAME.Notification('Aucun son dans la playlist !')
        return
    end

    local randomSound = sounds[math.random(#sounds)]
    m:EmitServer("playVehicleRadioSound", id, { trackId = randomSound.trackId, volume = randomSound.volume })

    GAME.Notification('Le son va être joué !')
end

local CO2 <const> = CFG.Co2Cannon
local CONFETTI <const> = CFG.Confetti

local function formatRemaining(ms)
    local seconds = math.ceil(ms / 1000)
    if seconds <= 0 then
        return i18n('dj_ready')
    end

    if seconds < 60 then
        return ('%d s'):format(seconds)
    end

    return ('%d:%02d'):format(seconds // 60, seconds % 60)
end

local co2Countdown = { running = false }
local confettiCountdown = { running = false }

local function runCountdown(countdown)
    if countdown.running then
        return
    end

    countdown.running = true

    CreateThread(function()
        local shownText = nil

        while countdown.button and countdown.state and countdown.menu:IsVisible() do
            local remainingMs = (countdown.state.readyAt or 0) - GetGameTimer()
            local text = formatRemaining(remainingMs)

            if text ~= shownText then
                countdown.button:SetRightText(text)
                shownText = text
            end

            if remainingMs <= 0 then
                break
            end

            Wait(200)
        end

        countdown.running = false
    end)
end

local function restartCountdown(countdown, remainingMs)
    if not countdown.state then
        return
    end

    countdown.state.readyAt = GetGameTimer() + remainingMs
    runCountdown(countdown)
end

local function attachCountdown(countdown, id, menu, button, state)
    countdown.id, countdown.menu, countdown.button, countdown.state = id, menu, button, state
    button:SetRightText(formatRemaining((state.readyAt or 0) - GetGameTimer()))
end

local function addBoundedList(menu, label, icon, bounds, value, format, onChange)
    local step = bounds.Step or 1

    local labels = {}
    for listed = bounds.Min, bounds.Max, step do
        labels[#labels + 1] = format:format(listed)
    end

    local function indexOf(listed)
        return (listed - bounds.Min) // step + 1
    end

    local list = menu:AddList(label, labels, nil, indexOf(value)):SetIcon(icon)
    list:on('listChange', function(index)
        onChange(bounds.Min + (index - 1) * step, function(previous)
            list:SetListIndex(indexOf(previous))
        end)
    end)

    return list
end

local function loadCo2Menu(id, co2)
    co2Menu:SetDisablePlayerControls(djMenu:GetDisablePlayerControls())
    co2Menu:Reset()

    local fireButton = co2Menu:AddButton(i18n('dj_co2_fire')):SetIcon('rocket')
    attachCountdown(co2Countdown, id, co2Menu, fireButton, co2)
    fireButton:on('buttonPress', function()
        m:EmitServerCb('fireCo2', function(err, remainingMs)
            if type(remainingMs) == 'number' then
                restartCountdown(co2Countdown, remainingMs)
            end

            handleGenericError(err)
        end, id)
    end)

    local function setSetting(key, value, putBack)
        m:EmitServerCb('setCo2Setting', function(err, state)
            if handleGenericError(err) or not state then
                putBack(co2[key])
                return
            end

            co2.durationS, co2.intensity = state.durationS, state.intensity
            restartCountdown(co2Countdown, state.remainingMs)
        end, id, key, value)
    end

    addBoundedList(co2Menu, i18n('dj_co2_duration'), 'timer', CO2.DurationS, co2.durationS, '%d s', function(value, putBack)
        setSetting('durationS', value, putBack)
    end)

    addBoundedList(co2Menu, i18n('dj_co2_intensity'), 'gauge', CO2.Intensity, co2.intensity, '%d', function(value, putBack)
        setSetting('intensity', value, putBack)
    end)
end

local function getConfettiColourChoices()
    local choices = { CONFETTI.MULTICOLOUR }
    for _, colour in ipairs(CONFETTI.Colours) do
        choices[#choices + 1] = colour
    end

    return choices
end

local function loadConfettiMenu(id, confetti)
    confettiMenu:SetDisablePlayerControls(djMenu:GetDisablePlayerControls())
    confettiMenu:Reset()

    local startButton = confettiMenu:AddButton(i18n('dj_confetti_start')):SetIcon('party-popper')
    attachCountdown(confettiCountdown, id, confettiMenu, startButton, confetti)
    startButton:on('buttonPress', function()
        m:EmitServerCb('startConfetti', function(err, remainingMs)
            if type(remainingMs) == 'number' then
                restartCountdown(confettiCountdown, remainingMs)
            end

            handleGenericError(err)
        end, id)
    end)

    local function setSetting(key, value, putBack)
        m:EmitServerCb('setConfettiSetting', function(err, state)
            if handleGenericError(err) or not state then
                putBack(confetti[key])
                return
            end

            confetti.durationS, confetti.colour = state.durationS, state.colour
        end, id, key, value)
    end

    addBoundedList(confettiMenu, i18n('dj_confetti_duration'), 'timer', CONFETTI.DurationS, confetti.durationS, '%d s', function(value, putBack)
        setSetting('durationS', value, putBack)
    end)

    local colours = getConfettiColourChoices()
    local labels, current = {}, 1
    for i, colour in ipairs(colours) do
        labels[i] = colour == CONFETTI.MULTICOLOUR and i18n('dj_confetti_multicolour') or i18nU(colour)

        if colour == confetti.colour then
            current = i
        end
    end

    local colourList = confettiMenu:AddList(i18n('layouts.words.color'), labels, nil, current):SetIcon('palette')
    colourList:on('listChange', function(index)
        setSetting('colour', colours[index], function(previous)
            for i, colour in ipairs(colours) do
                if colour == previous then
                    colourList:SetListIndex(i)
                    return
                end
            end
        end)
    end)
end

local djMenuLoadGen = 0
local pendingDjOnClose = nil

local function invokeAndClearDjOnClose()
    local fn = djMenuOnClose
    djMenuOnClose = nil
    if fn then
        fn()
    end
end

function m.LoadDjMenu(id, _type, onClose, parentMenu)
    local isVehicleRadio = _type == 'VEHICLE_RADIO'
    djMenuLoadGen = djMenuLoadGen + 1
    local loadGen = djMenuLoadGen

    if pendingDjOnClose and pendingDjOnClose ~= onClose then
        local supersededOnClose = pendingDjOnClose
        pendingDjOnClose = nil
        supersededOnClose()
    end
    pendingDjOnClose = not isVehicleRadio and onClose or nil

    local function show()
        if not parentMenu and SEED.Classes.xMenu.IsAnyMenuOpened() then
            if onClose then
                onClose()
            end
            return
        end

        djMenu:SetDisablePlayerControls(not isVehicleRadio)
        djMenu:Reset()
        djMenu:AddButton(i18n('playlist')):SetIcon('list-music'):on('buttonPress', function()
            m.LoadPlaylistMenu(id, _type)
            djMenu:SwitchTo(playListMenu)
        end)

        djMenu:AddButton(i18n('dj_random_playlist')):SetIcon('shuffle'):on('buttonPress', function()
            if isVehicleRadio then
                playRandomVehicleRadioSound(id)
            else
                m:EmitServer('launchRandom', _type, id)
            end
        end)

        djMenu:AddButton(i18n('pause')):SetIcon('pause'):on('buttonPress', function()
            m:EmitServer('pauseMusic', _type, id)
        end)

        djMenu:AddButton(i18n('dj_resume')):SetIcon('play'):on('buttonPress', function()
            m:EmitServer('resumeMusic', _type, id)
        end)

        local co2 = _type == 'TURNTABLE' and lastTurntable.co2
        if co2 then
            djMenu:AddButton(i18n('dj_co2_cannon')):SetIcon('cloud-fog'):SetRightText('➤'):on('buttonPress', function()
                loadCo2Menu(id, co2)
                djMenu:SwitchTo(co2Menu)
                runCountdown(co2Countdown)
            end)
        end

        local confetti = _type == 'TURNTABLE' and lastTurntable.confetti
        if confetti then
            djMenu:AddButton(i18n('dj_confetti')):SetIcon('party-popper'):SetRightText('➤'):on('buttonPress', function()
                loadConfettiMenu(id, confetti)
                djMenu:SwitchTo(confettiMenu)
                runCountdown(confettiCountdown)
            end)
        end

        local jobsbuilder = _type == 'TURNTABLE' and Modules.Get('jobsbuilder')
        local barSchema = jobsbuilder and jobsbuilder.Schema('bar')
        if barSchema and barSchema.HasDancerPoles and barSchema.HasDancerPoles(id) then
            djMenu:AddButton(i18n('poledance_dancers')):SetIcon('users'):SetRightText('➤'):on('buttonPress', function()
                barSchema.OpenServicesMenu(id, djMenu)
            end)
        end

        if barSchema and barSchema.HasPrivateBooths and barSchema.HasPrivateBooths(id) then
            djMenu:AddButton(i18n('poledance_private_dance')):SetIcon('sparkles'):SetRightText('➤'):on('buttonPress', function()
                barSchema.OpenPrivateDanceMenu(id, djMenu)
            end)
        end

        if _type == 'TURNTABLE' then
            local distanceInput = djMenu:AddInput('Distance', tostring(lastTurntable.distance), '6 - 60m'):SetIcon('ruler')
            distanceInput:on('inputChange', function(value)
                local distance = tonumber(value)
                distance = distance and math.tointeger(math.floor(distance)) or nil

                if not distance or distance < 6 or distance > 60 then
                    GAME.Notification("Distance invalide !", 6)
                    distanceInput:SetValue(tostring(lastTurntable.distance))
                    return
                end

                lastTurntable.distance = distance
                m:EmitServer('setDistance', _type, id, distance)
            end)
        end

        local prevOnClose = djMenuOnClose
        djMenuOnClose = onClose
        local shown
        if parentMenu then
            shown = parentMenu:SwitchTo(djMenu)
        else
            shown = djMenu:Show(true)
        end
        if shown == false then
            djMenuOnClose = prevOnClose
            if onClose then
                onClose()
            end
        end
    end

    if isVehicleRadio then
        return show()
    end

    m:EmitServerCb('getTurntable', function(turntable)
        if loadGen ~= djMenuLoadGen then
            return
        end
        pendingDjOnClose = nil

        if not turntable or (not parentMenu and SEED.Classes.xMenu.IsAnyMenuOpened()) then
            if onClose then
                onClose()
            end
            return
        end

        for _, state in pairs({ co2 = turntable.co2, confetti = turntable.confetti }) do
            state.readyAt = GetGameTimer() + state.remainingMs
        end

        lastTurntable = turntable
        show()
    end, _type, id)
end

local function loadSoundOptionsMenu(id, sound, _type)
    soundOptionsMenu:SetDisablePlayerControls(djMenu:GetDisablePlayerControls())
    soundOptionsMenu:Reset()

    soundOptionsMenu:AddButton(i18n('dj_play_sound')):SetIcon('play'):on('buttonPress', function()
        if _type == 'VEHICLE_RADIO' then
            m:EmitServer("playVehicleRadioSound", id, { trackId = sound.trackId, volume = sound.volume })
        else
            m:EmitServer("playSound", _type, id, sound.id)
        end

        GAME.Notification('Le son va être joué !')
    end)

    local labelInput = soundOptionsMenu:AddInput(i18n('rename'), sound.label, i18n('dj_my_sound')):SetIcon('pencil'):SetMaxLength(30):SetMinLength(4)
    labelInput:on('inputChange', function(value)
        if _type == 'VEHICLE_RADIO' then
            updatePlaylistSound(sound.id, { label = value })
            sound.label = value
            return
        end

        m:EmitServerCb("editSoundLabel", function(err)
            if handleGenericError(err) then
                labelInput:SetValue(sound.label)
                return
            end

            updatePlaylistSound(sound.id, { label = value })
            sound.label = value
        end, _type, id, sound.id, value)
    end)

    local function volumeText()
        return tostring(math.floor((sound.volume or 1.0) * 100))
    end

    local soundRef = _type == 'VEHICLE_RADIO' and sound.trackId or sound.id

    local volumeInput = soundOptionsMenu:AddInput(i18n('dj_change_volume'), volumeText(), '0 - 100'):SetIcon('volume-2')
    volumeInput:on('inputChange', function(value)
        local percent = tonumber(value)

        if not percent or not (percent >= 0 and percent <= 100) then
            GAME.Notification('Volume invalide !')
            volumeInput:SetValue(volumeText())
            return
        end

        local volume = percent / 100

        m:EmitServerCb("editSoundVolume", function(err)
            if handleGenericError(err) then
                volumeInput:SetValue(volumeText())
                return
            end

            updatePlaylistSound(sound.id, { volume = volume })
            sound.volume = volume
        end, _type, id, soundRef, volume)
    end)

    soundOptionsMenu:AddButton(i18nU('delete')):SetIcon('trash'):on('buttonPress', function()
        m:EmitServerCb("deleteSound", function(err, sounds)
            if handleGenericError(err) then
                return
            end

            updatePlaylistSound(sound.id, {}, true)

            if _type ~= 'VEHICLE_RADIO' then
                lastTurntable.sounds = sounds
            end

            m.LoadPlaylistMenu(id, _type)
            soundOptionsMenu:Show(false)
        end, _type, id, soundRef)
    end)
end

local function addTrackToPlaylist(id, _type, track)
    if _type == 'VEHICLE_RADIO' then
        for _, sound in pairs(m.playlistSounds) do
            if sound.trackId == track.id then
                GAME.Notification(i18n('dj_already_in_playlist'))
                return
            end
        end

        m.AddSoundToPlaylist(('vehicleRadio_%s'):format(Utils.String.GetRandom(8)), track.title, track.id, 1.0)
        m.LoadPlaylistMenu(id, _type)

        GAME.Notification('Son ajouté à la playlist !')
        return
    end

    m:EmitServerCb("addSound", function(err, soundId, sounds)
        if handleGenericError(err) then
            return
        end

        for i = 1, #sounds do
            local sound = sounds[i]

            if sound.id == soundId then
                m.AddSoundToPlaylist(soundId, sound.label, track.id, sound.volume)
                break
            end
        end

        lastTurntable.sounds = sounds
        m.LoadPlaylistMenu(id, _type)
    end, _type, id, track.id, 1.0)
end

function m.LoadPlaylistMenu(id, _type)
    playListMenu:SetDisablePlayerControls(djMenu:GetDisablePlayerControls())
    playListMenu:Reset()

    local isVehicleRadio = _type == 'VEHICLE_RADIO'

    if isVehicleRadio then
        dropUnavailableTracks()
    end

    playListMenu:AddButton(i18n('dj_browse')):SetIcon('library'):on('buttonPress', function()
        music.Browse({
            title = i18n('dj_browse_title'),
            parentMenu = playListMenu,
            onPick = function(track)
                addTrackToPlaylist(id, _type, track)
            end,
            onClose = function(goingToMenu)
                if not goingToMenu then
                    invokeAndClearDjOnClose()
                end
            end
        })
    end)

    local sounds = isVehicleRadio and m.playlistSounds or lastTurntable.sounds

    for uniqueId, sound in pairs(sounds) do
        if not sound.id then
            sound.id = uniqueId
        end

        local soundBtn = playListMenu:AddButton(sound.label)

        if sound.playing then
            soundBtn:SetIcon('music')
        end

        soundBtn:on('buttonPress', function()
            loadSoundOptionsMenu(id, sound, _type)
            playListMenu:SwitchTo(soundOptionsMenu)
        end)
    end
end

SEED.On('playerSpawned', function()
    local djPlaylistSounds = GetResourceKvpString(CPlayer.GetCharacterExclusiveKvpKey(PLAYLIST_KVP))
    m.playlistSounds = djPlaylistSounds and json.decode(djPlaylistSounds) or m.playlistSounds
end)

function m.CastPlay(kind)
    return function(targetId, track, cb, offset)
        m:EmitServerCb('castTrack', function(err)
            local failed = handleGenericError(err)

            if cb then
                cb(not failed)
            end
        end, kind, targetId, track.id, offset)
    end
end

m:OnNet('co2Jets', function(id, machines, durationS, intensity, intervalMs)
    if co2Countdown.id == id and type(intervalMs) == 'number' then
        restartCountdown(co2Countdown, intervalMs)
    end

    if type(machines) ~= 'table' or #machines == 0 then
        return
    end

    local copies = math.max(CO2.Intensity.Min, math.min(CO2.Intensity.Max, math.tointeger(intensity) or CO2.Intensity.Default))
    local durationMs = math.max(CO2.DurationS.Min, math.min(CO2.DurationS.Max, tonumber(durationS) or CO2.DurationS.Default)) * 1000
    local offset, rotation = CO2.Offset, CO2.Rotation

    CreateThread(function()
        GAME.RequestNamedPtfxAsset(CO2.Asset)

        local handles = {}
        for i = 1, #machines do
            local machine = machines[i]
            local heading = math.rad(machine.w)
            local cosH, sinH = math.cos(heading), math.sin(heading)

            local x = machine.x + offset.x * cosH - offset.y * sinH
            local y = machine.y + offset.x * sinH + offset.y * cosH
            local z = machine.z + offset.z

            for _ = 1, copies do
                UseParticleFxAsset(CO2.Asset)
                handles[#handles + 1] = StartParticleFxLoopedAtCoord(CO2.Effect, x, y, z, rotation.x, rotation.y, machine.w + rotation.z, CO2.Scale, false, false, false, false)
            end
        end

        Wait(durationMs)

        for i = 1, #handles do
            StopParticleFxLooped(handles[i], false)
        end
    end)
end)

local function isInZone(zone, x, y)
    local inside = false
    local j = #zone

    for i = 1, #zone do
        local a, b = zone[i], zone[j]

        if (a.y > y) ~= (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x then
            inside = not inside
        end

        j = i
    end

    return inside
end

local function getZoneArea(zone)
    local area = 0.0
    local j = #zone

    for i = 1, #zone do
        area = area + (zone[j].x + zone[i].x) * (zone[j].y - zone[i].y)
        j = i
    end

    return math.abs(area) / 2
end

m:OnNet('confetti', function(id, zone, durationMs, colour)
    if confettiCountdown.id == id and type(durationMs) == 'number' then
        restartCountdown(confettiCountdown, durationMs)
    end

    if type(zone) ~= 'table' or #zone < 3 or type(durationMs) ~= 'number' then
        return
    end

    durationMs = math.min(durationMs, CONFETTI.DurationS.Max * 1000)

    local effects = {}
    for _, known in ipairs(CONFETTI.Colours) do
        if colour == CONFETTI.MULTICOLOUR or colour == known then
            effects[#effects + 1] = CONFETTI.EffectPrefix .. known
        end
    end

    if #effects == 0 then
        return
    end

    CreateThread(function()
        GAME.RequestNamedPtfxAsset(CONFETTI.Asset)

        local minX, minY, maxX, maxY, z = math.huge, math.huge, -math.huge, -math.huge, 0.0
        for i = 1, #zone do
            local point = zone[i]
            minX, minY = math.min(minX, point.x), math.min(minY, point.y)
            maxX, maxY = math.max(maxX, point.x), math.max(maxY, point.y)
            z = z + point.z
        end
        z = z / #zone + CONFETTI.Height

        local burstsPerTick = math.max(1, math.min(CONFETTI.MaxBurstsPerTick, math.ceil(getZoneArea(zone) / CONFETTI.AreaPerBurst)))
        local endsAt = GetGameTimer() + durationMs

        while GetGameTimer() < endsAt do
            for _ = 1, burstsPerTick do
                for _ = 1, 8 do
                    local x, y = minX + math.random() * (maxX - minX), minY + math.random() * (maxY - minY)

                    if isInZone(zone, x, y) then
                        UseParticleFxAsset(CONFETTI.Asset)
                        StartParticleFxNonLoopedAtCoord(effects[math.random(#effects)], x, y, z, 0.0, 0.0, math.random() * 360.0, CONFETTI.Scale, false, false, false)
                        break
                    end
                end
            end

            Wait(CONFETTI.TickMs)
        end
    end)
end)

m:OnStart(function()
    music.RegisterCastTarget('TURNTABLE', {
        label = i18n('dj_turntable'),
        icon = 'disc',
        list = function()
            local targets = {}
            local playerCoords = GetEntityCoords(CPlayer().Ped)

            for societyId, bar in pairs(jobsBuilder.Schema('bar').nodesBySocietyId) do
                local distance = bar.djMenu and #(playerCoords - bar.djMenu)

                if distance and distance <= m.TurntableControlRange then
                    targets[#targets + 1] = { id = societyId, label = i18n('dj_turntable'), subtitle = ('%d m'):format(math.floor(distance)) }
                end
            end

            return targets
        end,
        play = m.CastPlay('TURNTABLE')
    })
end)

m:OnStart(function()
    local function onMenuTreeClosed(_, goingToMenu)
        if not goingToMenu then
            invokeAndClearDjOnClose()
        end
    end

    djMenu = SEED.Classes.xMenu('dj_menu', 'Platines DJ', i18n('actions_list'), true, true)
    djMenu:on('close', onMenuTreeClosed)
    playListMenu = SEED.Classes.xMenu('dj_playlist_menu', i18n('playlist'), i18n('songs'), true, true)
    playListMenu:on('close', onMenuTreeClosed)
    soundOptionsMenu = SEED.Classes.xMenu('dj_sound_option_menu', i18n('layouts.words.options'), i18n('dj_setting_sound'), true, true)
    soundOptionsMenu:on('close', onMenuTreeClosed)
    co2Menu = SEED.Classes.xMenu('dj_co2_menu', i18n('dj_co2_cannon'), i18n('actions_list'), true, true)
    co2Menu:on('close', onMenuTreeClosed)
    confettiMenu = SEED.Classes.xMenu('dj_confetti_menu', i18n('dj_confetti'), i18n('actions_list'), true, true)
    confettiMenu:on('close', onMenuTreeClosed)
end)
