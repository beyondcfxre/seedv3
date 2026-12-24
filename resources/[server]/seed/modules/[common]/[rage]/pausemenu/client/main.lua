--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pausemenu")

local ui = Modules.Get("ui")

local miniped = Modules.Get("miniped")

local phone = Modules.Get("phone-gta5")

local MAP_ANIM_DICT <const> = 'amb@code_human_in_bus_passenger_idles@female@tablet@idle_a'
local MAP_ANIM_NAME <const> = 'idle_a'
local MAP_ANIM_FLAGS <const> = rageE.AF.LOOPING | rageE.AF.HOLD_LAST_FRAME | rageE.AF.UPPERBODY | rageE.AF.SECONDARY

local ENABLE_MAP_ANIM <const> = not MATCH_PROJECT('rp:ninja')

local BLUR_TRANSITION_TIME <const> = 150.0
local OPEN_BLOCK_DELAY <const> = 250

local BLIP_DISPLAY_HIDDEN <const> = 0

local BLIP_DISPLAYS_ON_MAP <const> = { [2] = true, [3] = true, [4] = true, [6] = true, [8] = true, [10] = true }

local BLIPS_REFRESH_DELAY <const> = 200

local BLIP_SPRITE_WAYPOINT <const> = 8

local CDN_POI_IMAGES <const> = { binco = true, discount = true, ponsonbys = true }

local MAP_PLAYER_REFRESH_DELAY <const> = 10

local MAP_WAYPOINT_REFRESH_DELAY <const> = 200

local isPauseMenuMapActive = false
local isMenuOpen = false
local isMapPageOpen = false
local freeMapAnimDict = nil
local isBlipsRefreshQueued = false
local onMapPicked = nil

local function sendPlayer()
    local character = CPlayer.Get("GM").character
    if not character then
        return
    end

    local rank = CPlayer.GetHighestRank()
    local player = CPlayer()

    ui.SendHud({
        action = "pauseMenu_setPlayer",
        player = {
            name = ("%s %s"):format(character.firstname, character.lastname),
            nickname = CPlayer.AccountGetNickname() or player.Name,
            serverId = player.ServerID,
            rank = rank and rank:upper() or "",
            account = {
                temporary = CPlayer.AccountIsTemporary(),
                reward = SEED.LocalizeShopToken(GlobalCFG.PermanentAccountShopTokensReward),
                token = SEED.GetLocalizedShopTokenName()
            }
        }
    })
end

local SOCIAL_CONVARS <const> = {
    { id = "tiktok", convar = "social_tiktok" },
    { id = "x", convar = "social_x" },
    { id = "instagram", convar = "social_instagram" },
    { id = "youtube", convar = "social_youtube" }
}

