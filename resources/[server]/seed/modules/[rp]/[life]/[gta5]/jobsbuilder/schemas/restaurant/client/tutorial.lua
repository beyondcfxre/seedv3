--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("restaurant")

local guidePaths = Modules.Get("guide-paths")

local ui = Modules.Get("ui")

local CFG = s:Get("cfg")

local STEPS <const> = {
    { label = "restaurant_tutorial_take_ingredients", objective = "restaurant_tutorial_take_ingredients_objective", event = "ingredientsTaken", targets = { "fridge" }, ingredients = true },
    { label = "restaurant_tutorial_take_tray", objective = "restaurant_tutorial_take_tray_objective", event = "materialCarried", materialType = m.MaterialTypes.TRAY, targets = { "trayZone" } },
    { label = "restaurant_tutorial_put_tray", objective = "restaurant_tutorial_put_tray_objective", event = "materialPutDown", materialType = m.MaterialTypes.TRAY, targets = { "trayDropCoords" } },
    { label = "restaurant_tutorial_fill_drink", objective = "restaurant_tutorial_fill_drink_objective", event = "materialCarried", materialType = m.MaterialTypes.FILLED_CUP, targets = { "trayZone", "drinkMachineCoords" }, carryingTargets = { [m.MaterialTypes.EMPTY_CUP] = { "drinkMachineCoords" } }, waitingObjective = "restaurant_tutorial_fill_drink_wait_objective", readyObjective = "restaurant_tutorial_take_drink_objective", readyTargets = { "ready" } },
    { label = "restaurant_tutorial_drink_on_tray", objective = "restaurant_tutorial_drink_on_tray_objective", event = "trayProductAdded", materialType = m.MaterialTypes.FILLED_CUP, targets = { "tray" } },
    { label = "restaurant_tutorial_cook_steak", objective = "restaurant_tutorial_cook_steak_objective", event = "steakCooking", targets = { "fridge", "steakZone" } },
    { label = "restaurant_tutorial_make_burger", event = "materialCarried", materialType = m.MaterialTypes.BURGER, burger = true },
    { label = "restaurant_tutorial_burger_on_tray", objective = "restaurant_tutorial_burger_on_tray_objective", event = "trayProductAdded", materialType = m.MaterialTypes.BURGER, targets = { "tray" } },
    { label = "restaurant_tutorial_make_fries", objective = "restaurant_tutorial_make_fries_objective", event = "materialCarried", materialType = m.MaterialTypes.COOKED_FRIES, targets = { "fryerZone" }, waitingObjective = "restaurant_tutorial_make_fries_wait_objective", readyObjective = "restaurant_tutorial_take_fries_objective", readyTargets = { "ready" } },
    { label = "restaurant_tutorial_fries_on_tray", objective = "restaurant_tutorial_fries_on_tray_objective", event = "trayProductAdded", materialType = m.MaterialTypes.COOKED_FRIES, targets = { "tray" } },
}

local DONE_CARD_DURATION <const> = 8000
local APPROACH_DISTANCE <const> = 1.5
local REDRAW_DISTANCE <const> = 4.0
local MAX_PATH_DISTANCE <const> = 30.0
local PATH_CHECK_INTERVAL <const> = 1000
local OFFER_KVP <const> = "restaurant_tutorial_offered_at"
local OFFER_INTERVAL <const> = 7 * 24 * 60 * 60

local currentStep = nil

local tutorialSocietyId = nil

local trayCoords = nil

local bun = nil

local steakCoords = nil

local cooking = nil

local steakCooking = nil

local readyCoords = nil

local function getStepLabels()
    local labels = {}

    for i = 1, #STEPS do
        labels[i] = i18n(STEPS[i].label)
    end

    return labels
end

local SURFACE_POINTS <const> = { trayDropCoords = true, burgerCoords = true }

local function getTargetCoords(name)
    if name == "tray" then
        if trayCoords then
            return trayCoords, true
        end

        name = "trayZone"
    end

    if name == "bun" then
        return bun and bun.coords, true
    end

    if name == "steak" then
        return steakCoords, true
    end

    if name == "ready" then
        return readyCoords, true
    end

    local job = s:GetWorldNodeFromSocietyId(tutorialSocietyId)
    local coords = job and job[name]

    return coords and coords.xyz, SURFACE_POINTS[name] or false
