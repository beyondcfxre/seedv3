--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local environment = Modules.Get("environment")
local rageshit = Modules.Get("rageshit")

local RADAR_HEIGHT_RATIO <const> = 0.91
local MIN_BOTTOM_MARGIN <const> = 0.037
local lastMinimapRect = nil

local FRAME_TXD <const> = "seed_minimap_frame"
local frameSprite = nil

local MINIMAP_COMPONENTS <const> = {
    { "minimap", -0.0045, -0.0027, 0.150, 0.1842 },
    { "minimap_mask", 0.020, 0.032, 0.111, 0.159 },
    { "minimap_blur", -0.03, 0.022, 0.266, 0.237 }
}

m.minimapScale = 1.0

local appliedMinimapScale, appliedSafezone = nil, nil
local minimapLift = 0.0

function m.SetMinimapScale(scale)
    local safezone <const> = GetSafeZoneSize()
    if scale == appliedMinimapScale and safezone == appliedSafezone then
        return
    end

    appliedMinimapScale, appliedSafezone = scale, safezone
    m.minimapScale = scale

    minimapLift = math.max(0.0, MIN_BOTTOM_MARGIN - (1.0 - safezone) / 2)

    for i = 1, #MINIMAP_COMPONENTS do
        local component = MINIMAP_COMPONENTS[i]
        SetMinimapComponentPosition(component[1], "L", "B", component[2] * scale, component[3] * scale - minimapLift, component[4] * scale, component[5] * scale)
    end

    m:Thread(function()
        while IsPauseMenuActive() do
            Wait(100)
        end

        SetRadarBigmapEnabled(true, false)
        Wait(0)
        SetRadarBigmapEnabled(false, false)
    end)
end

function m.UpdateMinimapRect()
    if appliedMinimapScale then
        m.SetMinimapScale(appliedMinimapScale)
    end

    local coords, size = GAME.GetMinimapCoordsAndSize()
    local bigmap <const> = IsBigmapActive()
    if not bigmap then
        size = size * m.minimapScale
        coords = vec2(coords.x, coords.y + minimapLift)
    end

    local resolution <const> = GAME.GetScreenResolution()
    local height <const> = math.floor(size.y * resolution.y)

    local rectX <const> = math.floor(coords.x * resolution.x)
    local rectY <const> = math.floor(resolution.y - (coords.y * resolution.y)) - height
    local rectWidth <const> = math.floor(size.x * resolution.x)
    local rectHeight <const> = math.ceil(height * RADAR_HEIGHT_RATIO)
    local safezone <const> = GetSafeZoneSize()
    local rendering <const> = IsMinimapRendering() or m.IsMinimapComingBack()
    local enabled <const> = m.IsMinimapLaidOut()

    if
        lastMinimapRect and
        lastMinimapRect.x == rectX and
        lastMinimapRect.y == rectY and
        lastMinimapRect.width == rectWidth and
        lastMinimapRect.height == rectHeight and
        lastMinimapRect.safezone == safezone and
        lastMinimapRect.bigmap == bigmap and
        lastMinimapRect.rendering == rendering and
        lastMinimapRect.enabled == enabled
    then
        return
    end

    local rect <const> = {
        x = rectX,
        y = rectY,
        width = rectWidth,
        height = rectHeight,
        safezone = safezone,
        bigmap = bigmap,
        rendering = rendering,
        enabled = enabled
    }

    lastMinimapRect = rect
    m.SendHud({ action = "hud_setMinimapRect", rect = rect })

    local frameTop <const> = resolution.y - (coords.y + size.y) * resolution.y

    frameSprite = {
        x = (rect.x + rect.width / 2) / resolution.x,
        y = (frameTop + rect.height / 2) / resolution.y,
        width = rect.width / resolution.x,
        height = rect.height / resolution.y
    }
end

local FADE_IN <const> = { 200, 0.32, 0.72, 0.0, 1.0 }
local FADE_OUT <const> = { 150, 0.4, 0.0, 1.0, 1.0 }
local FADE_IN_HIDDEN_FRAMES <const> = 2