local function sendSocials()
    local socials = {}
    local discordInvite = GetConvar("discord_invite", "")

    if discordInvite ~= "" and discordInvite ~= "invalid" then
        socials[#socials + 1] = { id = "discord", url = ("https://discord.gg/%s"):format(discordInvite) }
    end

    for i = 1, #SOCIAL_CONVARS do
        local url = GetConvar(SOCIAL_CONVARS[i].convar, "")

        if url ~= "" then
            socials[#socials + 1] = { id = SOCIAL_CONVARS[i].id, url = url }
        end
    end

    ui.SendHud({ action = "pauseMenu_setSocials", socials = socials })
end

local isMugshotPending = false

local function sendMugshot()
    if isMugshotPending or not GAME.GetPedHeadshotBase64 then
        return
    end

    isMugshotPending = true

    m:Thread(function()
        GAME.GetPedHeadshotBase64(PlayerPedId(), true, function(err, mugshot)
            isMugshotPending = false

            if err or not mugshot then
                return
            end

            ui.SendHud({ action = "pauseMenu_setMugshot", mugshot = mugshot })
        end)
    end)
end

local statCategories = {}

function m.RegisterStatCategory(category)
    statCategories[#statCategories + 1] = category
end

local function getStatKvpKey(id)
    return CPlayer.GetCharacterExclusiveKvpKey(("pausemenu:stat:%s"):format(id))
end

local statValues = {}

function m.GetStat(id)
    if statValues[id] then
        return statValues[id]
    end

    local key = getStatKvpKey(id)
    local saved = key and GetResourceKvpString(key)
    local value = saved and tonumber(saved) or 0

    if key then
        statValues[id] = value
    end

    return value
end

local unsavedStatKeys = {}

function m.SetStat(id, value)
    local key = getStatKvpKey(id)
    if not key then
        return
    end

    statValues[id] = value
    unsavedStatKeys[id] = key
end

function m.AddStat(id, amount)
    m.SetStat(id, m.GetStat(id) + (amount or 1))
end

local function saveStats()
    for id, key in pairs(unsavedStatKeys) do
        SetResourceKvp(key, tostring(statValues[id]))
    end

    unsavedStatKeys = {}
end

local STATS_SAVE_DELAY <const> = 15 * 1000

m:Thread(function()
    while true do
        Wait(STATS_SAVE_DELAY)

        saveStats()
    end
end)

m:OnStop(saveStats)

local function buildStat(stat, serverValues)
    local value = serverValues[stat.id] or (stat.value and stat.value()) or m.GetStat(stat.id)

    return {
        id = stat.id,
        label = stat.label,
        value = stat.format and stat.format(value) or Utils.Math.GroupDigits(tostring(math.floor(value))),
        progress = stat.max and math.min(100, value / stat.max * 100) or nil
    }
end

local SERVER_STATS_CACHE_DURATION <const> = 60 * 1000
local cachedServerStats, cachedServerStatsAt = {}, -SERVER_STATS_CACHE_DURATION

local function sendStats()
    local function send()
        local homeStats, categories = {}, {}

        for i = 1, #statCategories do
            local category = statCategories[i]
            local stats = {}

            for j = 1, #category.stats do
                local stat = category.stats[j]
                local payload = buildStat(stat, cachedServerStats)

                stats[j] = payload

                if stat.home then
                    homeStats[#homeStats + 1] = payload
                end
            end

            categories[i] = { id = category.id, label = category.label, title = category.title, icon = category.icon, stats = stats }
        end

        ui.vueUi:SendMessage({ action = "pauseMenu_setStats", stats = homeStats, categories = categories })
    end

    if GetGameTimer() - cachedServerStatsAt < SERVER_STATS_CACHE_DURATION then
        send()
        return
    end

    m:EmitServerCb("getStats", function(values)
        if values then
            cachedServerStats, cachedServerStatsAt = values, GetGameTimer()
        end

        send()
    end)
end

local function sendPlayerCount()
    m:EmitServerCb("getPlayerCount", function(count)
        ui.vueUi:SendMessage({ action = "pauseMenu_setPlayerCount", count = count })
    end)
end

local hudToggledOff = false

local function refreshRadar()
    DisplayRadar(not (hudToggledOff or m.GetSetting("hud.cinematic")))
end

local function applyCinematic(enabled)
    ui.SetHudHiddenBy("cinematic", enabled)
    refreshRadar()
end

m.RegisterSetting("hud.streetName", false)
m.RegisterSetting("map.streetNames", false)
local function showExitHint(controlId, textKey)
    if ui.IsHudHiddenBy("introduction") then
        return
    end

    local key <const> = ("~INPUT_%s~"):format(controlId)

    ui.vueUi:SendMessage({ action = "hud_showExitHint", text = ui.ReplaceControlTokens(i18n(textKey, key)) })
end

m.RegisterSetting("hud.cinematic", false, function(enabled)
    applyCinematic(enabled)

    if enabled then
        showExitHint("toggle_cinematic", "pausemenu_cinematic_exit_hint")
    else
        ui.vueUi:SendMessage({ action = "hud_hideExitHint" })
    end
end)
local weaponAmmo = m.RegisterSetting("hud.weaponAmmo", true, function(enabled)
    ui.SetWeaponAmmoEnabled(enabled)
end)
m.RegisterSetting("notifications.enabled", true)
m.RegisterSetting("chat.fontSize", "medium")

local UI_SCALES <const> = { xsmall = 0.85, small = 0.925, medium = 1.0, large = 1.075, xlarge = 1.15 }

local function applyUiScale(scale)
    local value = UI_SCALES[scale] or 1.0

    ui.SetMinimapScale(value)
    miniped.SetScale(value)
end

local uiScale = m.RegisterSetting("ui.scale", "medium", applyUiScale)

local function resolveBlipLabel(blip)
    local name = blip.Name

    if blip.NameGXT and (not name or name == GlobalCFG.DefaultBlip.Name) then
        local labelText = GetLabelText(blip.NameGXT)
        if labelText and labelText ~= '' and labelText ~= 'NULL' then
            return labelText
        end
    end

    return name or GlobalCFG.DefaultBlip.Name
end

local function buildMapPoi(poi, coords)
    local image = nil

    if CDN_POI_IMAGES[poi.tex] then
        image = ("https://cdn.slanting.io/global/unityrp/pause-menu/blip-infos/%s.webp"):format(poi.tex)
    elseif poi.tex and poi.tex:find("^https?://") then
        image = poi.tex
    elseif poi.tex and poi.tex ~= "" and poi.dict then
        if not HasStreamedTextureDictLoaded(poi.dict) then
            RequestStreamedTextureDict(poi.dict, false)
        end

        image = ("https://nui-img/%s/%s"):format(poi.dict, poi.tex)
    end

    return {
        id = poi.id,
        name = poi.name,
        description = poi.description,
        logo = poi.logo ~= "" and poi.logo or nil,
        rating = poi.rating,
        ratingsCount = poi.ratingsCount,
        image = image,
        address = SEED.GetStreetLabelAtCoord(coords),
        hours = { open = poi.isOpened == true, week = poi.openingHours }
    }
end

local function buildDetailsPoi(details, coords)
    local description = nil

    for _, line in ipairs(details.content or {}) do
        if line.type == "text" then
            description = line.leftText
            break
        end
    end

    local poi = buildMapPoi({ name = details.title, description = description, dict = details.dict, tex = details.tex, rating = details.rating }, coords)
    poi.hours = nil

    return poi
end

local entityBlips = {}
local lastSentEntityBlips = {}
local sentMapBlips = nil
local lastSentMapAreas = nil

local function sameMapValue(left, right)
    if type(left) ~= type(right) then return false end
    if type(left) ~= 'table' then return left == right end

    for key, value in pairs(left) do
        if not sameMapValue(value, right[key]) then return false end
    end

    for key in pairs(right) do
        if left[key] == nil then return false end
    end

    return true
end

local function collectMapBlips()
    local blips = SEED.Blips
    local payload = {}

    table.wipe(entityBlips)
    table.wipe(lastSentEntityBlips)

    for i = 1, #blips do
        local blip = blips[i]

        if blip and blip.Handle and not blip:IsRadius() and blip.Display ~= BLIP_DISPLAY_HIDDEN and blip.Alpha ~= 0 then
            local coords = blip.Coords

            if blip.IsEntityBlip then
                coords = blip.Entity and DoesEntityExist(blip.Entity) and GetEntityCoords(blip.Entity) or nil
            end

            if coords then
                local id = blip.Id

                if blip.IsEntityBlip then
                    entityBlips[#entityBlips + 1] = { id = id, blip = blip }
                    lastSentEntityBlips[id] = coords
                end

                payload[#payload + 1] = {
                    id = id,
                    x = coords.x,
                    y = coords.y,
                    z = coords.z,
                    sprite = blip.Sprite or 0,
                    colour = blip.Colour or 0,
                    scale = blip.Scale,
                    label = resolveBlipLabel(blip),
                    category = blip.Category,
                    poi = blip.Poi and buildMapPoi(blip.Poi, coords) or blip.Details and buildDetailsPoi(blip.Details, coords) or nil
                }
            end
        end
    end

    return payload
end

local function collectMapAreas()
    local blips = SEED.Blips
    local payload = {}

    for i = 1, #blips do
        local blip = blips[i]

        if blip and blip.Handle and blip:IsRadius() and blip.Coords and blip.Radius and BLIP_DISPLAYS_ON_MAP[blip.Display] then
            payload[#payload + 1] = {
                x = blip.Coords.x,
                y = blip.Coords.y,
                radius = blip.Radius,
                colour = blip.Colour or 0,
                alpha = blip.Alpha or 255,
                flashing = blip.IsFlashing or false
            }
        end
    end

    return payload
end

local function sendMapAreas(force)
    local areas = collectMapAreas()

    if not force and lastSentMapAreas and sameMapValue(areas, lastSentMapAreas) then
        return
    end

    lastSentMapAreas = areas
    ui.SendHud({ action = "pauseMap_setAreas", areas = areas })
end

local function sendMapEntityBlips()
    if not IS_GTA5 or #entityBlips == 0 then
        return
    end

    local moved = nil

    for i = 1, #entityBlips do
        local entry = entityBlips[i]
        local blip = entry.blip

        if blip.Handle and blip.Entity and DoesEntityExist(blip.Entity) then
            local coords = GetEntityCoords(blip.Entity)

            if lastSentEntityBlips[entry.id] ~= coords then
                lastSentEntityBlips[entry.id] = coords

                moved = moved or {}
                moved[#moved + 1] = { id = entry.id, x = coords.x, y = coords.y, z = coords.z }

                local cached = sentMapBlips and sentMapBlips[entry.id]
                if cached then
                    cached.x = coords.x
                    cached.y = coords.y
                    cached.z = coords.z
                end
            end
        end
    end

    if not moved then
        return
    end

    ui.SendHud({ action = "pauseMap_moveBlips", blips = moved })
end

local function sendMapBlips(force)
    if not IS_GTA5 then
        return
    end

    sendMapAreas(force)

    local blips = collectMapBlips()
    local previous = sentMapBlips
    local current = {}

    for i = 1, #blips do
        current[blips[i].id] = blips[i]
    end

    sentMapBlips = current

    if force or not previous then
        ui.SendHud({ action = "pauseMap_setBlips", blips = blips })
        return
    end

    local changed = {}
    local removed = {}

    for i = 1, #blips do
        local blip = blips[i]

        if not sameMapValue(blip, previous[blip.id]) then
            changed[#changed + 1] = blip
        end
    end

    for id in pairs(previous) do
        if not current[id] then
            removed[#removed + 1] = id
        end
    end

    if #changed == 0 and #removed == 0 then
        return
    end

    ui.SendHud({
        action = "pauseMap_patchBlips",
        blips = #changed > 0 and changed or nil,
        removed = #removed > 0 and removed or nil
    })
end

local function collectPlayerPosition()
    local ped = CPlayer().Ped
    local coords = GetEntityCoords(ped)

    return { x = coords.x, y = coords.y, z = coords.z, heading = GetEntityHeading(ped) }
end

local function collectWaypoint()
    if not IsWaypointActive() then
        return false
    end

    local blip = GetFirstBlipInfoId(BLIP_SPRITE_WAYPOINT)
    if not DoesBlipExist(blip) then
        return false
    end

    local coords = GetBlipInfoIdCoord(blip)

    return { x = coords.x, y = coords.y }
end

local function mixHash(hash, value)
    return hash * 31 + math.floor(value * 100)
end

local function collectMissionRoutes()
    local routes, hash = {}, 0
    local blips = SEED.Blips

    for i = 1, #blips do
        local blip = blips[i]

        if blip?.Route and blip.Initialized then
            local coords = blip.Coords

            if blip.IsEntityBlip then
                coords = blip.Entity and DoesEntityExist(blip.Entity) and GetEntityCoords(blip.Entity) or nil
            end

            if coords then
                local blipColour = blip.RouteColour or blip.Colour

                routes[#routes + 1] = { blipColour = blipColour, points = { { x = coords.x, y = coords.y, z = coords.z } } }
                hash = mixHash(mixHash(mixHash(hash, coords.x), coords.y), coords.z)
            end
        end
    end

    local multiRoute = SEED.GpsMultiRoute

    if multiRoute then
        local points = {}

        for i = 1, #multiRoute.points do
            local point = multiRoute.points[i]

            points[i] = { x = point.x, y = point.y, z = point.z }
            hash = mixHash(mixHash(mixHash(hash, point.x), point.y), point.z)
        end

        routes[#routes + 1] = { colour = multiRoute.colour, points = points }
    end

    return routes, hash
end

local lastSentPosition = nil

local lastSentWaypoint = nil

local lastSentRoutesHash = nil

local function invalidateSentMapState()
    lastSentPosition = nil
    lastSentWaypoint = nil
    lastSentRoutesHash = nil
end

local function sendMapPlayer()
    if not IS_GTA5 then
        return
    end

    local ped = CPlayer().Ped
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    if lastSentPosition
        and coords.x == lastSentPosition.x
        and coords.y == lastSentPosition.y
        and coords.z == lastSentPosition.z
        and heading == lastSentPosition.heading
    then
        return
    end

    local position = {
        x = coords.x,
        y = coords.y,
        z = coords.z,
        heading = heading,
        aircraft = IsPedInAnyPlane(ped) or IsPedInAnyHeli(ped)
    }
    lastSentPosition = position

    ui.vueUi:SendMessage({ action = "pauseMap_setPlayer", player = position })
end

local function sendMapWaypoint()
    if not IS_GTA5 then
        return
    end

    local waypoint = collectWaypoint()
    local changed

    if lastSentWaypoint == nil or waypoint == false or lastSentWaypoint == false then
        changed = waypoint ~= lastSentWaypoint
    else
        changed = waypoint.x ~= lastSentWaypoint.x or waypoint.y ~= lastSentWaypoint.y
    end

    if not changed then
        return
    end

    lastSentWaypoint = waypoint

    ui.vueUi:SendMessage({ action = "pauseMap_setWaypoint", waypoint = waypoint })
end

local function sendMapRoutes()
    if not IS_GTA5 then
        return
    end

    local routes, hash = collectMissionRoutes()

    if hash == lastSentRoutesHash then
        return
    end

    lastSentRoutesHash = hash

    ui.vueUi:SendMessage({ action = "pauseMap_setRoutes", routes = routes })
end

local lastSentRecording = nil

local function sendRecording()
    if not IS_GTA5 then
        return
    end

    local recording = IsRecording()

    if recording == lastSentRecording then
        return
    end

    lastSentRecording = recording

    ui.vueUi:SendMessage({ action = "pauseMenu_setRecording", recording = recording })
end

local mapRefreshToken = 0

local function startMapRefresh()
    if not IS_GTA5 then
        return
    end

    mapRefreshToken = mapRefreshToken + 1

    local token = mapRefreshToken

    m:Thread(function()
        local nextWaypointAt = GetGameTimer() + MAP_WAYPOINT_REFRESH_DELAY

        while isMenuOpen and token == mapRefreshToken do
            local now = GetGameTimer()

            if now >= nextWaypointAt then
                nextWaypointAt = now + MAP_WAYPOINT_REFRESH_DELAY

                sendMapWaypoint()
                sendMapRoutes()
                sendRecording()
            end

            sendMapPlayer()
            sendMapEntityBlips()

            Wait(MAP_PLAYER_REFRESH_DELAY)
        end
    end)
end

local isWorldBlurred = false
local isScreenBlurred = false

local function setWorldBlur(state)
    if not IS_GTA5 or state == isWorldBlurred then
        return
    end

    isWorldBlurred = state

    m:ThreadNow(function()
        while state == isWorldBlurred do
            local accepted

            if state then
                accepted = TransitionToBlurred(BLUR_TRANSITION_TIME)
            else
                accepted = TransitionFromBlurred(BLUR_TRANSITION_TIME)
            end

            if accepted then
                return
            end

            Wait(0)
        end
    end)
end

local function setScreenBlur(state)
    if not IS_GTA5 or state == isScreenBlurred then
        return
    end

    isScreenBlurred = state

    if isWorldBlurred then
        return
    end

    if state then
        TriggerScreenblurFadeIn(BLUR_TRANSITION_TIME)
    else
        TriggerScreenblurFadeOut(BLUR_TRANSITION_TIME)
    end
end

local isScreenBlurPutAway = false

function m.SetMenuBackdrop(isShown)
    if isShown then
        setWorldBlur(isMenuOpen)

        if isScreenBlurPutAway and isMenuOpen then
            setScreenBlur(true)
        end

        isScreenBlurPutAway = false
    else
        isScreenBlurPutAway = isScreenBlurred
        setWorldBlur(false)
        setScreenBlur(false)
    end
end

local mapMode = nil

function m.ToggleMenu(state, keepHudHidden)
    if state == isMenuOpen or not ui.vueUi then
        return
    end

    isMenuOpen = state

    if state then
        ui.SendHud({ action = "hud_setInputScheme", gamepad = not IsUsingKeyboard(0) })
    end

    if not state then
        isMapPageOpen = false
        setScreenBlur(false)

        if onMapPicked then
            local callback <const> = onMapPicked

            onMapPicked = nil
            callback(nil)
        end

        if mapMode then
            local onClose <const> = mapMode.handlers.onClose

            mapMode = nil

            if onClose then
                onClose()
            end
        end
    end

    setWorldBlur(state)

    if not keepHudHidden then
        ui.ChangeHudVisibility(not state, { [ui.HudComponent.NOTIFICATIONS] = true })
    end

    if state then
        local isRefreshed <const>, refreshError = pcall(function()
            sendPlayer()
            sendMugshot()
            m.SendSettings()
            sendStats()
            sendPlayerCount()
            sendMapBlips()
            invalidateSentMapState()
            sendMapPlayer()
            sendMapWaypoint()
            sendMapRoutes()

            lastSentRecording = nil
            sendRecording()
        end)

        if not isRefreshed then
            IO.Warn("pausemenu: refresh on open", refreshError)
        end
    end

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "pauseMenu", data = { visible = state } })

    if state then
        startMapRefresh()
        ui.vueUi:Focus(true, false)
    else
        ui.vueUi:Unfocus()
    end
end

function m.IsMenuOpen()
    return isMenuOpen
end

local function getGroundCoords(x, y)
    local coords = vector3(x + 0.0, y + 0.0, 0.0)

    return vector3(coords.x, coords.y, GAME.GetLowestGroundZForCoords(coords))
end

function m.PickMapPosition(options, cb)
    if isMenuOpen then
        m.ToggleMenu(false)
    end

    onMapPicked = cb

    ui.SendHud({
        action = "pauseMap_startPick",
        title = options.title,
        description = options.description,
        point = options.coords and { x = options.coords.x, y = options.coords.y } or nil
    })

    ui.SendHud({ action = "pauseMenu_setPage", page = "map" })

    m.ToggleMenu(true)
end

function m.OpenMapMode(id, data, handlers)
    if isMenuOpen then
        m.ToggleMenu(false)
    end

    mapMode = { id = id, handlers = handlers }

    ui.SendHud({ action = "pauseMap_openMode", mode = id, data = data })
    ui.SendHud({ action = "pauseMenu_setPage", page = "map" })

    m.ToggleMenu(true)
end

function m.SendMapMode(id, event, data)
    if not mapMode or mapMode.id ~= id then
        return
    end

    ui.SendHud({ action = "pauseMap_modeEvent", mode = id, event = event, data = data })
end

local escapeCapturedUntil = 0
local pauseCapturedUntil = 0

function m.CaptureMenuKeys()
    pauseCapturedUntil = GetGameTimer() + OPEN_BLOCK_DELAY
    escapeCapturedUntil = pauseCapturedUntil
end

function m.CaptureEscape()
    escapeCapturedUntil = GetGameTimer() + OPEN_BLOCK_DELAY
end

function m.IsEscapeTakenByMenu()
    local rageMenu <const> = Modules.Get('rage-menu')

    if rageMenu and rageMenu.IsMenuOpen and rageMenu.IsMenuOpen() then
        return true
    end

    local xMenu <const> = SEED.Classes.xMenu

    return xMenu ~= nil and xMenu.OwnsEscape ~= nil and xMenu.OwnsEscape()
end

function m.SwallowEscape()
    m:Thread(function()
        local limit <const> = GetGameTimer() + 2000

        repeat
            m.CaptureEscape()
            Wait(0)
        until GetGameTimer() > limit or not (IsDisabledControlPressed(0, 200) or IsControlPressed(0, 200))

        m.CaptureEscape()
    end)
end

local FRONTEND_ACCEPT_WAIT <const> = 2000

local function openFrontendMenu(menu)
    m:Thread(function()
        local limit <const> = GetGameTimer() + FRONTEND_ACCEPT_WAIT
        local accept <const> = rageE.Controls.INPUT_FRONTEND_ACCEPT

        while (IsDisabledControlPressed(0, accept) or IsControlPressed(0, accept)) and GetGameTimer() < limit do
            Wait(0)
        end

        if isMenuOpen then
            ActivateFrontendMenu(menu, false, -1)
        end
    end)
end

m.OpenFrontendMenu = openFrontendMenu

local ROCKSTAR_FEEDBACK_DELAY <const> = 1000

local ROCKSTAR_EDITOR_ACTIONS <const> = {
    start = function()
        SEED.SetTimeout(ROCKSTAR_FEEDBACK_DELAY, function()
            m.ToggleMenu(false)

            SEED.SetTimeout(BLUR_TRANSITION_TIME, function()
                StartRecording(1)
            end)
        end)
    end,
    save = function()
        StopRecordingAndSaveClip()
    end,
    cancel = function()
        StopRecordingAndDiscardClip()
    end,
    open = function()
        m.ToggleMenu(false)

        for _, frame in pairs(SEED.GetFrames()) do
            if frame.visible then
                frame:Hide()
            end
        end

        SEED.UnfocusAllFrames()

        NetworkSessionLeaveSinglePlayer()
        ActivateRockstarEditor()
    end,
}

local worldEditor = Modules.Get("world-editor")

local function sendMapCategories()
    local categories = {}

    for id, category in pairs(worldEditor.GetNodeManager("blip-categories"):GetAllNodes()) do
        categories[#categories + 1] = { id = id, label = category.label, icon = category.icon }
    end

    ui.SendHud({ action = "pauseMap_setCategories", categories = categories })
end

local UiReceivers = {
    ["pauseMap_ready"] = function(_, cb)
        sendMapCategories()
        sendMapBlips(true)
        invalidateSentMapState()
        sendMapPlayer()
        sendMapWaypoint()
        sendMapRoutes()

        cb({})
    end,

    ["pauseMenu_hideUI"] = function(_, cb)
        m.CaptureMenuKeys()
        m.ToggleMenu(false)

        cb({})
    end,

    ["pauseMenu_setMapOpen"] = function(data, cb)
        isMapPageOpen = data.state == true

        cb({})
    end,

    ["pauseMenu_setScreenBlur"] = function(data, cb)
        setScreenBlur(data.state == true)

        cb({})
    end,

    ["pauseMenu_openGtaSettings"] = function(_, cb)
        openFrontendMenu(`FE_MENU_VERSION_LANDING_MENU`)

        cb({})
    end,

    ["pauseMenu_updateSetting"] = function(data, cb)
        cb({})

        m.UpdateSetting(data.id, data.value)
    end,

    ["pauseMap_plotWaypoint"] = function(data, cb)
        local x, y, z = data.x + 0.0, data.y + 0.0, (data.z or 0.0) + 0.0
        local from = GetEntityCoords(CPlayer().Ped)

        SetNewWaypoint(x, y)

        invalidateSentMapState()

        local distance = CalculateTravelDistanceBetweenPoints(from.x, from.y, from.z, x, y, z)

        cb({
            waypoint = { x = x, y = y },
            distance = distance >= 0.0 and distance or nil
        })
    end,

    ["pauseMap_shareDrawing"] = function(data, cb)
        m:EmitServerCb("shareMapDrawing", function(shared)
            cb({ shared = shared })
        end, data.strokes)
    end,

    ["pauseMenu_reportBug"] = function(data, cb)
        m:EmitServerCb("reportBug", function(state)
            if state == m.BugReportState.SUCCESS then
                GAME.Notification(i18n("pausemenu_bug_report_sent"))
            elseif state == m.BugReportState.RATE_LIMITED then
                GAME.Notification(i18n("pausemenu_bug_report_cooldown"))
            else
                GAME.Notification(i18n("pausemenu_bug_report_failed"))
            end

            cb({ success = state == m.BugReportState.SUCCESS })
        end, data.category, data.subject, data.description)
    end,

    ["pauseMap_pickPreview"] = function(data, cb)
        local coords <const> = getGroundCoords(data.x, data.y)

        cb({ street = SEED.GetStreetLabelAtCoord(coords) })
    end,

    ["pauseMap_zoneAt"] = function(data, cb)
        local x <const>, y <const> = tonumber(data.x), tonumber(data.y)
        if not x or not y then
            return cb({})
        end

        local found <const>, groundZ <const> = GetGroundZFor_3dCoord(x, y, 1000.0, false)

        cb({ district = GAME.GetLabelText(GetNameOfZone(x, y, found and groundZ or 100.0)) })
    end,

    ["pauseMap_pickDone"] = function(data, cb)
        cb({})

        local callback <const> = onMapPicked

        onMapPicked = nil
        m.ToggleMenu(false)

        if callback then
            callback(data.x and data.y and getGroundCoords(data.x, data.y) or nil)
        end
    end,

    ["pauseMap_modeDone"] = function(_, cb)
        cb({})

        m.ToggleMenu(false)
    end,

    ["pauseMap_modeRequest"] = function(data, cb)
        local onRequest <const> = mapMode and mapMode.id == data.mode and mapMode.handlers.onRequest

        if not onRequest or type(data.type) ~= "string" then
            cb({})
            return
        end

        onRequest(data.type, data, cb)
    end,

    ["pauseMap_clearWaypoint"] = function(_, cb)
        SetWaypointOff()

        cb({})
    end,

    ["pauseMap_contactPoi"] = function(data, cb)
        cb({})

        m.ToggleMenu(false)

        if phone then
            phone.ToggleOpen(true, false)
            phone.OpenCompanyChat(data.id)
        end
    end,

    ["pauseMenu_rockstarEditor"] = function(data, cb)
        local action = ROCKSTAR_EDITOR_ACTIONS[data.id]

        cb({ success = action ~= nil })

        if action then
            action()
        end
    end,

    ["pauseMenu_openShop"] = function(_, cb)
        cb({})

        local shop = Modules.Get("shop")
        if not shop?.OpenShop then
            return
        end

        m.ToggleMenu(false)
        shop.OpenShop()
    end,

    ["pauseMenu_createPermanentAccount"] = function(_, cb)
        cb({})

        if not CPlayer.AccountIsTemporary() then
            return
        end

        m.ToggleMenu(false)
        SEED.Emit("auth:openRegisterUi")
    end,

    ["pauseMenu_quitGame"] = function(_, cb)
        m.ToggleMenu(false)
        cb({})

        QuitGame()
    end,
}

m:OnNet("mapDrawingShared", function(authorName, strokes)
    GAME.ChoiceNotification(
        nil,
        i18n("map"),
        i18n("pausemenu_map_drawing_shared", authorName),
        nil,
        nil,
        function()
            ui.SendHud({ action = "pauseMap_setDrawing", strokes = strokes })
            ui.SendHud({ action = "pauseMenu_setPage", page = "map" })

            if not SEED.IsAnyFrameFocused() then
                m.ToggleMenu(true)
            end
        end
    )
end)

m.UiReceivers = UiReceivers

if DEV then
    UiReceivers["pauseMap_debugRoute"] = function(data, cb)
        cb({})

        IO.Debug("[pausemaproute] result", json.encode(data.report))
    end

    SEED.AddCommand("pausemaproute", function()
        local from, to = collectPlayerPosition(), collectWaypoint()

        IO.Debug("[pausemaproute] from", json.encode(from))
        IO.Debug("[pausemaproute] to", json.encode(to))
        IO.Debug("[pausemaproute] missionRoutes", json.encode((collectMissionRoutes())))
        IO.Debug("[pausemaproute] engineLength", GetGpsBlipRouteLength())

        ui.vueUi:SendMessage({ action = "pauseMap_debugRoute", data = { from = from, to = to } })
    end, nil, { everyone = true })
end

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)

    sendPlayer()
    sendSocials()
    m.SendSettings()

    if m.GetSetting("hud.cinematic") then
        applyCinematic(true)
    end
end)

GAME.RegisterControl("toggle_hud", i18n("pausemenu_control_toggle_hud"), "f9"):on('pressed', function()
    hudToggledOff = not hudToggledOff

    ui.SetHudHiddenBy("hud-toggle", hudToggledOff)
    refreshRadar()

    if hudToggledOff then
        showExitHint("toggle_hud", "pausemenu_hud_hidden_exit_hint")
    else
        ui.vueUi:SendMessage({ action = "hud_hideExitHint" })
    end
end)

GAME.RegisterControl("toggle_cinematic", i18n("layouts.words.cinematic_bars"), "f10"):on('pressed', function()
    m.UpdateSetting("hud.cinematic", not m.GetSetting("hud.cinematic"))
    m.SendSettings()
end)

SEED.On('playerSpawned', function()
    sendPlayer()
end)

SEED.On('playerDied', function()
    m.ToggleMenu(false)
end)

local function isMenuOpenBlocked()
    local focused = SEED.Frames.FocusOrder[#SEED.Frames.FocusOrder]

    if focused and (focused.cursor or not focused.keepInput) then
        return true
    end

    return IsPauseMenuActive()
end

m.IsMenuOpenBlocked = isMenuOpenBlocked

local function canPlayPauseMenuMap(playerPed)
    return playerPed ~= 0
        and DoesEntityExist(playerPed)
        and not IsEntityDead(playerPed)
        and not IsPedInAnyVehicle(playerPed, false)
        and not IsPedRagdoll(playerPed)
        and not IsPedFalling(playerPed)
        and not IsPedSwimming(playerPed)
end

local function stopPauseMenuMap()
    if not isPauseMenuMapActive then return end

    isPauseMenuMapActive = false

    StopAnimTask(CPlayer().Ped, MAP_ANIM_DICT, MAP_ANIM_NAME, 1.0)

    if freeMapAnimDict then
        freeMapAnimDict()
        freeMapAnimDict = nil
    end

    m:EmitServer('setPauseMenuMapVisible', false)
end

local function playPauseMenuMap()
    local playerPed = CPlayer().Ped
    if not canPlayPauseMenuMap(playerPed) then
        stopPauseMenuMap()
        return
    end

    if not freeMapAnimDict then
        freeMapAnimDict = GAME.RequestAnimDict(MAP_ANIM_DICT)
    end

    if not IsEntityPlayingAnim(playerPed, MAP_ANIM_DICT, MAP_ANIM_NAME, 3) then
        TaskPlayAnim(playerPed, MAP_ANIM_DICT, MAP_ANIM_NAME, 8.0, -8.0, -1, MAP_ANIM_FLAGS, 0.0, false, false, false)
    end

    if not isPauseMenuMapActive then
        isPauseMenuMapActive = true
        m:EmitServer('setPauseMenuMapVisible', true)
    end
end

m:OnStart(function()
    if IS_GTA5 then
        local categoryManager = worldEditor.GetNodeManager("blip-categories")

        categoryManager:on("created", sendMapCategories)
        categoryManager:on("destroyed", sendMapCategories)

        local isCustomMap = MAP == 'london'

        local function queueBlipsRefresh()
            if isBlipsRefreshQueued then
                return
            end

            isBlipsRefreshQueued = true

            SEED.SetTimeout(BLIPS_REFRESH_DELAY, function()
                isBlipsRefreshQueued = false
                sendMapBlips()
            end)
        end

        SEED.On('blipAdded', queueBlipsRefresh)
        SEED.On('blipRemoved', queueBlipsRefresh)
        SEED.On('blipMoved', queueBlipsRefresh)

        SEED.On('playerSpawned', function(spawn, firstSpawn)
            if not firstSpawn then return end

            applyUiScale(uiScale)
            ui.SetWeaponAmmoEnabled(weaponAmmo)

            local Player = CPlayer()
            local theme = SEED.GetTheme()

            AddTextEntry("FE_THDR_GTAO", ('%s%s~w~ | ~b~%s~w~ [~b~%u~w~] | discord.gg/%s'):format(theme['game_color_code'], SERVER_NAME, CPlayer.AccountGetNickname() or Player.Name, Player.ServerID, GetConvar('discord_invite', 'invalid')))

            ReplaceHudColourWithRgba(116 , theme['primary-r'], theme['primary-g'], theme['primary-b'], 255)

            if isCustomMap then
                SetMapZoomDataLevel(0, 2.75, 0.9, 0.08, 0.0, 0.0)
                SetMapZoomDataLevel(1, 2.8, 0.9, 0.08, 0.0, 0.0)
                SetMapZoomDataLevel(2, 8.0, 0.9, 0.08, 0.0, 0.0)
                SetMapZoomDataLevel(3, 20.0, 0.9, 0.08, 0.0, 0.0)
                SetMapZoomDataLevel(4, 30.0, 0.9, 0.08, 0.0, 0.0)
                SetMapZoomDataLevel(5, 55.0, 0.0, 0.1, 2.0, 1.0)
                SetMapZoomDataLevel(6, 450.0, 0.0, 0.1, 1.0, 1.0)
                SetMapZoomDataLevel(7, 4.5, 0.0, 0.0, 0.0, 0.0)
                SetMapZoomDataLevel(8, 11.0, 0.0, 0.0, 2.0, 3.0)
            end
        end)

        if isCustomMap then
            local pauseMenuLoaded = false

            local dictList = {
                ["minimap_0_0"] = false,
                ["minimap_0_1"] = false,
                ["minimap_1_0"] = false,
                ["minimap_1_1"] = false,
                ["minimap_2_0"] = false,
                ["minimap_2_1"] = false,
                ["minimap_sea_0_0"] = false,
                ["minimap_sea_0_1"] = false,
                ["minimap_sea_1_0"] = false,
                ["minimap_sea_1_1"] = false,
                ["minimap_sea_2_0"] = false,
                ["minimap_sea_2_1"] = false,
                ["minimap_lod_128"] = false
            }

            m:Thread(function()
                for txdDict in pairs(dictList) do
                    GAME.RequestStreamedTextureDict(txdDict)
                    dictList[txdDict] = true
                end

                pauseMenuLoaded = true
            end)

            m:Thread(function()
                while not pauseMenuLoaded do
                    Wait(0)

                    DisableControlAction(0, 199, true)
                    DisableControlAction(0, 200, true)

                    if IsDisabledControlJustReleased(0, 199) or IsDisabledControlJustReleased(0, 200) then
                        local dictLoaded = 0

                        for txdDict in pairs(dictList) do
                            if dictList[txdDict] then
                                dictLoaded = dictLoaded + 1
                            end
                        end

                        local percentage = Utils.Math.Round((dictLoaded / Utils.Table.Length(dictList)) * 100)
                        GAME.Notification(i18n("pausemenu_map_loading", percentage))
                    end
                end
            end)
        end

        m:Thread(function()
            local blockedUntil = 0
            local escapeBlockedUntil = 0

            while true do
                DisableControlAction(0, 199, true)
                DisableControlAction(0, 200, true)

                if isMenuOpenBlocked() or CPlayer().Dead then
                    blockedUntil = GetGameTimer() + OPEN_BLOCK_DELAY
                end

                if SEED.Classes.ProgressBar.Current?.cancelable or GetGameTimer() < escapeCapturedUntil then
                    escapeBlockedUntil = GetGameTimer() + OPEN_BLOCK_DELAY
                end

                local escapeReleased = IsDisabledControlJustReleased(0, 200) and GetGameTimer() >= escapeBlockedUntil
                local pauseReleased = IsDisabledControlJustReleased(0, 199) and GetGameTimer() >= pauseCapturedUntil

                if GetGameTimer() >= blockedUntil and not isMenuOpen and (pauseReleased or escapeReleased) then
                    m.ToggleMenu(true)
                end

                Wait(0)
            end
        end)

        if ENABLE_MAP_ANIM then
            m:Thread(function()
                while true do
                    if isMapPageOpen then
                        playPauseMenuMap()
                    elseif isPauseMenuMapActive then
                        stopPauseMenuMap()
                    end

                    Wait(isMapPageOpen and 0 or 150)
                end
            end)
        end
    end
end)

m:OnStop(function()
    if not IS_GTA5 then
        return
    end

    TransitionFromBlurred(0.0)
    TriggerScreenblurFadeOut(0.0)

    if ENABLE_MAP_ANIM then
        stopPauseMenuMap()
    end
end)