end

local waypointSet = false

local function clearWaypoint()
    if not waypointSet then
        return
    end

    waypointSet = false

    SetWaypointOff()
end

local function getBurgerTask()
    if not bun then
        return i18n("restaurant_tutorial_make_burger_objective"), { "burgerCoords" }
    end

    local element = CFG.BurgerElements[bun.count + 1]

    if not element then
        return i18n("restaurant_tutorial_take_burger_objective"), { "bun" }
    end

    local neededMaterialType = element.neededMaterialType ~= "" and element.neededMaterialType or nil
    local carried = m.currentCarriedMaterial and m.currentCarriedMaterial._type

    if neededMaterialType and carried ~= neededMaterialType then
        if steakCooking then
            return i18n("restaurant_tutorial_cook_steak_wait_objective"), {}, steakCooking
        end

        if not steakCoords then
            return i18n("restaurant_tutorial_cook_steak_objective"), { "fridge", "steakZone" }
        end

        return i18n("restaurant_tutorial_take_steak_for_burger_objective"), { "steak" }
    end

    local label = element.item and element.item ~= "" and s.GetItemLabel(element.item, tutorialSocietyId) or element.label

    return i18n("restaurant_tutorial_add_ingredient_objective", label), { "bun" }
end

local function getIngredients()
    local ingredients = {}
    local indexes = {}

    local function add(name, amount)
        if indexes[name] then
            ingredients[indexes[name]].amount += amount
            return
        end

        ingredients[#ingredients + 1] = { name = name, amount = amount }
        indexes[name] = #ingredients
    end

    local job = s:GetWorldNodeFromSocietyId(tutorialSocietyId)
    local preset = job and s.GetPreset(job.preset)

    for _, recipe in ipairs(preset and preset.recipes or {}) do
        if recipe.recipeType == m.RecipesTypes.DRINK then
            for _, needed in ipairs(recipe.neededItems) do
                add(needed.name, needed.amount)
            end

            break
        end
    end

    add("raw_steak", 1)
    add("cs_bread", 1)

    for _, element in ipairs(CFG.BurgerElements) do
        if element.item and element.item ~= "" then
            add(element.item, 1)
        end
    end

    add("cs_fries_bag", 1)

    return ingredients
end

local function getIngredientsProgress()
    local progress = { current = 0, total = 0, items = {} }

    for _, needed in ipairs(getIngredients()) do
        local current = math.min(s.CountItem(needed.name, tutorialSocietyId), needed.amount)

        progress.current += current
        progress.total += needed.amount
        progress.items[#progress.items + 1] = { name = needed.name, label = s.GetItemLabel(needed.name, tutorialSocietyId), current = current, total = needed.amount }
    end

    return progress
end

local function getStepTask()
    local step = STEPS[currentStep]

    if step.ingredients then
        return i18n(step.objective), step.targets, getIngredientsProgress()
    end

    if cooking then
        return i18n(step.waitingObjective), {}, cooking
    end

    if readyCoords and step.readyObjective then
        return i18n(step.readyObjective), step.readyTargets
    end

    if step.burger then
        return getBurgerTask()
    end

    local carried = m.currentCarriedMaterial and m.currentCarriedMaterial._type

    return i18n(step.objective), step.carryingTargets and step.carryingTargets[carried] or step.targets
end

local markedTargets = {}

local TARGET_PROBE_HEIGHT <const> = 1.5
local TARGET_ARROW_HEIGHT <const> = 0.5
local TARGET_ARROW_MIN_HEIGHT <const> = 1.2
local SURFACE_ARROW_HEIGHT <const> = 0.3

local function showStepPath()
    local _, names = getStepTask()
    local targets = {}
    local onSurfaces = {}

    for _, name in ipairs(names) do
        local coords, onSurface = getTargetCoords(name)

        if coords then
            targets[#targets + 1] = coords
            onSurfaces[#targets] = onSurface
        end
    end

    markedTargets = {}

    for i, coords in ipairs(targets) do
        local foundTop, topZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + TARGET_PROBE_HEIGHT, false)
        local top = math.max(foundTop and topZ or coords.z, coords.z)

        markedTargets[i] = vector3(coords.x, coords.y, onSurfaces[i] and top + SURFACE_ARROW_HEIGHT or math.max(top + TARGET_ARROW_HEIGHT, coords.z + TARGET_ARROW_MIN_HEIGHT))
    end

    local playerCoords = CPlayer().Coords

    if #targets == 0 or #(playerCoords.xy - targets[#targets].xy) < REDRAW_DISTANCE then
        guidePaths.HideCurrentGuidePath()
        clearWaypoint()
        return
    end

    if #(playerCoords - targets[1]) > MAX_PATH_DISTANCE then
        guidePaths.HideCurrentGuidePath()

        if not waypointSet then
            waypointSet = true

            SetNewWaypoint(targets[1].x, targets[1].y)
        end

        return
    end

    clearWaypoint()

    local foundGround, floorZ = GetGroundZFor_3dCoord(playerCoords.x, playerCoords.y, playerCoords.z, true)

    guidePaths.RenderGuideWalk(vector3(playerCoords.x, playerCoords.y, foundGround and floorZ or playerCoords.z - 1.0), targets, APPROACH_DISTANCE, getTargetCoords("fridge"))
end

local function showMissionCard()
    local objective, _, progress = getStepTask()

    GAME.MissionText(objective, math.huge, getStepLabels(), currentStep, nil, progress)
end

local function showCurrentStep()
    showMissionCard()
    showStepPath()
end

local function onStepEvent(event, materialType)
    local step = currentStep and STEPS[currentStep]

    if not step then
        return
    end

    if step.event ~= event or step.materialType ~= materialType then
        showCurrentStep()
        return
    end

    PlaySoundFrontend(-1, "Apt_Style_Purchase", "DLC_APT_Apartment_SoundSet", false)

    cooking = nil
    readyCoords = nil

    if currentStep < #STEPS then
        currentStep += 1

        showCurrentStep()
        return
    end

    currentStep = nil

    guidePaths.HideCurrentGuidePath()
    clearWaypoint()
    GAME.MissionText(i18n("restaurant_tutorial_done"), DONE_CARD_DURATION, getStepLabels(), #STEPS + 1)
end

s:on("materialPutDown", function(materialType, coords)
    if materialType == m.MaterialTypes.TRAY then
        trayCoords = coords
    end

    if materialType == m.MaterialTypes.COOKED_STEAK then
        steakCoords = coords
    end

    onStepEvent("materialPutDown", materialType)
end)

for _, event in ipairs({ "materialCarried", "trayProductAdded" }) do
    s:on(event, function(materialType)
        if materialType == m.MaterialTypes.BURGER then
            bun = nil
        end

        if materialType == m.MaterialTypes.COOKED_STEAK then
            steakCoords = nil
        end

        onStepEvent(event, materialType)
    end)
end

s:on("cookingStarted", function(key, duration)
    if not currentStep then
        return
    end

    local now = GetGameTimer()
    local progress = { key = key, startedAt = now, endsAt = now + duration }

    if key:find("^steak:") then
        steakCooking = progress

        onStepEvent("steakCooking")
        return
    end

    if not STEPS[currentStep].waitingObjective then
        return
    end

    cooking = progress

    showCurrentStep()
end)

s:on("cookingDone", function(key, coords)
    if steakCooking and steakCooking.key == key then
        steakCooking = nil
        steakCoords = coords

        if currentStep then
            showCurrentStep()
        end

        return
    end

    if not cooking or cooking.key ~= key then
        return
    end

    cooking = nil
    readyCoords = coords

    showCurrentStep()
end)

s:on("burgerBunPlaced", function(coords, bunId)
    bun = { id = bunId, coords = coords, count = 0 }

    if currentStep then
        showCurrentStep()
    end
end)

s:on("burgerElementAdded", function(bunId, elementIndex)
    if not bun or bun.id ~= bunId then
        return
    end

    bun.count = elementIndex

    if currentStep then
        showCurrentStep()
    end
end)

local OFF_PATH_DISTANCE <const> = 3.0

local function isOffPath()
    if guidePaths.pendingGuideWalk then
        return false
    end

    local nodes = guidePaths.currentGuidePathData

    if not nodes then
        return true
    end

    local playerCoords = CPlayer().Coords.xy

    for _, node in ipairs(nodes) do
        if #(playerCoords - vector2(node[1][1], node[1][2])) < OFF_PATH_DISTANCE then
            return false
        end
    end

    return #nodes > 0
end

local function isAtTarget()
    local target = markedTargets[#markedTargets]

    return guidePaths.currentGuidePathData ~= nil and target ~= nil and #(CPlayer().Coords.xy - target.xy) < REDRAW_DISTANCE
end

local TARGET_ARROW_BOB <const> = 0.12
local TARGET_ARROW_SCALE <const> = 0.35

local function drawTargetArrows()
    local theme = SEED.GetTheme()
    local bob = math.sin(GetGameTimer() / 250) * TARGET_ARROW_BOB

    for _, coords in ipairs(markedTargets) do
        DrawMarker(rageE.MarkerType.ARROW, coords.x, coords.y, coords.z + bob, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, TARGET_ARROW_SCALE, TARGET_ARROW_SCALE, TARGET_ARROW_SCALE, theme["primary-r"], theme["primary-g"], theme["primary-b"], 220, false, false, 2, true, nil, nil, false)
    end
end

local tutorialRun = 0

local inventoryMod = Modules.Get("inventory")

local INVENTORY_EVENTS <const> = { "itemAdded", "itemRemoved", "item:amountUpdated", "cleared" }

local function watchIngredients()
    local inventory = CPlayer.GetCharacterInventory()
    local run = tutorialRun
    local onChanged

    local function unwatch()
        for _, event in ipairs(INVENTORY_EVENTS) do
            inventory:removeListener(event, onChanged)
        end

        s:removeListener("fridgeStockUpdated", onChanged)

        inventoryMod.SetWantedItems({})
    end

    onChanged = function()
        local step = currentStep and STEPS[currentStep]

        if run ~= tutorialRun or not step or not step.ingredients then
            unwatch()
            return
        end

        local progress = getIngredientsProgress()

        if progress.current < progress.total then
            local wanted = {}

            for _, item in ipairs(progress.items) do
                if item.current < item.total then
                    wanted[#wanted + 1] = item.name
                end
            end

            inventoryMod.SetWantedItems(wanted)
            showMissionCard()
            return
        end

        unwatch()
        onStepEvent("ingredientsTaken")
    end

    for _, event in ipairs(INVENTORY_EVENTS) do
        inventory:on(event, onChanged)
    end

    s:on("fridgeStockUpdated", onChanged)

    onChanged()
end

local function startTutorial(societyId)
    currentStep = 1
    tutorialSocietyId = societyId
    tutorialRun += 1
    cooking = nil
    readyCoords = nil
    bun = nil
    steakCoords = nil
    steakCooking = nil

    showCurrentStep()
    watchIngredients()

    local run = tutorialRun

    m:Thread(function()
        while currentStep and run == tutorialRun do
            if isOffPath() or isAtTarget() then
                showStepPath()
            end

            Wait(PATH_CHECK_INTERVAL)
        end
    end)

    m:Thread(function()
        while currentStep and run == tutorialRun do
            drawTargetArrows()

            Wait(0)
        end
    end)
end

local function offerTutorial(societyId)
    local now = GetCloudTimeAsInt()

    if now - GetResourceKvpInt(OFFER_KVP) < OFFER_INTERVAL then
        return
    end

    SetResourceKvpInt(OFFER_KVP, now)

    ui.Confirm({
        title = i18n("restaurant_tutorial_offer_title"),
        description = i18n("restaurant_tutorial_offer_text"),
        confirmLabel = i18n("restaurant_tutorial_offer_accept"),
        cancelLabel = i18n("restaurant_tutorial_offer_decline"),
    }, function(confirmed)
        if confirmed then
            startTutorial(societyId)
        end
    end)
end

local function stopTutorial()
    if not currentStep then
        return
    end

    currentStep = nil

    inventoryMod.SetWantedItems({})
    GAME.ClearMissionText()
    guidePaths.HideCurrentGuidePath()
    clearWaypoint()
end

SEED.On("gm:data:updated", function(target, data)
    if target ~= "society:member:inServiceUpdated" or data.characterId ~= CPlayer.GetCharacterIdentifier() then
        return
    end

    if not s:GetWorldNodeFromSocietyId(data.societyId) then
        return
    end

    if data.inService then
        offerTutorial(data.societyId)
        return
    end

    stopTutorial()
end)
