--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("screenshot")
local correlationId = 0
local results = {}
local screenShotCamera = nil
local instructionalButtonsMgr = nil

local GREEN_SCREEN_COORDS = vector3(-306.437, 200.043, 190.289)
local GREEN_SCREEN_SPHERE_RADIUS <const> = 1.5
local UPLOAD_URL <const> = 'https://fmapi.net/api/image'
local UPLOAD_HEADERS <const> = { Authorization = 'kFL6y6vdyu1Zs6Pwsj2nYAlHuGDi17CH' }

local PED_SHOT <const> = {
    fov = 30.0,
    frameHeight = 2.2,
    screenShare = 0.84,
    settleDelay = 1000,
    timeout = 10000
}

m.GreenScreenCoords = GREEN_SCREEN_COORDS

local environment = Modules.Get('environment')
local ui = Modules.Get('ui')

local function registerCorrelation(cb)
    local id = tostring(correlationId)
    results[id] = cb
    correlationId = correlationId + 1
    return id
end

local function runGreenScreen(entity, sphereRadius, tickCb)
    m:ThreadNow(function()
        local coords = GetEntityCoords(entity)
        while screenShotCamera do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, 249 , true)

            SetWeatherTypeOvertimePersist('EXTRASUNNY', 0.0)
            environment.OverrideClockTimeNextFrame()
            NetworkOverrideClockTime(12, 0, 0)

            DrawGlowSphere(coords.x, coords.y, coords.z, sphereRadius, 0, 255, 0, 255, 1.0, false, true)

            if tickCb then
                tickCb()
            end

            Wait(0)
        end

        environment.SyncWeather()
        environment.SyncClockTime()
    end)
end

local function startGreenScreenThread(entity, zOffset, cameraTickCb)
    if screenShotCamera then
        return
    end

    if type(zOffset) ~= 'number' then
        zOffset = 0.0
    end

    screenShotCamera, instructionalButtonsMgr = GAME.CreateRotatingEntityCamera(entity, { zOffset = zOffset, distFromEntity = 1.0, headingOffset = 0.0 })

    instructionalButtonsMgr:Add("Prendre la capture", 191)
    instructionalButtonsMgr:Refresh()

    runGreenScreen(entity, GREEN_SCREEN_SPHERE_RADIUS, cameraTickCb)
end

local FLASH_DURATION <const> = 400
local FLASH_SOUND <const> = { name = 'Camera_Shoot', set = 'Phone_Soundset_Franklin' }
local NEUTRAL_FACIAL_ANIM <const> = 'pose_normal_1'

function m.HoldPedStill(ped, hold)
    local allowed <const> = not hold

    SetPedCanPlayAmbientAnims(ped, allowed)
    SetPedCanPlayAmbientBaseAnims(ped, allowed)
    SetPedCanPlayGestureAnims(ped, allowed)
    SetPedCanPlayVisemeAnims(ped, allowed, false)

    if hold then
        SetFacialIdleAnimOverride(ped, NEUTRAL_FACIAL_ANIM, 0)
    else
        ClearFacialIdleAnimOverride(ped)
    end
end

function m.Flash(options)
    local duration <const> = options and options.duration or FLASH_DURATION
    local sound <const> = options and options.sound or FLASH_SOUND

    if sound.name == FLASH_SOUND.name and sound.set == FLASH_SOUND.set then
        SEED.PlayUiSound("camera")
    else
        PlaySoundFrontend(-1, sound.name, sound.set, true)
    end

    m:ThreadNow(function()
        local endsAt <const> = GetGameTimer() + duration

        while GetGameTimer() < endsAt do
            local left <const> = (endsAt - GetGameTimer()) / duration
            DrawRect(0.5, 0.5, 1.0, 1.0, 255, 255, 255, math.floor(255 * left))
            Wait(0)
        end
    end)
end

