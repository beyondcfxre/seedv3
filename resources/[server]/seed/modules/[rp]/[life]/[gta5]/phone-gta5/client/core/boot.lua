--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local VERSION <const> = '2.9.0'
local NEARBY_RANGE <const> = 50.0
local DEV_TEST_APPS <const> = 30

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

local state = {
    fetched = false,
    fetching = false,
    isSetup = false,
    battery = 100,
    open = false,
    disabled = false,
    onScreen = false,
    savedLocations = {},
}

m.phoneState = state

local configReceived = false

local function waitForConfig()
    while not configReceived do
        Wait(0)
    end
end

local function waitForFramework()
    while not m.bridge.IsReady() do
        Wait(500)
    end
end

local function loadJson(path)
    local content = LoadResourceFile(GetCurrentResourceName(), ('%s/%s'):format(m:GetPath(), path))
    local ok, decoded = pcall(json.decode, content or '')

    return ok and type(decoded) == 'table' and decoded or nil
end

local function getConfigFile(name)
    if name == 'config' then
        return loadJson('data/apps.json')
    elseif name == 'defaultSettings' then
        return loadJson('data/defaultSettings.json')
    end
end

local function getPhoneDataPayload()
    return {
        isSetup = state.isSetup,
        phoneNumber = state.number,
        settings = state.settings,
        battery = state.battery,
        serverIdentifier = GetCurrentServerEndpoint(),
    }
end

local function getClientServices()
    local services = m.GetClientServices and m.GetClientServices()
    if not services then
        return nil
    end

    local list = {}

    for i = 1, #services do
        local service = {}
        for k, v in pairs(services[i]) do
            service[k] = v
        end

        if service.onCustomIconClick then
            service.onCustomIconClick = true
        end

        list[i] = service
    end

    return list
end