local MASK_WIDTH <const> = 512
local MASK_HEIGHT <const> = 256
local MASK_ROWS <const> = {
    { 0, 0, 512 },
    { 0, 0, 67, 16, 20, 1, 55, 54, 1, 110, 108, 1, 165, 162, 2, 189, 186, 244, 140, 142, 1, 93, 94, 2, 0, 0, 193 },
    { 0, 0, 65, 63, 62, 1, 126, 124, 1, 189, 186, 253, 126, 124, 1, 63, 62, 1, 0, 0, 190 },
    { 0, 0, 64, 63, 62, 1, 189, 186, 257, 63, 62, 1, 0, 0, 189 },
    { 0, 0, 63, 126, 124, 1, 189, 186, 259, 126, 124, 1, 0, 0, 188 },
    { 0, 0, 62, 126, 124, 1, 189, 186, 261, 148, 142, 1, 0, 0, 187 },
    { 0, 0, 61, 126, 124, 1, 189, 186, 263, 126, 124, 1, 0, 0, 186 },
    { 0, 0, 60, 63, 62, 1, 189, 186, 265, 63, 62, 1, 0, 0, 185 },
    { 0, 0, 60, 126, 124, 1, 189, 186, 265, 126, 124, 1, 0, 0, 185 },
    { 0, 0, 59, 33, 32, 1, 189, 186, 267, 63, 62, 1, 0, 0, 184 },
    { 0, 0, 59, 110, 108, 1, 189, 186, 267, 82, 85, 1, 0, 0, 184 },
    { 0, 0, 59, 110, 108, 1, 189, 186, 267, 117, 118, 1, 0, 0, 184 },
    { 0, 0, 59, 165, 162, 1, 189, 186, 267, 153, 152, 1, 0, 0, 184 },
    { 0, 0, 59, 189, 186, 268, 181, 178, 1, 0, 0, 184 },
    { 0, 0, 59, 189, 186, 269, 0, 0, 184 },
}
local MASK_ORDER <const> = {
    1, 43, 2, 1, 3, 1, 4, 1, 5, 1, 6, 1, 7, 1, 8, 1, 9, 1, 10, 1, 11, 1, 12, 1, 13, 2, 14, 1, 15, 142, 14, 1, 13, 2,
    12, 1, 11, 1, 10, 1, 9, 1, 8, 1, 7, 1, 6, 1, 5, 1, 4, 1, 3, 1, 2, 1, 1, 43
}
local MASK_GAME_INTERIOR <const> = 189
local MASK_SHOWN_INTERIOR <const> = 255
local MASK_TXD <const> = "seed_minimap_fade"

local maskTxd = nil
local maskTexNames = {}
local maskLevel = nil
local movieAlpha = nil

local radarWanted = nil
local radarAlpha = 1.0
local radarFade = nil

local function cubicBezier(curve, x)
    local x1 <const>, y1 <const>, x2 <const>, y2 <const> = curve[2], curve[3], curve[4], curve[5]
    local low, high, t = 0.0, 1.0, x

    for _ = 1, 20 do
        t = (low + high) / 2
        local u <const> = 1 - t
        if 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t < x then
            low = t
        else
            high = t
        end
    end

    local u <const> = 1 - t
    return 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t
end

