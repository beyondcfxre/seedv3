--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("driveby-gta5")

local CFG <const> = m:CFG()

local adminMod = Modules.Get("admin")

local worldEditorMod = Modules.Get("world-editor")

local MAX_SEARCH_RESULTS <const> = 50
local PREVIEW_WEAPON <const> = `WEAPON_PISTOL`

local CLASS_LABELS <const> = {
    [0] = i18n("compacts_cat"), [1] = i18n("sedans_cat"), [2] = i18n("suvs_cat"), [3] = i18n("coupes_cat"), [4] = i18n("muscle"),
    [5] = i18n("sportsclassics_cat"), [6] = i18n("sports_cat"), [7] = i18n("super_cat"), [8] = i18n("motorcycles_cat"), [9] = i18n("offroad_cat"),
    [10] = i18n("industrial_cat"), [11] = i18n("utility_cat"), [12] = i18n("vans_cat"), [13] = i18n("cycles_cat"), [14] = i18n("boats"),
    [15] = i18n("helicopters"), [16] = i18n("planes"), [17] = i18n("service"), [18] = i18n("emergency_cat"), [19] = i18n("military_cat"),
    [20] = i18n("commercials_cat"), [21] = i18n("trains_cat"), [22] = i18n("openwheel_cat")
}

local SEAT_LABELS <const> = {
    [0] = i18n("driveby_seat_front_passenger"),
    [1] = i18n("driveby_seat_rear_left"),
    [2] = i18n("driveby_seat_rear_right")
}

local function seatLabel(seat)
    return SEAT_LABELS[seat] or i18n("driveby_seat_n", seat + 1)
end

local function isRightSideSeat(seat)
    return seat % 2 == 0
end

local function clipsetLabel(clipset)
    if clipset == m.DISABLED_CLIPSET then
        return i18n("driveby_disabled")
    end

    return clipset or i18nU("none_f")
end

local function resolveClipset(seat, stored)
    if stored == m.DISABLED_CLIPSET then
        return nil
    end

    return stored or m.DefaultClipsets[seat]
end

local function isConfigurable(model)
    return not CFG.BlacklistedClass[GetVehicleClassFromName(model)]
end

local function getSeatClipset(vehicle, seat)
    local seats = m.Anims[vehicle.model]
    return seats and seats[seat] or nil
end

local previewRequest = nil
local layoutByModel = {}
local previewRunning = false

local function stopPreview()
    previewRequest = nil
end

local function previewCoords(model)
    local minDim, maxDim = GetModelDimensions(model)
    local dim = maxDim - minDim
    local maxDimAxis = math.max(dim.x, dim.y, dim.z)

    local worldVector, normalVector = GetWorldCoordFromScreenCoord(0.5, 0.5)
    return worldVector + normalVector * (6 + (maxDimAxis / 2))
end

local function previewHeading(seat)
    return (GetGameplayCamRot(2).z + (isRightSideSeat(seat) and 270.0 or 90.0)) % 360
end

local function placePreview(active)
    local coords = previewCoords(active.model)
    SetEntityCoordsNoOffset(active.vehicle, coords.x, coords.y, coords.z, false, false, true)
    SetEntityHeading(active.vehicle, previewHeading(active.seat))
end

local function applyPreviewClipset(active, clipset)
    active.clipset = clipset

    if clipset then
        local full = m.CLIPSET_PREFIX .. clipset
        local freeAnimSet = GTA5.RequestAnimSet(full)
        SetPedDriveByClipsetOverride(active.ped, full)
        freeAnimSet()
    else
        ClearPedDriveByClipsetOverride(active.ped)
    end

    ClearPedTasks(active.ped)

    local camCoords = GetGameplayCamCoord()
    TaskVehicleAimAtCoord(active.ped, camCoords.x, camCoords.y, camCoords.z)
end

local function spawnPreview(request)
    local coords = previewCoords(request.model)
    local heading = previewHeading(request.seat)

    local vehicle = SEED.SpawnVehicle(request.model, coords, heading, false, true)
    layoutByModel[request.model] = GetVehicleLayoutHash(vehicle)
    SetEntityCollision(vehicle, false, false)
    SetEntityInvincible(vehicle, true)
    SetEntityVisible(vehicle, true, false)
    FreezeEntityPosition(vehicle, true)
    RollDownWindows(vehicle)

    local playerPed = PlayerPedId()
    local ped = SEED.SpawnPed(GetEntityModel(playerPed), coords, heading, false, true)
    ClonePedToTarget(playerPed, ped)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedKeepTask(ped, true)
    SetPedRelationshipGroupHash(ped, `PLAYER`)
    SetPedIntoVehicle(ped, vehicle, request.seat)
    GiveWeaponToPed(ped, PREVIEW_WEAPON, 0, false, true)
    SetCurrentPedWeapon(ped, PREVIEW_WEAPON, true)
    SetPedAmmo(ped, PREVIEW_WEAPON, 0)
    SetPedInfiniteAmmo(ped, false, PREVIEW_WEAPON)
    SetPedInfiniteAmmoClip(ped, false)

    local active = {
        model = request.model,
        seat = request.seat,
        vehicle = vehicle,
        ped = ped
    }

    applyPreviewClipset(active, request.clipset)

    return active