local function buildConfig()
    local cfg = m:CFG()
    local config = getConfigFile('config') or { apps = {} }
    local video = cfg.Video or {}
    local image = cfg.Image or {}
    local prefixes = cfg.PhoneNumber.Prefixes

    config.valet = {
        enabled = cfg.Valet.Enabled,
        price = cfg.Valet.Price or 0,
        vehicleTypes = cfg.Valet.VehicleTypes or { 'car' },
    }
    config.locations = cfg.Locations
    config.AllowExternal = cfg.AllowExternal
    config.ExternalBlacklistedDomains = cfg.ExternalBlacklistedDomains
    config.ExternalWhitelistedDomains = cfg.ExternalWhitelistedDomains
    config.EmailDomain = cfg.EmailDomain
    config.RealTime = cfg.RealTime
    config.CurrencyFormat = cfg.CurrencyFormat
    config.DeleteMessages = cfg.DeleteMessages
    config.Battery = cfg.Battery
    config.rtc = cfg.RTCConfig
    config.VideoStream = cfg.VideoStream
    config.PromoteBirdy = cfg.PromoteBirdy
    config.Verified = cfg.Verified
    config.LiveTray = cfg.LiveTray
    config.SetupScreen = cfg.SetupScreen
    config.MaxTransferAmount = cfg.MaxTransferAmount
    config.EnableMessagePay = cfg.EnableMessagePay
    config.EnableGIFs = cfg.EnableGIFs
    config.GIFsFilter = cfg.GIFsFilter or 'low'
    config.EnableVoiceMessages = cfg.EnableVoiceMessages
    config.DateLocale = cfg.DateLocale
    config.Debug = cfg.Debug
    config.TikTokTTS = cfg.TrendyTTS or { { 'English (US) - Female', 'en_us_001' } }
    config.recordNearbyVoices = cfg.Voice.RecordNearby
    config.frameColor = cfg.FrameColor
    config.allowFrameColorChange = cfg.AllowFrameColorChange
    config.unlockPhoneKey = cfg.KeyBinds.UnlockPhone and cfg.KeyBinds.UnlockPhone.Bind or nil
    config.devTestApps = DEV and DEV_TEST_APPS or nil
    config.DeleteMail = cfg.DeleteMail
    config.ChangePassword = cfg.ChangePassword
    config.DeleteAccount = cfg.DeleteAccount
    config.UsernameFilter = cfg.UsernameFilter and cfg.UsernameFilter.Regex or '[a-zA-Z0-9]+'
    config.CryptoLimit = cfg.Crypto and cfg.Crypto.Limits or { Buy = 1000000, Sell = 1000000 }
    config.Browser = cfg.Browser
    config.CustomMaps = cfg.CustomMaps
    config.MapTiles = cfg.MapTiles
    config.sound = {
        system = cfg.Sound.System,
        ringtones = cfg.Sound.Ringtones,
        notifications = cfg.Sound.Notifications,
        appNotifications = cfg.Sound.AppNotifications,
    }
    config.AppDownloadTime = cfg.AppDownloadTime
    config.Pages = cfg.Pages
    config.Marketplace = cfg.Marketplace
    config.PhoneNumberLength = (cfg.PhoneNumber.Length or 7) + (#prefixes > 0 and #prefixes[1] or 0)
    config.Format = cfg.PhoneNumber.Format
    config.imageOptions = { mime = image.Mime or 'image/png', quality = image.Quality or 1 }
    config.videoOptions = {
        bitrate = video.Bitrate or 250,
        audioBitrate = video.AudioBitrate or 128,
        variableBitrate = video.VariableBitrate or false,
        size = video.MaxSize or 10,
        duration = video.MaxDuration or 60,
        fps = video.FrameRate or 24,
    }

    local companies = m.util.deep_clone(cfg.Companies)
    if companies then
        companies.Services = getClientServices() or companies.Services
    end
    config.Companies = companies

    local apps = config.apps

    for identifier, app in pairs(impl('GetCustomAppsForUI') or {}) do
        apps[identifier] = app
    end

    for identifier, app in pairs(apps) do
        app.access = m.impl.HasAccessToApp(identifier)
    end

    local defaultSettings = getConfigFile('defaultSettings') or { apps = {} }
    config.defaultSettings = defaultSettings

    local function removeApp(identifier)
        apps[identifier] = nil

        local pages = defaultSettings.apps or {}
        for i = 1, #pages do
            local page = pages[i]
            for j = 1, #page do
                if page[j] == identifier then
                    table.remove(page, j)
                    break
                end
            end
        end
    end

    if cfg.Framework == 'standalone' and not cfg.CustomFramework then
        removeApp('Wallet')
        removeApp('Home')
        removeApp('Garage')
        removeApp('Services')
    end

    if not cfg.HouseScript then
        removeApp('Home')
    end

    if not (cfg.Crypto and cfg.Crypto.Enabled) then
        removeApp('Crypto')
    end

    for identifier, hidden in pairs(impl('GetHiddenApps') or {}) do
        if apps[identifier] then
            apps[identifier].hidden = hidden
        end
    end

    return config
end

function m.impl.FetchPhone()
    if state.fetching or not configReceived then
        return
    end

    state.fetching = true
    waitForFramework()

    local number = m.AwaitCallback('playerLoaded')

    if not number then
        state.fetching = false

        if state.number then
            m.impl.SetPhone()
        end

        return
    end

    local settings = getConfigFile('defaultSettings') or {}
    local latestVersion = m.AwaitCallback('getLatestVersion') or VERSION

    settings.version = VERSION
    settings.latestVersion = latestVersion

    local phone = m.AwaitCallback('getPhone', number)

    if phone then
        if phone.settings then
            settings = phone.settings
        end

        if phone.name then
            settings.name = phone.name
        else
            local name = m.AwaitCallback('getCharacterName') or {}
            settings.name = i18n('phone_backend_misc_x_phone', name.firstname)
        end

        settings.version = VERSION
        settings.latestVersion = latestVersion

        m.TriggerCallback('maps:getSavedLocations', function(locations)
            state.savedLocations = locations or {}
        end)

        state.number = number
        state.isSetup = phone.is_setup == true
        state.battery = m:CFG().Battery.Enabled and phone.battery or 100
        state.settings = settings
        state.fetched = true

        waitForConfig()
        m.UI.Send('setPhoneData', getPhoneDataPayload())
        Wait(250)
    end

    impl('FetchCryptoCoins')

    state.settings = settings
    state.fetching = false
end

function m.impl.RefreshPhone(skipFetch)
    while state.fetching do
        Wait(0)
    end

    configReceived = false
    m.UI.Send('setConfig', buildConfig())
    waitForConfig()

    if state.fetched then
        m.UI.Send('setPhoneData', getPhoneDataPayload())
        return
    end

    if not skipFetch then
        m.impl.FetchPhone()
    end
end

function m.impl.SetPhone(number, force)
    while state.fetching do
        Wait(500)
    end

    m.impl.OnDeath()
    m.AwaitCallback('setLastPhone', number)
    impl('ResetSecurity', true)
    impl('ToggleCharging', false)

    state.number = nil
    state.fetched = false
    state.isSetup = false
    state.settings = nil

    if number or force then
        m.impl.FetchPhone()
    end

    if number == nil and not force then
        local first = m.bridge.GetFirstNumber()
        if first then
            m.impl.SetPhone(first)
        end
    end
end

function m.impl.GetEquippedPhoneNumber()
    return state.number
end

local nearby = {}
local nearbyCoords = vector3(0.0, 0.0, 0.0)
local nearbyAt = 0

function m.impl.GetNearbyPlayers()
    local coords = GetEntityCoords(PlayerPedId())

    if GetGameTimer() - nearbyAt <= 5000 and #(coords - nearbyCoords) <= 25.0 then
        return nearby
    end

    nearbyAt = GetGameTimer()
    nearbyCoords = coords
    nearby = {}

    local me = PlayerId()
    local players = GetActivePlayers()

    for i = 1, #players do
        local player = players[i]

        if player ~= me then
            local ped = GetPlayerPed(player)
            local pedCoords = GetEntityCoords(ped)

            if #(coords - pedCoords) <= NEARBY_RANGE then
                nearby[#nearby + 1] = { player = player, source = GetPlayerServerId(player), ped = ped, coords = pedCoords }
            end
        end
    end

    return nearby
end

m.UI.On('getPhoneData', function(_, cb)
    waitForFramework()
    Wait(1000)
    m.impl.RefreshPhone()
    cb(true)
end)

m.UI.On('configReceived', function(_, cb)
    configReceived = true
    cb('ok')
end)

m.UI.On('getConfigFile', function(name, cb)
    cb(getConfigFile(name))
end)

m.UI.On('isAdmin', function(_, cb)
    m.TriggerCallback('isAdmin', cb)
end)

local function refreshAppAccess()
    local cfg = m:CFG()
    if not next(cfg.WhitelistApps or {}) and not next(cfg.BlacklistApps or {}) then
        return
    end

    local access = {}

    for identifier in pairs(cfg.WhitelistApps or {}) do
        access[identifier] = m.impl.HasAccessToApp(identifier)
    end

    for identifier in pairs(cfg.BlacklistApps or {}) do
        access[identifier] = m.impl.HasAccessToApp(identifier)
    end

    for identifier in pairs(impl('GetCustomAppsForUI') or {}) do
        access[identifier] = m.impl.HasAccessToApp(identifier)
    end

    m.UI.Send('app:setHasAccess', access)
end

SEED.On('gm:data:updated', function(target)
    if target == 'society:added' or target == 'society:removed' then
        SetTimeout(0, refreshAppAccess)
    end
end)

CreateThread(function()
    if m:CFG().RealTime then
        return
    end

    local last = {}

    while true do
        if state.number then
            local hour, minute = GetClockHours(), GetClockMinutes()

            if hour ~= last.hour or minute ~= last.minute then
                last = { hour = hour, minute = minute }
                m.UI.Send('updateTime', last)
            end
        end

        Wait(1000)
    end
end)
