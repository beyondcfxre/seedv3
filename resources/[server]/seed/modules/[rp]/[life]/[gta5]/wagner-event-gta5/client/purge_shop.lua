--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')

local CFG = m:CFG()
local ui = Modules.Get('ui')
local vehicleModule = Modules.Get('vehicle')

local CATALOG_BOTTOM <const> = 624
local CATALOG_HEIGHT <const> = CATALOG_BOTTOM - 184
local CATALOG_PADDING <const> = 10

local shop
local requestedTextures = {}

function m.IsPurgeShopOpen()
    return shop ~= nil
end

local canvasWidth, canvasLeft = 1.0, 0.0
local function rect(x, y, w, h, r, g, b, a)
    DrawRect(canvasLeft + (x + w / 2) / 1280 * canvasWidth, (y + h / 2) / 720, w / 1280 * canvasWidth, h / 720, r, g, b, a or 255)
end

local function text(value, x, y, size, r, g, b, right)
    SetTextFont(0)
    SetTextScale(0.0, size)
    SetTextColour(r or 255, g or 255, b or 255, 255)
    SetTextCentre(false)
    SetTextRightJustify(right == true)
    SetTextWrap(canvasLeft, canvasLeft + x / 1280 * canvasWidth)

    if not right then
        SetTextWrap(0.0, 1.0)
    end

    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(value)
    EndTextCommandDisplayText(canvasLeft + x / 1280 * canvasWidth, y / 720)
end

local function catalogText(value, x, y, size, ...)
    if y >= 184 and y + math.ceil(size * 50) <= CATALOG_BOTTOM then
        text(value, x, y, size, ...)
    end
end

local function catalogRect(x, y, w, h, ...)
    local top, bottom = math.max(184, y), math.min(CATALOG_BOTTOM, y + h)
    if bottom > top then rect(x, top, w, bottom - top, ...) end
end

local function catalogImage(vehicle, x, y)
    local height = 130
    local top, bottom = math.max(184, y), math.min(CATALOG_BOTTOM, y + height)
    if bottom <= top then
        return
    end

    DrawSpriteUv(vehicle.txd, vehicle.texture, canvasLeft + (x + 130) / 1280 * canvasWidth,
        (top + bottom) / 2 / 720, 260 / 1280 * canvasWidth, (bottom - top) / 720,
        0.0, (top - y) / height, 1.0, (bottom - y) / height, 0.0, 255, 255, 255, 255
    )
end

local function money(amount)
    local result = tostring(amount or 0):reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', '')
    return result .. ' $'
end

local function call(handle, name, ...)
    BeginScaleformMovieMethod(handle, name)

    for _, value in ipairs({ ... }) do
        if type(value) == 'string' then
            ScaleformMovieMethodAddParamTextureNameString(value)
        elseif type(value) == 'boolean' then
            ScaleformMovieMethodAddParamBool(value)
        elseif math.type(value) == 'integer' then
            ScaleformMovieMethodAddParamInt(value)
        else
            ScaleformMovieMethodAddParamFloat(value)
        end
    end

    EndScaleformMovieMethod()
end

local function closeShop()
    local previous = shop
    shop = nil

    if previous then
        m.RefreshPurgeKills()
    end

    if previous and previous.releaseVehicleHud then
        previous.releaseVehicleHud()
    end

    LocalPlayer.state:set('purge:shopOpen', false, false)
    TriggerEvent('chat:setSuppressed', false)

    if previous and previous.hudVisibility then
        for id, visible in pairs(previous.hudVisibility) do
            ui.ChangeHudComponentVisibility(id, visible)
        end
    end

    if previous and previous.hudFrame and not previous.hudFrame.destroyed then
        previous.hudFrame:Show()
    end

    if previous and previous.handle then
        SetScaleformMovieAsNoLongerNeeded(previous.handle)
    end

    for txd in pairs(requestedTextures) do
        SetStreamedTextureDictAsNoLongerNeeded(txd)
    end

    requestedTextures = {}