local function buildMaskData(level)
    local rows <const> = {}
    for i = 1, #MASK_ROWS do
        local runs <const> = MASK_ROWS[i]
        local parts <const> = {}

        for j = 1, #runs, 3 do
            local red <const> = runs[j] * level * MASK_SHOWN_INTERIOR // (255 * MASK_GAME_INTERIOR)
            local green <const> = runs[j + 1] * level * MASK_SHOWN_INTERIOR // (255 * MASK_GAME_INTERIOR)
            parts[#parts + 1] = string.char(red, green, red, 255):rep(runs[j + 2])
        end

        rows[i] = table.concat(parts)
    end

    local lines <const> = {}
    for i = 1, #MASK_ORDER, 2 do
        for _ = 1, MASK_ORDER[i + 1] do
            lines[#lines + 1] = rows[MASK_ORDER[i]]
        end
    end

    return table.concat(lines)
end

local MASK_STEPS <const> = 16

local function ensureMaskTexture(level)
    local txn = maskTexNames[level]
    if txn then
        return txn
    end

    if not maskTxd then
        maskTxd = CreateRuntimeTxd(MASK_TXD)
    end

    txn = ("mask_%d"):format(level)
    local tex <const> = CreateRuntimeTexture(maskTxd, txn, MASK_WIDTH, MASK_HEIGHT)
    local data <const> = buildMaskData(level)
    SetRuntimeTextureArgbData(tex, data, #data)
    CommitRuntimeTexture(tex)
    maskTexNames[level] = txn
    return txn
end

local function setMaskLevel(level)
    if level == maskLevel then
        return
    end

    local wasMissing <const> = maskTexNames[level] == nil
    local txn <const> = ensureMaskTexture(level)
    if wasMissing then
        collectgarbage('step', 512)
    end

    AddReplaceTexture("platform:/textures/graphics", "radarmasksm", MASK_TXD, txn)
    maskLevel = level
end

m:OnStart(function()
    for step = 0, MASK_STEPS do
        ensureMaskTexture(step * 255 // MASK_STEPS)
    end
    collectgarbage('collect')
end)

local function applyRadarAlpha(alpha)
    setMaskLevel(math.floor(alpha * MASK_STEPS + 0.5) * 255 // MASK_STEPS)

    local percent <const> = math.floor(alpha * 100 + 0.5)
    if percent ~= movieAlpha and m.minimapScaleform then
        BeginScaleformMovieMethod(m.minimapScaleform, "SEED_SET_ALPHA")
        ScaleformMovieMethodAddParamInt(percent)
        EndScaleformMovieMethod()
        movieAlpha = percent
    end
end

function m.ReapplyMinimapMask()
    maskLevel = nil
end

function m.UpdateMinimapFade(wanted)
    local now <const> = GetGameTimer()

    if radarWanted == nil then
        radarWanted, radarAlpha = wanted, wanted and 1.0 or 0.0
    elseif wanted ~= radarWanted then
        radarWanted = wanted
        radarFade = {
            from = radarAlpha,
            curve = wanted and FADE_IN or FADE_OUT,
            startedAt = now,
            hiddenFrames = (wanted and radarAlpha == 0.0) and FADE_IN_HIDDEN_FRAMES or 0
        }
    end

    local fade <const> = radarFade
    if fade then
        if fade.hiddenFrames > 0 then
            fade.hiddenFrames = fade.hiddenFrames - 1
            fade.startedAt = now
            applyRadarAlpha(0.0)
            return false
        end

        local to <const> = radarWanted and 1.0 or 0.0
        local progress <const> = math.min(1.0, (now - fade.startedAt) / fade.curve[1])
        radarAlpha = fade.from + (to - fade.from) * cubicBezier(fade.curve, progress)

        if progress >= 1.0 then
            radarAlpha = to
            radarFade = nil
        end
    end

    applyRadarAlpha(radarAlpha)

    return radarAlpha > 0.0
end

function m.IsMinimapComingBack()
    return m.IsHudComponentVisible(m.HudComponent.MINIMAP)
        and not IsRadarHidden()
        and GetConvarInt("profile_radarMode", 1) ~= 0
        and (radarWanted == false or (radarWanted == true and radarFade ~= nil))
end

function m.CutMinimapFade()
    radarWanted = nil
    radarFade = nil
end

function m.DrawMinimapFrame()
    if not frameSprite or radarAlpha <= 0.0 or not IsMinimapRendering() or (not m.hudVisible and m.IsHudComponentVisible(m.HudComponent.MINIMAP)) then
        return
    end

    local theme <const> = SEED.GetTheme()
    local alpha <const> = math.floor(radarAlpha * 255 + 0.5)

    SetScriptGfxDrawOrder(1)
    DrawSprite(FRAME_TXD, "frame", frameSprite.x, frameSprite.y, frameSprite.width, frameSprite.height, 0.0, 255, 255, 255, alpha)
    DrawSprite(FRAME_TXD, "accent", frameSprite.x, frameSprite.y, frameSprite.width, frameSprite.height, 0.0, theme['primary-r'], theme['primary-g'], theme['primary-b'], alpha)
    SetScriptGfxDrawOrder(4)
end

m:On("ready", function()
    local txd <const> = CreateRuntimeTxd(FRAME_TXD)

    CreateRuntimeTextureFromImage(txd, "frame", ("%s/assets/minimap_frame.png"):format(m:GetPath()))
    CreateRuntimeTextureFromImage(txd, "accent", ("%s/assets/minimap_frame_accent.png"):format(m:GetPath()))
end)

local lastStreet, lastDistrict, lastMainRoad = nil, nil, nil

local MAIN_ROAD_RESCAN_DISTANCE <const> = 30.0
local MAIN_ROAD_MAX_DISTANCE <const> = 250.0
local mainRoadScannedAt = nil

m.streetOverride = nil

local function findMainRoad(coords, street)
    local found, nodeCoords = GetClosestMajorVehicleNode(coords.x, coords.y, coords.z, 3.0, 0)
    if not found or #(coords - nodeCoords) > MAIN_ROAD_MAX_DISTANCE then
        return nil
    end

    local mainRoad <const> = GAME.GetStreetLabelAtCoord(nodeCoords)

    return (mainRoad ~= '' and mainRoad ~= street) and mainRoad or nil
end

function m.UpdateStreetInfo()
    local override <const> = m.streetOverride
    local coords <const> = override and override.coords or CPlayer().Coords
    local streetHash <const> = GAME.GetStreetNameAtCoord(coords)

    local street <const> = GAME.GetStreetNameFromHashKey(streetHash)
    local district <const> = GAME.GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z)) or ""

    local mainRoad = lastMainRoad
    if street ~= lastStreet or not mainRoadScannedAt or #(coords - mainRoadScannedAt) > MAIN_ROAD_RESCAN_DISTANCE then
        mainRoadScannedAt = coords
        mainRoad = findMainRoad(coords, street)
    end

    if street == lastStreet and district == lastDistrict and mainRoad == lastMainRoad then
        return
    end

    local streetChanged <const> = street ~= lastStreet
    lastStreet, lastDistrict, lastMainRoad = street, district, mainRoad

    m.SendHud({ action = "hud_setStreetInfo", info = { street = street, district = district, mainRoad = mainRoad } })

    if streetChanged then
        m:Emit("streetChanged", street, coords)
    end
end

local territoryBadge = nil

local function refreshZoneBadge()
    m.SendHud({
        action = "hud_setZoneBadge",
        badge = environment.IsInSafezone() and { label = i18n("hud_safezone_badge") } or territoryBadge
    })
end

environment:On("enteredSafezone", refreshZoneBadge)
environment:On("exitedSafezone", refreshZoneBadge)

function m.SetTerritoryBadge(badge)
    territoryBadge = badge
    refreshZoneBadge()
end

local RADAR_MAP_SLOT_VARIANT <const> = 16
local RADAR_MAP_SLOT_COLUMN <const> = 17
local RADAR_MAP_SLOT_ROW <const> = 5
local RADAR_MAP_DAY <const> = 199
local RADAR_MAP_NIGHT <const> = 198
local RADAR_MAP_BASE <const> = 100
local RADAR_MAP_FIRST_COLUMN <const> = -1
local RADAR_MAP_LAST_COLUMN <const> = 9
local RADAR_MAP_ROWS <const> = 13
local RADAR_MAP_UNIT <const> = 0.01421
local RADAR_MAP_ORIGIN_X <const> = 58.84
local RADAR_MAP_ORIGIN_Y <const> = 119.43
local RADAR_MAP_TILE <const> = 16
local RADAR_MAP_EVERY <const> = 1000
local RADAR_MAP_RELEASE_AFTER <const> = 5000

local function forEachRadarMapDict(variant, column, row, each)
    for r = math.max(0, row - 1), math.min(RADAR_MAP_ROWS - 1, row + 1) do
        for c = math.max(RADAR_MAP_FIRST_COLUMN, column - 1), math.min(RADAR_MAP_LAST_COLUMN, column + 1) do
            each(("rc_%s_%d_%d"):format(variant, c, r))
        end
    end
end

m:Thread(function()
    local wanted = {}
    local flips = {}
    local shown = nil

    local function send(slot, colour)
        flips[slot] = not flips[slot]
        SetMinimapComponent(slot, flips[slot], colour)
    end

    local RADAR_MAP_RESEND <const> = 5000
    local sentShown, sentAt = nil, 0

    Wait(750)

    while true do
        local now = GetGameTimer()
        local coords = GetEntityCoords(PlayerPedId())
        local column = math.floor((RADAR_MAP_ORIGIN_X + coords.x * RADAR_MAP_UNIT) / RADAR_MAP_TILE)
        local row = math.floor((RADAR_MAP_ORIGIN_Y - coords.y * RADAR_MAP_UNIT) / RADAR_MAP_TILE)
        column = math.max(RADAR_MAP_FIRST_COLUMN, math.min(RADAR_MAP_LAST_COLUMN, column))
        row = math.max(0, math.min(RADAR_MAP_ROWS - 1, row))
        local variant = environment.GetUiTheme() == "night" and "n" or "j"

        local unchanged <const> = shown ~= nil and shown.variant == variant and shown.column == column and shown.row == row

        if not unchanged then
            local ready = true
            local dicts = {}
            forEachRadarMapDict(variant, column, row, function(dict)
                dicts[#dicts + 1] = dict
                if not wanted[dict] then
                    RequestStreamedTextureDict(dict, false)
                end
                wanted[dict] = now
                if not HasStreamedTextureDictLoaded(dict) then
                    ready = false
                end
            end)

            if ready then
                shown = { variant = variant, column = column, row = row, dicts = dicts }
            end
        end

        if shown then
            local dicts <const> = shown.dicts
            for i = 1, #dicts do
                wanted[dicts[i]] = now
            end

            if shown ~= sentShown or now - sentAt >= RADAR_MAP_RESEND then
                sentShown, sentAt = shown, now
                send(RADAR_MAP_SLOT_VARIANT, shown.variant == "n" and RADAR_MAP_NIGHT or RADAR_MAP_DAY)
                send(RADAR_MAP_SLOT_COLUMN, RADAR_MAP_BASE + shown.column)
                send(RADAR_MAP_SLOT_ROW, RADAR_MAP_BASE + shown.row)
            end
        end

        for dict, last in pairs(wanted) do
            if now - last > RADAR_MAP_RELEASE_AFTER then
                SetStreamedTextureDictAsNoLongerNeeded(dict)
                wanted[dict] = nil
            end
        end

        Wait(RADAR_MAP_EVERY)
    end
end)

local RADAR_INTERIOR_PLANS <const> = {}
for _, hash in ipairs({
    18753073, 29297920, 32192431, 45843946, 53110295, 64079695, 81448552, 87116549,
    100340708, 101947763, 104400053, 142194897, 157995960, 169410130, 188237740, 222538689,
    223682799, 225974099, 226571584, 232288342, 263019828, 268856280, 298897558, 299191145,
    299836641, 325451334, 340622950, 350165203, 382302312, 395687705, 396257289, 426990114,
    465933667, 491317997, 523728820, 547496888, 551019620, 551616411, 559841430, 572185044,
    574787398, 604839936, 607268480, 611201580, 620595160, 638945734, 671821784, 672057080,
    692684574, 710573470, 720927456, 724853249, 745133575, 753951660, 755114396, 760271382,
    777023602, 791892696, 836427218, 845947573, 854019520, 877826681, 940373102, 1002897185,
    1007699158, 1014251895, 1031350096, 1045460371, 1066062846, 1075565598, 1076883030, 1108333460,
    1126589261, 1137591845, 1159324313, 1210273315, 1237123204, 1242324646, 1244617966, 1248266663,
    1251733459, 1290691239, 1303212099, 1304792307, 1313058309, 1314234446, 1338737678, 1357932896,
    1385227178, 1428674261, 1440278926, 1451945473, 1457285595, 1465547626, 1477966980, 1479548460,
    1502135388, 1517427925, 1519556632, 1535812639, 1539880578, 1549886616, 1554563346, 1575184793,
    1581294721, 1596791599, 1617951197, 1618218397, 1628143791, 1649429645, 1658711316, 1667328242,
    1681413451, 1684803001, 1704012289, 1716595220, 1724779208, 1734762981, 1746464996, 1753457757,
    1791760933, 1794930879, 1797786961, 1804354610, 1847849587, 1850662048, 1860847426, 1873689758,
    1874885987, 1904397061, 1906615853, 1911774823, 1912197552, 1914093948, 1932111343, 1944407757,
    1947430931, 1972110316, 1979383629, 1984342821, 2005138720, 2014101067, 2031994663, 2057322682,
    2060616239, 2072500059, 2081281344, 2081927167, 2084473918, 2092539216, 2110875836, 2166505740,
    2182846399, 2183597379, 2184801816, 2200707135, 2238229841, 2240848963, 2243729813, 2261503591,
    2264733808, 2266545400, 2287809945, 2305971967, 2309566359, 2325977207, 2349762459, 2429575016,
    2436346921, 2445348866, 2454017142, 2458707433, 2466983751, 2468983919, 2471697375, 2473630971,
    2487784858, 2506843673, 2510424210, 2513677473, 2534770801, 2537665061, 2547628714, 2556174080,
    2597375693, 2604216443, 2604928035, 2614217053, 2700496377, 2700932031, 2707902698, 2710314830,
    2725746152, 2737735468, 2747397295, 2748336282, 2753496601, 2769004935, 2785612356, 2789279894,
    2790242728, 2797016247, 2804392922, 2810650566, 2814172487, 2814402943, 2817836148, 2819004139,
    2825451971, 2834556377, 2861009345, 2885533878, 2887227436, 2908499811, 2922195218, 2959581328,
    2968265383, 2998784727, 3026799998, 3063328744, 3078755073, 3083560254, 3090553179, 3101134819,
    3113481213, 3114188330, 3199741720, 3212053710, 3224364317, 3232302352, 3250942099, 3263636056,
    3273555063, 3288659403, 3316312527, 3342848779, 3372243273, 3378868878, 3391042476, 3399754112,
    3425927872, 3432762226, 3538645646, 3582253930, 3587795206, 3587795341, 3611448162, 3616464270,
    3627243541, 3635550123, 3651860449, 3659566591, 3661284625, 3669671742, 3690199222, 3699881347,
    3700021152, 3713406170, 3758337299, 3788395110, 3800349058, 3816969092, 3832685520, 3855388868,
    3864983965, 3894793287, 3923485432, 3927577858, 3939330082, 3944387599, 3944478787, 3958348001,
    3995986907, 4014505412, 4018482287, 4035895314, 4047227024, 4057187178, 4072261326, 4102803294,
    4137818504, 4146606610, 4159811761, 4164204761, 4165298046, 4170852220, 4187740826, 4205710902,
    4207856348, 4213851576, 4215916068, 4221947581, 4242268455, 4256578670, 4268309143,
    402919104, 2216518702, 2931546930, 3854835789, 4050324362, 4149653587,
    2326693607,
    2141806640, 3824485185,
    1530315073,
    2851716798,
    626363924, 797202974, 1282822708, 1594327786, 3361246623, 3616225011,
    164437691, 1855188787, 1975778630, 2439777779, 2574468285, 3680022772,
    1693130592, 1866085374, 2047855125, 2457729669, 3177271371,
    2808292012,
    3015190586,
    663718629, 961031766, 2330317200, 2629662015,
    324342020, 850262093,
    4192188789,
    2259432960, 3001837482,
}) do
    RADAR_INTERIOR_PLANS[hash] = true
end

m:Thread(function()
    local interior, hasPlan = 0, false

    while true do
        local id = GetInteriorFromEntity(PlayerPedId())
        if id ~= interior then
            interior = id
            hasPlan = false
            if id ~= 0 then
                local _, hash = GetInteriorLocationAndNamehash(id)
                hasPlan = RADAR_INTERIOR_PLANS[hash & 0xFFFFFFFF] == true
            end
        end

        if hasPlan then
            rageshit.PauseRadarZoomNextFrame()
        else
            SetRadarAsExteriorThisFrame()
        end

        Wait(0)
    end
end)