function m.RequestScreenshotUpload(url, field, options, cb)
    if cb == nil and type(options) == 'function' then
        cb = options
        options = {
            headers = {}
        }
    end

    options.targetURL = url
    options.targetField = field
    options.correlation = registerCorrelation(cb)

    ui.vueUi:SendMessage({ action = 'screenshot_request', request = options })
end

function m.UploadScreen(options, cb)
    options.headers = UPLOAD_HEADERS

    m.RequestScreenshotUpload(UPLOAD_URL, 'image', options, function(url, _, isStartEvent)
        if not isStartEvent then
            cb(url)
        end
    end)
end

function m.CaptureScreen(options, cb)
    options.targetURL = ''
    options.returnData = true
    options.correlation = registerCorrelation(function(dataUrl, _, isStartEvent)
        if not isStartEvent then
            cb(dataUrl)
        end
    end)

    ui.vueUi:SendMessage({ action = 'screenshot_request', request = options })
end

function m.Focus(cursor, input)
    ui.vueUi:Focus(cursor, input, 'screenshot')
end

function m.Unfocus()
    ui.vueUi:Unfocus('screenshot')
end

local function stop(entity, fadeInAtStop)
    m.Unfocus()
    ui.vueUi:SendMessage({ action = 'screenshot_cancelSelection' })

    SEED.DoScreenFadeOut(500)
    Wait(500)
    ClearFocus()

    RenderScriptCams(false, false, 0, true, false, 0)
    GAME.DestroyCam(screenShotCamera)

    while not HasCollisionLoadedAroundEntity(CPlayer().Ped) do
        Wait(0)
    end

    Wait(0)
    screenShotCamera = nil

    if GAME.IsAnyRotativeEntityCameraActive() then
        instructionalButtonsMgr:Remove("Prendre la capture", 191)
        instructionalButtonsMgr:Refresh()
    end

    FreezeEntityPosition(entity, false)

    if fadeInAtStop then
        Wait(1000)
        SEED.DoScreenFadeIn(500)
    end
end

function m.StartGreenScreenScreenshotOnEntity(entity, width, height, settings, cameraTickCb, cb)
    if type(settings) ~= 'table' then
        settings = {}
    end

    if type(settings.allowResize) ~= 'boolean' then
        settings.allowResize = true
    end

    if type(settings.selectionSizeMultiplier) ~= 'number' then
        settings.selectionSizeMultiplier = 0.5
    end

    if type(settings.fadeInAtStop) ~= 'boolean' then
        settings.fadeInAtStop = true
    end

    SEED.DoScreenFadeOut(500)
    Wait(500)
    SetEntityCoords(entity, GREEN_SCREEN_COORDS.x, GREEN_SCREEN_COORDS.y, GREEN_SCREEN_COORDS.z)
    SetFocusPosAndVel(GREEN_SCREEN_COORDS.x, GREEN_SCREEN_COORDS.y, GREEN_SCREEN_COORDS.z, 0.0, 0.0, 0.0)
    FreezeEntityPosition(entity, true)

    startGreenScreenThread(entity, settings.zOffset, cameraTickCb)
    Wait(1000)
    SEED.DoScreenFadeIn(500)

    m.Focus(true, true)

    m.RequestScreenshotUpload(UPLOAD_URL, 'image', {
        quality = 0.70,
        selectionMode = { allowResize = settings.allowResize, sizeMultiplier = settings.selectionSizeMultiplier },
        width = width,
        height = height,
        gifParams = settings.gifParams,
        headers = UPLOAD_HEADERS
    }, function(url, id, isStartEvent)
        if not isStartEvent then
            stop(entity, settings.fadeInAtStop)
        end

        cb(url, id, isStartEvent)
    end)

    return instructionalButtonsMgr, function()
        stop(entity, settings.fadeInAtStop)
    end
end