end

local function setPreview(model, seat, clipset)
    previewRequest = { model = model, seat = seat, clipset = clipset }

    if previewRunning then
        return
    end

    previewRunning = true

    m:ThreadNow(function()
        local active = nil

        local function destroy()
            if not active then
                return
            end

            SEED.DeleteEntity(active.ped)
            SEED.DeleteEntity(active.vehicle)
            active = nil
        end

        while previewRequest do
            local request = previewRequest

            if not active or active.model ~= request.model or active.seat ~= request.seat then
                destroy()
                active = spawnPreview(request)
            elseif active.clipset ~= request.clipset then
                applyPreviewClipset(active, request.clipset)
            end

            placePreview(active)
            Wait(0)
        end

        destroy()
        previewRunning = false
    end)
end

local currentVehicle
local currentSeat
local clipsetSearch

local listedVehicles = {}
local listedVehiclesChanged = false

local function codeSimilarity(a, b)
    local score = 0

    for i = 1, 3 do
        if a:byte(i) == b:byte(i) then
            score = score + 1
        end
    end

    return score
end

local function sortedClipsets(model, seat)
    local refs = {}
    local layout = layoutByModel[model] or 0
    local layoutSeats = m.LayoutClipsets[layout] or m.LayoutClipsets[m.LayoutAliases[layout] or 0]
    local layoutPairs = layoutSeats and layoutSeats[seat]

    if layoutPairs then
        for i = 1, #layoutPairs, 2 do
            refs[layoutPairs[i]] = (refs[layoutPairs[i]] or 0) + layoutPairs[i + 1] * 3
        end
    end

    local class = GetVehicleClassFromName(model)

    for otherModel, seats in pairs(m.Anims) do
        local clipset = seats[seat]

        if clipset and clipset ~= m.DISABLED_CLIPSET and otherModel ~= model and GetVehicleClassFromName(otherModel) == class then
            refs[clipset] = (refs[clipset] or 0) + 1
        end
    end

    local entries = {}
    local families = m.SeatFamilies[seat] or m.AllFamilies

    for i = 1, #families do
        local family = families[i]
        local codes = m.ClipsetFamilies[family]

        for j = 1, #codes do
            local code = codes[j]
            local short = ("%s@%s"):format(family, code)
            local score = 0

            for ref, weight in pairs(refs) do
                if ref == short then
                    score = score + weight * 8
                else
                    score = score + weight * codeSimilarity(code, ref:sub(-3))
                end
            end

            entries[#entries + 1] = {
                short = short,
                score = score,
                refCount = refs[short] or 0
            }
        end
    end

    table.sort(entries, function(a, b)
        if a.score ~= b.score then
            return a.score > b.score
        end

        return a.short < b.short
    end)

    return entries
end