end

local function inside(mx, my, x, y, w, h)
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function buy(state)
    if state.pending or not state.selected then
        return
    end

    local vehicle = CFG.PurgeVehicles[state.selected]
    state.pending = true
    state.message = 'Livraison en cours...'

    m:TriggerServerCallback('buyPurgeVehicle', function(success, message, balances)
        if shop ~= state then
            return
        end

        state.pending = false
        state.message = message

        if balances then
            state.balances = balances
        end

        if success then
            closeShop()
            SEED.ShowSplash('~r~PURGE~s~ - LIVRAISON EFFECTUEE', 'Bonne chasse', 5000)
            PlaySoundFrontend(-1, 'PURCHASE', 'HUD_LIQUOR_STORE_SOUNDSET', true)
        end
    end, vehicle.model, state.method)
end

local function drawShop(state)
    local bankAccount = CPlayer.GetCharacterMainBankAccount()
    state.balances.bank = bankAccount and bankAccount:GetBalance() or 0

    local aspect = GetAspectRatio(false)
    canvasWidth = math.min(1.0, (16.0 / 9.0) / aspect)
    canvasLeft = (1.0 - canvasWidth) / 2

    local mx = (GetDisabledControlNormal(0, 239) - canvasLeft) / canvasWidth * 1280
    local my = GetDisabledControlNormal(0, 240) * 720
    local mouseMoved = not state.mx or math.abs(mx - state.mx) + math.abs(my - state.my) > 0.1
    state.mx, state.my = mx, my
    local clicked = IsDisabledControlJustReleased(0, 237)

    local maxScroll = math.max(0, math.ceil(#CFG.PurgeVehicles / 3) * 190 - 20 + 2 * CATALOG_PADDING - CATALOG_HEIGHT)
    local previousScroll = state.scroll
    if IsDisabledControlJustPressed(0, 15) then state.scroll = math.max(0, state.scroll - 55) end
    if IsDisabledControlJustPressed(0, 14) then state.scroll = math.min(maxScroll, state.scroll + 55) end
    local hoverChanged = mouseMoved or state.scroll ~= previousScroll

    local step = 0
    if IsDisabledControlJustPressed(0, 174) then step = -1 end
    if IsDisabledControlJustPressed(0, 175) then step = 1 end
    if IsDisabledControlJustPressed(0, 172) then step = -3 end
    if IsDisabledControlJustPressed(0, 173) then step = 3 end

    if step ~= 0 and not state.pending then
        state.selected = math.max(1, math.min(#CFG.PurgeVehicles, (state.selected or 0) + step))
        local top = math.floor((state.selected - 1) / 3) * 190
        state.scroll = math.max(0, math.min(maxScroll, math.max(top + 170 + 2 * CATALOG_PADDING - CATALOG_HEIGHT, math.min(top, state.scroll))))
    end

    if IsDisabledControlJustReleased(0, 202) or IsDisabledControlJustReleased(0, 200) then
        closeShop()
        return
    end

    DrawRect(0.5, 0.5, 1.0, 1.0, 16, 17, 14, 255)
    DrawScaleformMovie(state.handle, 0.5, 0.5, canvasWidth, 1.0, 255, 255, 255, 255, 0)
    rect(0, 94, 1280, 626, 38, 39, 32)
    rect(198, 94, 884, 626, 10, 11, 9)

    local selectedByClick = false
    for index, vehicle in ipairs(CFG.PurgeVehicles) do
        local x = 220 + ((index - 1) % 3) * 282
        local y = 184 + CATALOG_PADDING + math.floor((index - 1) / 3) * 190 - state.scroll
        local hovered = my >= 184 and my < CATALOG_BOTTOM and inside(mx, my, x, y, 260, 170)

        if hoverChanged and not state.pending then
            if hovered then
                state.selected = index
            elseif state.selected == index then
                state.selected = nil
            end
        end
        if hovered and clicked and not state.pending then
            state.selected = index
            selectedByClick = true
        end

        local selected = state.selected == index
        catalogRect(x - 2, y - 2, 264, 174, selected and 193 or 66, selected and 176 or 67, selected and 118 or 58)
        catalogRect(x, y, 260, 170, 50, 51, 43)

        if HasStreamedTextureDictLoaded(vehicle.txd) then
            catalogImage(vehicle, x, y)
        else
            catalogText(vehicle.label, x + 14, y + 55, 0.3, 185, 183, 168)
        end

        catalogRect(x, y, 260, 21, 20, 23, 17, 210)
        catalogText('PURGE - LIVRAISON IMMEDIATE', x + 8, y + 2, 0.20)
        catalogRect(x, y + 130, 260, 40, selected and 81 or 42, selected and 78 or 43, selected and 57 or 37)
        catalogText(string.upper(vehicle.label), x + 8, y + 132, 0.25)
        local affordable = state.balances[state.method] >= vehicle.price
        catalogText(money(vehicle.price), x + 252, y + 150, 0.25, affordable and 255 or 225, affordable and 255 or 115, affordable and 255 or 105, true)
    end

    rect(198, 94, 884, 90, 10, 11, 9)
    text('WARSTOCK', 220, 99, 0.70, 232, 229, 210)
    text('CACHE & CARRY', 222, 139, 0.25, 193, 183, 149)
    text('CATALOGUE PURGE', 1064, 105, 0.35, 193, 183, 149, true)
    text('9 VEHICULES / LIVRAISON SUR PLACE', 1064, 140, 0.22, 215, 215, 205, true)
    rect(220, 174, 844, 2, 118, 113, 86)
    rect(198, CATALOG_BOTTOM, 884, 720 - CATALOG_BOTTOM, 10, 11, 9)
    text("Les véhicules achetés ne seront disponibles que pendant la durée de l'événement", 220, 648, 0.24, 225, 115, 105)
    text(state.message or 'Clic : acheter   |   Fleches : selection   |   Molette : defiler   |   Echap : fermer', 220, 684, 0.24, 183, 183, 172)
    rect(0, 0, 1280, 47, 12, 12, 12)
    text(money(state.balances.bank), 1220, 12, 0.43, 146, 213, 127, true)

    if maxScroll > 0 then
        rect(1072, 184, 3, CATALOG_HEIGHT, 45, 46, 39)
        rect(1072, 184 + state.scroll / maxScroll * (CATALOG_HEIGHT - 140), 3, 140, 170, 164, 128)
    end

    if selectedByClick or IsDisabledControlJustReleased(0, 201) then buy(state) end
    SetMouseCursorActiveThisFrame()
    SetMouseCursorSprite(1)
end

m:OnNet('openPurgeShop', function(balances)
    if shop or not GlobalState.PurgeEvent or IsNuiFocused() or IsPauseMenuActive() then
        return
    end

    local state = { balances = balances, method = 'bank', scroll = 0 }
    shop = state
    m.RefreshPurgeKills()
    state.releaseVehicleHud = vehicleModule.SuppressHud()

    LocalPlayer.state:set('purge:shopOpen', true, false)
    TriggerEvent('chat:setSuppressed', true)
    state.hudVisibility = {}

    for _, id in pairs(ui.HudComponent) do
        state.hudVisibility[id] = ui.IsHudComponentVisible(id)
        ui.ChangeHudComponentVisibility(id, false)
    end

    if ui.frame and ui.frame.visible then
        state.hudFrame = ui.frame
        state.hudFrame:Hide()
    end

    state.handle = RequestScaleformMovie('WEB_BROWSER')
    local deadline = GetGameTimer() + 5000

    while shop == state and not HasScaleformMovieLoaded(state.handle) and GetGameTimer() < deadline do
        Wait(0)
    end

    if shop ~= state then
        return
    end

    if not HasScaleformMovieLoaded(state.handle) then
        closeShop()
        SEED.Notification('Impossible de charger le catalogue.')
        return
    end

    call(state.handle, 'SET_BROWSER_SKIN', 0)
    call(state.handle, 'SET_MULTIPLAYER', true)
    call(state.handle, 'updateAddressBarText', 'PURGE_UNITY_COM')
    call(state.handle, 'HIDE_CURSOR')

    for _, vehicle in ipairs(CFG.PurgeVehicles) do
        if not requestedTextures[vehicle.txd] then
            RequestStreamedTextureDict(vehicle.txd, false)
            requestedTextures[vehicle.txd] = true
        end
    end

    SetCursorLocation(0.5, 0.5)

    while shop == state do
        if not GlobalState.PurgeEvent or IsEntityDead(PlayerPedId()) or IsPauseMenuActive() or IsNuiFocused() then
            closeShop()
            break
        end

        DisableAllControlActions(0)
        DisablePlayerFiring(PlayerId(), true)
        HideHudAndRadarThisFrame()

        for _, id in pairs(ui.HudComponent) do
            if ui.IsHudComponentVisible(id) then ui.ChangeHudComponentVisibility(id, false) end
        end

        drawShop(state)
        Wait(0)
    end
end)

local vehicleBlips = {}

local function removeVehicleBlip(netId)
    local tracked = vehicleBlips[netId]
    vehicleBlips[netId] = nil

    if tracked and tracked.blip and DoesBlipExist(tracked.blip) then
        RemoveBlip(tracked.blip)
    end
end

local function removeVehicleBlips()
    for netId in pairs(vehicleBlips) do
        removeVehicleBlip(netId)
    end
end

local function refreshVehicleBlip(netId, tracked)
    local handle = NetworkDoesEntityExistWithNetworkId(netId) and NetToVeh(netId) or 0
    local vehicle = handle ~= 0 and DoesEntityExist(handle) and handle or nil
    if vehicle then
        tracked.coords = GetEntityCoords(vehicle)
    end

    if tracked.blip and DoesBlipExist(tracked.blip) and tracked.vehicle == vehicle then
        return
    end

    if tracked.blip and DoesBlipExist(tracked.blip) then
        RemoveBlip(tracked.blip)
    end

    tracked.vehicle = vehicle
    tracked.blip = vehicle and AddBlipForEntity(vehicle) or AddBlipForCoord(tracked.coords.x, tracked.coords.y, tracked.coords.z)

    local model = GetHashKey(tracked.entry.model)
    SetBlipSprite(tracked.blip, IsThisModelAHeli(model) and 64 or IsThisModelABike(model) and 226 or 225)
    SetBlipColour(tracked.blip, 1)
    SetBlipAsShortRange(tracked.blip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('%s (Véhicule Purge)'):format(tracked.entry.label))
    EndTextCommandSetBlipName(tracked.blip)
end

local function addVehicleBlip(netId, model, coords)
    local entry
    for _, vehicle in ipairs(CFG.PurgeVehicles) do
        if vehicle.model == model then entry = vehicle end
    end

    if not entry or vehicleBlips[netId] then
        return
    end

    local tracked = { entry = entry, coords = coords }
    local startLoop = next(vehicleBlips) == nil
    vehicleBlips[netId] = tracked
    refreshVehicleBlip(netId, tracked)

    if not startLoop then
        return
    end

    m:Thread(function()
        while next(vehicleBlips) do
            for trackedNetId, trackedVehicle in pairs(vehicleBlips) do
                refreshVehicleBlip(trackedNetId, trackedVehicle)
            end

            Wait(500)
        end
    end)
end

m:OnNet('addPurgeVehicleBlip', addVehicleBlip)
m:OnNet('removePurgeVehicleBlip', removeVehicleBlip)

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then
        return
    end

    m:EmitServerCb('getPurgeVehicleBlips', function(blips)
        for _, blip in ipairs(blips) do
            addVehicleBlip(blip.netId, blip.model, blip.coords)
        end
    end)
end)

m:OnStop(function()
    closeShop()
    removeVehicleBlips()
end)
AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        closeShop()
        removeVehicleBlips()
    end
end)