function m.CaptureGreenScreenPed(ped, size)
    if screenShotCamera then
        return nil, nil
    end

    SEED.DoScreenFadeOut(500)
    Wait(500)

    local resX, resY = GetActiveScreenResolution()
    local screenRatio = resX / resY
    local gameRatio = GetAspectRatio(true)
    if gameRatio <= 0.0 then
        gameRatio = screenRatio
    end

    local heightShare = PED_SHOT.screenShare * math.min(1.0, gameRatio)
    local distance = PED_SHOT.frameHeight / (2.0 * math.tan(math.rad(PED_SHOT.fov * 0.5)) * heightShare)

    SetEntityCoordsNoOffset(ped, GREEN_SCREEN_COORDS.x, GREEN_SCREEN_COORDS.y, GREEN_SCREEN_COORDS.z, false, false, false)
    FreezeEntityPosition(ped, true)
    m.HoldPedStill(ped, true)

    local cam = GAME.CreateRotatingEntityCamera(ped, {
        distFromEntity = distance,
        headingOffset = 0.0,
        enableZoomTweak = false,
        autoRender = false
    })

    screenShotCamera = cam
    SetCamFov(cam, PED_SHOT.fov)

    SetFocusPosAndVel(GREEN_SCREEN_COORDS.x, GREEN_SCREEN_COORDS.y, GREEN_SCREEN_COORDS.z, 0.0, 0.0, 0.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
    runGreenScreen(ped, PED_SHOT.frameHeight * 1.25, HideHudAndRadarThisFrame)

    Wait(PED_SHOT.settleDelay)

    local deadline = GetGameTimer() + PED_SHOT.timeout
    while not (HasPedHeadBlendFinished(ped) and HaveAllStreamingRequestsCompleted(ped)) and GetGameTimer() < deadline do
        Wait(0)
    end

    local hasNativeFade = IsScreenFadedOut()
    if hasNativeFade then
        SEED.DoScreenFadeIn(250)
        Wait(350)
    end

    local url, id, done = nil, nil, false

    m.RequestScreenshotUpload(UPLOAD_URL, 'image', {
        width = size,
        height = size,
        autoCapture = { sizeMultiplier = heightShare / math.min(1.0, screenRatio), aspectRatio = screenRatio / gameRatio },
        chromaKey = true,
        headers = UPLOAD_HEADERS
    }, function(resultUrl, resultId, isStartEvent)
        if isStartEvent then
            m.Flash()
            return
        end

        url, id, done = resultUrl, resultId, true
    end)

    deadline = GetGameTimer() + PED_SHOT.timeout
    while not done and GetGameTimer() < deadline do
        Wait(0)
    end

    if hasNativeFade then
        SEED.DoScreenFadeOut(250)
        Wait(250)
    end

    screenShotCamera = nil
    GAME.DestroyCam(cam)
    ClearFocus()
    m.HoldPedStill(ped, false)

    local playerPed = CPlayer().Ped
    deadline = GetGameTimer() + PED_SHOT.timeout
    while not HasCollisionLoadedAroundEntity(playerPed) and GetGameTimer() < deadline do
        Wait(0)
    end

    Wait(PED_SHOT.settleDelay)
    SEED.DoScreenFadeIn(500)

    return url, id
end

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action ~= 'screenshot_started' and data.action ~= 'screenshot_done' then
            return
        end

        local dataId = data.id
        local callback = dataId and results[dataId]

        if not callback then
            cb({})
            return
        end

        if data.action == 'screenshot_started' then
            callback(nil, nil, true)
        elseif data.action == 'screenshot_done' then
            results[dataId] = nil

            local ok, decodedData = pcall(json.decode, data.data or "")

            if not ok or type(decodedData) ~= "table" then
                IO.Error("Screenshot upload failed: invalid response")
                callback(nil, nil, false)
            elseif decodedData.error then
                IO.Error(("Screenshot upload failed: %s"):format(decodedData.error))
                callback(nil, nil, false)
            elseif type(decodedData.data) == "string" then
                callback(decodedData.data, nil, false)
            else
                callback(decodedData.url, decodedData.id, false)
            end
        end

        cb({})
    end)
end)