adminMod:OnStarted(function()
    if not m.HasAsset() then
        return
    end

    local classesMenu = SEED.Classes.xMenu("admin_driveby_classes", i18n("driveby_menu_title"), i18n("driveby_menu_classes"))

    local vehiclesMenu = SEED.Classes.xMenu("admin_driveby_vehicles", i18nU("vehicles"), i18n("vehicle_list"))

    local seatsMenu = SEED.Classes.xMenu("admin_driveby_seats", i18n("seats"), i18n("driveby_menu_seats_desc"))

    local clipsetsMenu = SEED.Classes.xMenu("admin_driveby_clipsets", i18n("animations"), i18n("driveby_menu_clipsets_desc"))

    local function openVehiclesList(fromMenu, label, vehicles)
        listedVehicles = vehicles
        listedVehiclesChanged = true

        vehiclesMenu.label = label
        vehiclesMenu.description = i18n("driveby_vehicle_count", #vehicles)

        if fromMenu == vehiclesMenu then
            fromMenu = classesMenu
        end

        fromMenu:SwitchTo(vehiclesMenu)
    end

    local function addSearchButton(menu)
        menu:AddButton(i18n("search_a_vehicle")):SetIcon("magnifying-glass"):on("buttonPress", function()
            local inputBox = SEED.Classes.InputBox(i18n("search_a_vehicle"), { maxCharacters = 40 })
            if not inputBox then
                return
            end

            inputBox:on("confirmed", function(result)
                inputBox:Close()

                if type(result) ~= "string" or result == "" or not menu:IsVisible() then
                    return
                end

                local search = result:lower()
                local matches = {}
                local vehicles = adminMod.GetVehicles()

                for i = 1, #vehicles do
                    local vehicle = vehicles[i]

                    if isConfigurable(vehicle.model) and (vehicle.name:lower():find(search, 1, true) or vehicle.modelKey:lower():find(search, 1, true)) then
                        matches[#matches + 1] = vehicle

                        if #matches >= MAX_SEARCH_RESULTS then
                            break
                        end
                    end
                end

                if #matches == 0 then
                    GAME.Notification(i18n("driveby_search_no_match"))
                    return
                end

                openVehiclesList(menu, i18n("driveby_search_result", result), matches)
            end)
        end)
    end

    local function removeModels(hashes, onDone)
        if #hashes == 0 then
            GAME.Notification(i18n("driveby_nothing_to_remove"))
            return
        end

        m:EmitServerCb("admin:removeModels", function(errorCode, removed)
            if errorCode then
                GAME.Notification(("~r~%s"):format(CFG.Errors[errorCode] or CFG.Errors[0x1]))
                return
            end

            GAME.Notification(i18n("driveby_models_reset", removed))

            if onDone then
                onDone()
            end
        end, hashes)
    end

    local function renderVehicles()
        vehiclesMenu:Reset(not listedVehiclesChanged)
        listedVehiclesChanged = false

        addSearchButton(vehiclesMenu)

        vehiclesMenu:AddButton(i18n("driveby_default_anim"), i18n("driveby_reset_listed_desc", #listedVehicles))
            :SetIcon("ban")
            :on("buttonPress", function()
                local hashes = {}

                for i = 1, #listedVehicles do
                    hashes[i] = listedVehicles[i].model
                end

                removeModels(hashes, function()
                    if vehiclesMenu:IsVisible() then
                        listedVehiclesChanged = true
                        renderVehicles()
                    end
                end)
            end)

        for i = 1, #listedVehicles do
            local vehicle = listedVehicles[i]

            vehiclesMenu:AddButton(("%s (%s)"):format(vehicle.name, vehicle.modelKey)):SetIcon("car")
                :SetRightText(m.Anims[vehicle.model] and i18n("driveby_modified") or "")
                :on("buttonPress", function()
                    m:ThreadNow(function()
                        local freeModel = SEED.RequestModel(vehicle.model)

                        currentVehicle = vehicle

                        seatsMenu.label = vehicle.name
                        seatsMenu.description = vehicle.modelKey

                        vehiclesMenu:SwitchTo(seatsMenu)
                        freeModel()
                    end)
                end)
        end

        vehiclesMenu:Refresh()
    end

    vehiclesMenu:on("beforeOpening", renderVehicles)

    classesMenu:on("beforeOpening", function()
        classesMenu:Reset(true)
        addSearchButton(classesMenu)

        local vehiclesPerClass = {}
        local vehicles = adminMod.GetVehicles()

        for i = 1, #vehicles do
            local vehicle = vehicles[i]
            local class = GetVehicleClassFromName(vehicle.model)

            if not CFG.BlacklistedClass[class] then
                vehiclesPerClass[class] = vehiclesPerClass[class] or {}
                table.insert(vehiclesPerClass[class], vehicle)
            end
        end

        for class = 0, #CLASS_LABELS do
            local classVehicles = vehiclesPerClass[class]

            if classVehicles then
                table.sort(classVehicles, function(a, b)
                    return a.name < b.name
                end)

                classesMenu:AddButton(("%s (%i)"):format(CLASS_LABELS[class], #classVehicles)):SetIcon("folder"):SetRightText("➤"):on("buttonPress", function()
                    openVehiclesList(classesMenu, CLASS_LABELS[class], classVehicles)
                end)
            end
        end

        classesMenu:Refresh()
    end)

    local function saveSeat(vehicle, seat, clipset)
        m:EmitServerCb("admin:setSeatClipset", function(errorCode)
            if errorCode then
                GAME.Notification(("~r~%s"):format(CFG.Errors[errorCode] or CFG.Errors[0x1]))
                return
            end

            GAME.Notification(clipset and i18n("driveby_saved") or i18n("driveby_removed"))

            if clipsetsMenu:IsVisible() then
                clipsetsMenu:Show(false)
            end
        end, vehicle.modelKey, seat, clipset)
    end

    seatsMenu:on("beforeOpening", function(preventOpening)
        if not currentVehicle then
            preventOpening()
            return
        end

        local vehicle = currentVehicle
        seatsMenu:Reset()

        for seat = 0, GetVehicleModelNumberOfSeats(vehicle.model) - 2 do
            local stored = getSeatClipset(vehicle, seat)
            local clipset = resolveClipset(seat, stored)
            local description = stored == m.DISABLED_CLIPSET and i18n("driveby_seat_native")
                or stored and i18n("driveby_seat_custom")
                or i18n("driveby_default_anim")

            if seat == 0 then
                setPreview(vehicle.model, seat, clipset)
            end

            seatsMenu:AddButton(seatLabel(seat), description):SetIcon("armchair")
                :SetRightText(clipsetLabel(stored or clipset))
                :on("hovered", function()
                    setPreview(vehicle.model, seat, clipset)
                end)
                :on("buttonPress", function()
                    currentSeat = seat

                    clipsetsMenu.label = seatLabel(seat)
                    clipsetsMenu.description = vehicle.modelKey

                    seatsMenu:SwitchTo(clipsetsMenu)
                end)
        end

        if m.Anims[vehicle.model] then
            seatsMenu:AddButton(i18n("driveby_default_anim"), i18n("driveby_reset_vehicle_desc"))
                :SetIcon("ban")
                :on("buttonPress", function()
                    removeModels({ vehicle.model }, function()
                        if seatsMenu:IsVisible() then
                            seatsMenu:Show(false)
                        end
                    end)
                end)
        end

        seatsMenu:Refresh()
    end)

    seatsMenu:on("close", function(_, nextMenu)
        if nextMenu ~= clipsetsMenu then
            stopPreview()
            currentVehicle = nil
        end
    end)

    local function renderClipsets(vehicle, seat)
        local current = getSeatClipset(vehicle, seat)

        local default = m.DefaultClipsets[seat]

        clipsetsMenu:Reset()
        setPreview(vehicle.model, seat, resolveClipset(seat, current))

        clipsetsMenu:AddButton(i18n("default"), i18n("driveby_default_desc", clipsetLabel(default)))
            :SetRightText(current == nil and i18n("driveby_current") or "")
            :SetIcon("rotate-ccw")
            :on("hovered", function()
                setPreview(vehicle.model, seat, default)
            end)
            :on("buttonPress", function()
                if current then
                    saveSeat(vehicle, seat, nil)
                end
            end)

        clipsetsMenu:AddButton(i18n("driveby_disabled"), i18n("driveby_disabled_desc"))
            :SetRightText(current == m.DISABLED_CLIPSET and i18n("driveby_current") or "")
            :SetIcon("ban")
            :on("hovered", function()
                setPreview(vehicle.model, seat, nil)
            end)
            :on("buttonPress", function()
                if current ~= m.DISABLED_CLIPSET then
                    saveSeat(vehicle, seat, m.DISABLED_CLIPSET)
                end
            end)

        clipsetsMenu:AddButton(i18n("search"), i18n("driveby_search_desc"))
            :SetRightText(clipsetSearch or "")
            :SetIcon("magnifying-glass")
            :on("buttonPress", function()
                local inputBox = SEED.Classes.InputBox(i18n("driveby_search_clipset"), { maxCharacters = 20 })
                if not inputBox then
                    return
                end

                inputBox:on("confirmed", function(result)
                    inputBox:Close()

                    if type(result) ~= "string" or not clipsetsMenu:IsVisible() then
                        return
                    end

                    clipsetSearch = result ~= "" and result:lower() or nil
                    renderClipsets(vehicle, seat)
                end)
            end)

        local entries = sortedClipsets(vehicle.model, seat)

        for i = 1, #entries do
            local entry = entries[i]
            local clipset = entry.short
            local description = entry.refCount > 0 and i18n("driveby_used_nearby") or nil

            if not clipsetSearch or clipset:find(clipsetSearch, 1, true) then
                clipsetsMenu:AddButton(clipset, description):SetIcon("person-standing")
                    :SetRightText(clipset == current and i18n("driveby_current") or "")
                    :on("hovered", function()
                        setPreview(vehicle.model, seat, clipset)
                    end)
                    :on("buttonPress", function()
                        saveSeat(vehicle, seat, clipset)
                    end)
            end
        end

        clipsetsMenu:Refresh()
    end

    clipsetsMenu:on("beforeOpening", function(preventOpening)
        if not currentVehicle or not currentSeat then
            preventOpening()
            return
        end

        renderClipsets(currentVehicle, currentSeat)
    end)

    clipsetsMenu:on("close", function(_, nextMenu)
        currentSeat = nil
        clipsetSearch = nil

        if nextMenu ~= seatsMenu then
            stopPreview()
            currentVehicle = nil
        end
    end)

    classesMenu:on("close", function(_, nextMenu)
        if not nextMenu then
            worldEditorMod.SetWorldEditorDisplay(true)
        end
    end)

    worldEditorMod.RegisterCategoryAction("Drive-by", function()
        if not CPlayer.HasPermission("manage_driveby") then
            GAME.Notification(CFG.Errors[0x6])
            return
        end

        m.EnsureAnimsLoaded()
        worldEditorMod.SetWorldEditorDisplay(false)
        classesMenu:Show(true)
    end)
end)
