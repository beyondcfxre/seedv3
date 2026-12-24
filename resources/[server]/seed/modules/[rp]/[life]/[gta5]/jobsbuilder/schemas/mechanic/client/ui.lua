--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("mechanic")

local CFG = s:Get("cfg")

local eco = Modules.Get("economy")

local ui = Modules.Get("ui")

local inventory = Modules.Get("inventory")

local targetSelection = Modules.Get("target-selection")

local CUSTOM_PROPS = {
    "color1", "color2", "customColor1", "customColor2", "pearlescentColor", "wheelColor",
    "dashboardColor", "interiorColor", "wheels", "windowTint", "xenonColor", "neonEnabled",
    "neonColor", "tyreSmokeColor", "extras", "mods", "modLivery", "plate", "plateIndex",
}

local CAMERA_TRANSITION_SMOOTHING <const> = 0.35
local MIN_VIEW_DISTANCE <const> = 3.0

local VEHICLE_DOOR <const> = {
    FRONT_LEFT = 0,
    HOOD = 4,
}

local VEHICLE_MOD <const> = {
    SPOILER = 0,
    FRONT_BUMPER = 1,
    REAR_BUMPER = 2,
    SIDE_SKIRTS = 3,
    EXHAUST = 4,
    FRAME = 5,
    GRILLE = 6,
    HOOD = 7,
    LEFT_FENDER = 8,
    RIGHT_FENDER = 9,
    ROOF = 10,
    MULTIMEDIA = 19,
    HYDRAULICS = 21,
    PLATE_HOLDER = 25,
    VANITY_PLATES = 26,
    INTERIOR_TRIM = 27,
    ORNAMENTS = 28,
    DIALS = 30,
    SEATS = 32,
    STEERING_WHEEL = 33,
    SHIFT_LEVER = 34,
    PLAQUE = 35,
    TRUNK = 37,
    ENGINE_BAY = 39,
    LEFT_DOOR = 46,
    RIGHT_DOOR = 47,
    NEON_MOUNT = 49,
}

local VIEW_BY_CATEGORY <const> = {
    paint_wheel = "frontWheel",
    paint_dashboard = "interior",
    paint_interior = "interior",
    perf_armour = "side",
    perf_engine = "hood",
    perf_brakes = "frontWheel",
    perf_transmission = "underbody",
    perf_suspension = "underbody",
    perf_turbo = "hood",
    wheels_default = "frontWheel",
    wheels_smoke = "rearWheel",
    lights_xenon = "front",
    lights_neons = "underbody",
    extra_tint = "side",
    extra_plate = "rear",
    extra_horn = "front",
    extra_livery = "side",
    extra_biometric = "interior",
    extra_antilockpick = "interior",
}

local VIEW_BY_BODY_MOD <const> = {
    [VEHICLE_MOD.SPOILER] = "rear",
    [VEHICLE_MOD.FRONT_BUMPER] = "front",
    [VEHICLE_MOD.REAR_BUMPER] = "rear",
    [VEHICLE_MOD.SIDE_SKIRTS] = "side",
    [VEHICLE_MOD.EXHAUST] = "rear",
    [VEHICLE_MOD.FRAME] = "interior",
    [VEHICLE_MOD.GRILLE] = "front",
    [VEHICLE_MOD.HOOD] = "hood",
    [VEHICLE_MOD.LEFT_FENDER] = "side",
    [VEHICLE_MOD.RIGHT_FENDER] = "sideRight",
    [VEHICLE_MOD.ROOF] = "roof",
    [VEHICLE_MOD.MULTIMEDIA] = "interior",
    [VEHICLE_MOD.HYDRAULICS] = "underbody",
    [VEHICLE_MOD.PLATE_HOLDER] = "rear",
    [VEHICLE_MOD.VANITY_PLATES] = "rear",
    [VEHICLE_MOD.INTERIOR_TRIM] = "interior",
    [VEHICLE_MOD.ORNAMENTS] = "interior",
    [VEHICLE_MOD.DIALS] = "interior",
    [VEHICLE_MOD.SEATS] = "interior",
    [VEHICLE_MOD.STEERING_WHEEL] = "interior",
    [VEHICLE_MOD.SHIFT_LEVER] = "interior",
    [VEHICLE_MOD.PLAQUE] = "interior",
    [VEHICLE_MOD.TRUNK] = "rear",
    [VEHICLE_MOD.ENGINE_BAY] = "hood",
    [VEHICLE_MOD.LEFT_DOOR] = "side",
    [VEHICLE_MOD.RIGHT_DOOR] = "sideRight",
    [VEHICLE_MOD.NEON_MOUNT] = "underbody",
}

local isOpen = false
local isHidden = false
local mechanicCam = nil
local views = {}
local openedDoors = {}
local currentJobId = ""
local currentVehicle = 0
local currentProps = {}
local baseProps = {}
local currentPrice = 0
local currentOptions = {}
local onCloseFn = function() end

local function pct(percentage)
    return eco.SA(math.floor((currentPrice * percentage) / 100), eco.AT.MIXED)
end

local function addOption(id, preview, request, unpreview)
    currentOptions[id] = { preview = preview, request = request, unpreview = unpreview }
end

local function buildBaseProps(installedProps, ownedProps)
    local base = {}

    for i = 1, #CUSTOM_PROPS do
        local key = CUSTOM_PROPS[i]
        local installed, owned = installedProps[key], ownedProps[key]

        if type(installed) == "table" and type(owned) == "table" then
            local merged = {}

            for k, v in pairs(installed) do merged[k] = v end
            for k, v in pairs(owned) do merged[k] = v end

            base[key] = merged
        elseif owned ~= nil then
            base[key] = owned
        else
            base[key] = installed
        end
    end

    return base
end

local function restoreVehicle()
    if not isOpen then return end

    local props = {}
    for k, v in pairs(baseProps) do
        props[k] = v
    end

    props.removeAllMods = true
    props.clearCustomColor1 = true
    props.clearCustomColor2 = true

    GAME.SetEntityProperties(currentVehicle, props)
end

local function buildPaintings(installed)
    local categories = {}

    local slots = {
        { catId = "paint_color1",      label = i18n("primary_color"),     prop = "color1",          customPrice = CFG.BasicPrices["customColor1"] },
        { catId = "paint_color2",      label = i18n("layouts.words.secondary_color"),   prop = "color2",          customPrice = CFG.BasicPrices["customColor2"] },
        { catId = "paint_pearlescent", label = i18n("pearlescent_color"), prop = "pearlescentColor" },
        { catId = "paint_wheel",       label = i18n("wheels_color"),      prop = "wheelColor" },
        { catId = "paint_dashboard",   label = i18n("dashboard_color"),   prop = "dashboardColor" },
        { catId = "paint_interior",    label = i18n("interior_color"),    prop = "interiorColor" },
    }

    local function previewColor(prop, index)
        if prop == "color1" then
            m.SetVehicleColor(currentVehicle, index, true)
        elseif prop == "color2" then
            m.SetVehicleColor(currentVehicle, index, false)
        elseif prop == "pearlescentColor" then
            local _, wheelColor = GetVehicleExtraColours(currentVehicle)
            SetVehicleExtraColours(currentVehicle, index, wheelColor)
        elseif prop == "wheelColor" then
            local pearlColor = GetVehicleExtraColours(currentVehicle)
            SetVehicleExtraColours(currentVehicle, pearlColor, index)
        elseif prop == "dashboardColor" then
            SetVehicleDashboardColor(currentVehicle, index)
        elseif prop == "interiorColor" then
            SetVehicleInteriorColor(currentVehicle, index)
        end
    end

    local function decodeColor(index)
        if index > 1000 then
            index = (index - 1000) + GAME.GetVehiclesColoursNum()
        end

        return index
    end

    local function restoreColor(prop)
        local customRgb = (prop == "color1" and baseProps.customColor1)
            or (prop == "color2" and baseProps.customColor2)

        if customRgb then
            if prop == "color1" then
                SetVehicleCustomPrimaryColour(currentVehicle, customRgb[1], customRgb[2], customRgb[3])
            else
                SetVehicleCustomSecondaryColour(currentVehicle, customRgb[1], customRgb[2], customRgb[3])
            end

            return
        end

        previewColor(prop, decodeColor(baseProps[prop]))
    end

    for i = 1, #slots do
        local slot = slots[i]
        local shades = {}

        for _, colorCategory in ipairs(s.GetColorsByCategory()) do
            local group, colors = colorCategory.category, colorCategory.colors
            local shadeColors = {}

            for j = 1, #colors do
                local color = colors[j]
                local optionId = slot.prop .. ":" .. color.index

                shadeColors[#shadeColors + 1] = {
                    id = optionId,
                    label = color.label,
                    price = eco.SA(color.price, eco.AT.MIXED),
                    index = color.index,
                }

                addOption(optionId, function()
                    previewColor(slot.prop, color.index)
                end, function()
                    return { op = "paint", name = slot.prop, value = color.index }
                end, function()
                    restoreColor(slot.prop)
                end)
            end

            shades[#shades + 1] = { id = slot.catId .. "_" .. group, label = group, shadeColors = shadeColors }
        end

        if slot.customPrice then
            local optionId = "custom_" .. slot.prop
            local isPrimary = slot.prop == "color1"
            local customRgb = baseProps[isPrimary and "customColor1" or "customColor2"]

            shades[#shades + 1] = {
                id = slot.catId .. "_custom",
                label = i18n("mechanic_custom_shade"),
                custom = true,
                optionId = optionId,
                price = eco.SA(slot.customPrice, eco.AT.MIXED),
                color = customRgb and string.format("#%02x%02x%02x", customRgb[1], customRgb[2], customRgb[3]) or nil,
                shadeColors = {},
            }

            addOption(optionId, function(rgb)
                if isPrimary then
                    SetVehicleCustomPrimaryColour(currentVehicle, rgb[1], rgb[2], rgb[3])
                else
                    SetVehicleCustomSecondaryColour(currentVehicle, rgb[1], rgb[2], rgb[3])
                end
            end, function(rgb)
                return { op = "customColor", name = "custom" .. (isPrimary and "Color1" or "Color2"), value = rgb }
            end, function()
                restoreColor(slot.prop)
            end)
        end

        if slot.prop == "color1" and baseProps.customColor1 then
            installed[slot.catId] = "custom_color1"
        elseif slot.prop == "color2" and baseProps.customColor2 then
            installed[slot.catId] = "custom_color2"
        else
            installed[slot.catId] = slot.prop .. ":" .. decodeColor(baseProps[slot.prop])
        end

        categories[#categories + 1] = { id = slot.catId, label = slot.label, description = "", shades = shades }
    end

    return categories
end

local function buildPerformances(installed)
    local categories = {}

    local types = {
        { mod = 16, catId = "perf_armour",       label = i18nU("armour"),       gxt = "CMOD_ARM_" },
        { mod = 11, catId = "perf_engine",       label = i18nU("engine"),       gxt = "CMOD_ENG_", engine = true },
        { mod = 12, catId = "perf_brakes",       label = i18nU("brakes"),       gxt = "CMOD_BRA_" },
        { mod = 13, catId = "perf_transmission", label = i18nU("transmission"), gxt = "CMOD_GBX_" },
        { mod = 15, catId = "perf_suspension",   label = i18nU("suspensions"),  gxt = "CMOD_SUS_", optional = true },
    }

    for i = 1, #types do
        local perfType = types[i]
        local count = GetNumVehicleMods(currentVehicle, perfType.mod)

        if not (perfType.optional and count < 1) then
            local perfs = {}
            local installedIdx = baseProps.mods[tostring(perfType.mod)]
            local percentages = s.GetModPricePercentages(perfType.mod) or {}

            for modIndex = -1, count - 1 do
                local optionId = perfType.catId .. ":" .. modIndex
                local label = (perfType.engine and modIndex == -1) and i18n("basic_engine")
                    or SEED.GetLabelText(perfType.gxt .. (modIndex + 1), true)
                    or (perfType.label .. " " .. (modIndex + 1))

                perfs[#perfs + 1] = {
                    id = optionId,
                    label = label,
                    description = "",
                    perfLevel = modIndex + 2,
                    currentRating = modIndex + 2,
                    maxRating = count + 1,
                    price = pct(percentages[modIndex + 2] or 0),
                }

                addOption(optionId, function()
                    SetVehicleMod(currentVehicle, perfType.mod, modIndex)
                end, function()
                    return { op = "mod", name = perfType.mod, value = modIndex }
                end, function()
                    SetVehicleMod(currentVehicle, perfType.mod, installedIdx)
                end)
            end

            installed[perfType.catId] = { perfType.catId .. ":" .. installedIdx }
            categories[#categories + 1] = { id = perfType.catId, label = perfType.label, description = "", perfs = perfs }
        end
    end

    local turboOn = baseProps.mods["18"] == true
    local turboPerfs = {
        { id = "perf_turbo:off", label = SEED.GetLabelText("CMOD_TUR_0"), description = "", perfLevel = 1, currentRating = 1, maxRating = 2, price = 0 },
        { id = "perf_turbo:on",  label = SEED.GetLabelText("CMOD_TUR_1"), description = "", perfLevel = 2, currentRating = 2, maxRating = 2, price = pct((s.GetModPricePercentages(18) or {})[2] or 0) },
    }

    local unpreviewTurbo = function() ToggleVehicleMod(currentVehicle, 18, turboOn) end

    addOption("perf_turbo:off", function() ToggleVehicleMod(currentVehicle, 18, false) end,
        function() return { op = "mod", name = 18, value = false } end, unpreviewTurbo)
    addOption("perf_turbo:on", function() ToggleVehicleMod(currentVehicle, 18, true) end,
        function() return { op = "mod", name = 18, value = true } end, unpreviewTurbo)

    installed["perf_turbo"] = { turboOn and "perf_turbo:on" or "perf_turbo:off" }
    categories[#categories + 1] = { id = "perf_turbo", label = i18nU("turbo"), description = "", perfs = turboPerfs }

    return categories
end

local function buildBodies(installed)
    local categories = {}

    for _, mod in ipairs(CFG.ExtraMods or {}) do
        local modType = mod.modType

        if modType ~= 14 then
            local modCount = GetNumVehicleMods(currentVehicle, modType)

            if modCount >= 1 then
                local catId = "body_" .. modType
                local bodies = {}
                local installedIdx = baseProps.mods[tostring(modType)]

                if type(installedIdx) == "boolean" then
                    installedIdx = installedIdx and 0 or -1
                end

                for i = 1, modCount + 1 do
                    local modIndex = i - 2
                    local optionId = "mod:" .. modType .. ":" .. modIndex
                    local label

                    if modIndex == -1 then
                        label = i18nU("none")
                    else
                        local textLabel = GetModTextLabel(currentVehicle, modType, modIndex)
                        label = textLabel and GetLabelText(textLabel) or (mod.label .. " " .. i)
                    end

                    bodies[#bodies + 1] = {
                        id = optionId,
                        label = label,
                        description = "",
                        price = pct(mod
                            .pricePercentage)
                    }

                    addOption(optionId, function()
                        SetVehicleMod(currentVehicle, modType, modIndex)
                    end, function()
                        return { op = "mod", name = modType, value = modIndex }
                    end, function()
                        SetVehicleMod(currentVehicle, modType, installedIdx)
                    end)
                end

                installed[catId] = { "mod:" .. modType .. ":" .. installedIdx }

                categories[#categories + 1] = { id = catId, label = mod.label, description = "", bodies = bodies }
            end
        end
    end

    return categories
end

local function buildWheels(installed)
    local categories = {}
    local installedWheelType = baseProps.wheels
    local installedWheelIdx = baseProps.mods["23"]

    local function unpreviewWheels()
        SetVehicleWheelType(currentVehicle, installedWheelType)

        if installedWheelIdx == -1 then
            RemoveVehicleMod(currentVehicle, 23)
        else
            SetVehicleMod(currentVehicle, 23, installedWheelIdx)
        end
    end

    addOption("wheels_default_opt", function()
        SetVehicleWheelType(currentVehicle, 0)
        RemoveVehicleMod(currentVehicle, 23)
    end, function()
        return { op = "setDefaultWheels" }
    end, unpreviewWheels)

    if installedWheelIdx == -1 then
        installed["wheels_default"] = { "wheels_default_opt" }
    end

    categories[#categories + 1] = {
        id = "wheels_default",
        label = i18n("original_wheels"),
        description = i18n("original_wheels_desc"),
        upgrades = { { id = "wheels_default_opt", label = i18n("original_wheels"), description = "", price = 0 } },
    }

    for _, wheelData in ipairs(CFG.Wheels or {}) do
        local wheelType = wheelData.wheelType
        local catId = "wheels_type_" .. wheelType
        local upgrades = {}

        SetVehicleWheelType(currentVehicle, wheelType)
        local wheelsCount = GetNumVehicleMods(currentVehicle, 23)

        for i = 1, wheelsCount do
            local wheelIndex = i - 1
            local optionId = "wheels:" .. wheelType .. ":" .. wheelIndex

            upgrades[#upgrades + 1] = {
                id = optionId,
                label = i18nU("wheel") .. " " .. i,
                description = "",
                price = pct(
                    wheelData.pricePercentage)
            }

            addOption(optionId, function()
                SetVehicleWheelType(currentVehicle, wheelType)
                SetVehicleMod(currentVehicle, 23, wheelIndex)
            end, function()
                return { op = "wheels", value = { wheelType = wheelType, wheelIndex = wheelIndex } }
            end, unpreviewWheels)

            if installedWheelType == wheelType and installedWheelIdx == wheelIndex then
                installed[catId] = { optionId }
            end
        end

        if #upgrades > 0 then
            categories[#categories + 1] = { id = catId, label = wheelData.label, description = "", upgrades = upgrades }
        end
    end

    unpreviewWheels()

    local smokeOn = baseProps.mods["20"] == true
    local smokeRgb = baseProps.tyreSmokeColor

    addOption("wheels_smoke_opt", function(rgb)
        ToggleVehicleMod(currentVehicle, 20, true)
        SetVehicleTyreSmokeColor(currentVehicle, rgb[1], rgb[2], rgb[3])
    end, function(rgb)
        return { op = "tyreSmokeColor", value = rgb }
    end, function()
        ToggleVehicleMod(currentVehicle, 20, smokeOn)
        SetVehicleTyreSmokeColor(currentVehicle, smokeRgb[1], smokeRgb[2], smokeRgb[3])
    end)

    categories[#categories + 1] = {
        id = "wheels_smoke",
        label = i18n("tyre_smoke_color"),
        description = "",
        upgrades = { { id = "wheels_smoke_opt", label = i18n("tyre_smoke_color"), description = "", price = eco.SA(CFG.BasicPrices["tyreSmokeColor"], eco.AT.MIXED), input = "color", color = smokeOn and string.format("#%02x%02x%02x", smokeRgb[1], smokeRgb[2], smokeRgb[3]) or nil } },
    }

    return categories
end

local function buildLights(installed)
    local categories = {}

    local xenonOn = baseProps.mods["22"] == true
    local xenonColor = math.max(baseProps.xenonColor, 0)
    local neonsOn = baseProps.neonEnabled["0"] == true
    local neonColor = baseProps.neonColor

    local function unpreviewNeons()
        m.SetNeonsStatus(currentVehicle, neonsOn)
        SetVehicleNeonLightsColour(currentVehicle, neonColor[1], neonColor[2], neonColor[3])
    end

    local function unpreviewXenon()
        ToggleVehicleMod(currentVehicle, 22, xenonOn)
        SetVehicleXenonLightsColor(currentVehicle, xenonColor)
    end

    local xenonLights = { { id = "xenon_none", label = i18nU("none"), description = "", price = 0 } }

    addOption("xenon_none", function()
        ToggleVehicleMod(currentVehicle, 22, false)
    end, function()
        return { op = "removeXenon" }
    end, unpreviewXenon)

    for i = 1, #CFG.XenonColors do
        local color = CFG.XenonColors[i]
        local xenonIndex = i - 1
        local optionId = "xenon:" .. xenonIndex

        xenonLights[#xenonLights + 1] = {
            id = optionId,
            label = color.label,
            description = "",
            price = eco.SA(
                color.price, eco.AT.MIXED)
        }

        addOption(optionId, function()
            ToggleVehicleMod(currentVehicle, 22, true)
            SetVehicleXenonLightsColor(currentVehicle, xenonIndex)
        end, function()
            return { op = "xenonColor", value = xenonIndex }
        end, unpreviewXenon)
    end

    if xenonOn then
        installed["lights_xenon"] = { "xenon:" .. xenonColor }
    else
        installed["lights_xenon"] = { "xenon_none" }
    end

    categories[#categories + 1] = {
        id = "lights_xenon",
        label = i18n("xenon_color"),
        description = "",
        lights =
            xenonLights
    }

    local neonLights = { { id = "neon_none", label = i18nU("none"), description = "", price = eco.SA(CFG.NeonsRemovalPrice, eco.AT.MIXED) } }

    addOption("neon_none", function()
        m.SetNeonsStatus(currentVehicle, false)
    end, function()
        return { op = "removeNeons" }
    end, unpreviewNeons)

    for i = 1, #CFG.Neons do
        local neon = CFG.Neons[i]
        local optionId = "neon:" .. i

        neonLights[#neonLights + 1] = {
            id = optionId,
            label = neon.label,
            description = "",
            price = eco.SA(neon.price,
                eco.AT.MIXED)
        }

        addOption(optionId, function()
            m.SetNeonsStatus(currentVehicle, true)
            SetVehicleNeonLightsColour(currentVehicle, neon.r, neon.g, neon.b)
        end, function()
            return { op = "neonColor", value = i }
        end, unpreviewNeons)
    end

    if not neonsOn then
        installed["lights_neons"] = { "neon_none" }
    else
        for i = 1, #CFG.Neons do
            local neon = CFG.Neons[i]
            if neonColor[1] == neon.r and neonColor[2] == neon.g and neonColor[3] == neon.b then
                installed["lights_neons"] = { "neon:" .. i }
                break
            end
        end
    end

    categories[#categories + 1] = { id = "lights_neons", label = i18nU("neons"), description = "", lights = neonLights }

    return categories
end

local function buildExtras(installed)
    local categories = {}

    local tintUpgrades = {}
    local installedTint = math.max(baseProps.windowTint, 0)

    for i = 1, #CFG.WindowTints do
        local tint = CFG.WindowTints[i]
        local tintIndex = i - 1
        local optionId = "tint:" .. tintIndex

        tintUpgrades[#tintUpgrades + 1] = {
            id = optionId,
            label = tint.label,
            description = "",
            price = eco.SA(
                tint.price, eco.AT.MIXED)
        }

        addOption(optionId, function()
            SetVehicleWindowTint(currentVehicle, tintIndex)
        end, function()
            return { op = "windowTint", value = tintIndex }
        end, function()
            SetVehicleWindowTint(currentVehicle, installedTint)
        end)
    end

    installed["extra_tint"] = { "tint:" .. installedTint }
    categories[#categories + 1] = {
        id = "extra_tint",
        label = i18n("windows_tint"),
        description = "",
        extraUpgrades =
            tintUpgrades
    }

    local installedPlate = baseProps.plate
    local installedPlateIdx = baseProps.plateIndex
    local originalPlate = currentProps.originalPlate

    local plateUpgrades = {}

    if originalPlate then
        plateUpgrades[1] = { id = "plate_none", label = i18nU("none_f"), description = "", price = 0, exclusiveGroup = "plate" }

        addOption("plate_none", function()
            SetVehicleNumberPlateTextIndex(currentVehicle, 0)
            SetVehicleNumberPlateText(currentVehicle, originalPlate)
        end, function()
            return { op = "removePlate" }
        end, function()
            SetVehicleNumberPlateTextIndex(currentVehicle, installedPlateIdx)
            SetVehicleNumberPlateText(currentVehicle, installedPlate)
        end)
    end

    for i = 1, #s.PlatesNames do
        local plateIndex = i - 1
        local optionId = "plateidx:" .. plateIndex

        plateUpgrades[#plateUpgrades + 1] = {
            id = optionId,
            label = s.PlatesNames[i],
            description = "",
            price = eco
                .SA(CFG.BasicPrices["plateIndex"], eco.AT.MIXED)
        }

        addOption(optionId, function()
            SetVehicleNumberPlateTextIndex(currentVehicle, plateIndex)
        end, function()
            return { op = "plateIndex", value = plateIndex }
        end, function()
            SetVehicleNumberPlateTextIndex(currentVehicle, installedPlateIdx)
        end)
    end

    local installedPlateOptions = { "plateidx:" .. installedPlateIdx }

    if CFG.EnableCustomPlateText then
        plateUpgrades[#plateUpgrades + 1] = {
            id = "plate_text",
            label = i18nU("veh_plate"),
            description = installedPlate,
            price = eco.SA(CFG.BasicPrices["plate"], eco.AT.MIXED),
            input = "text",
            exclusiveGroup = "plate",
        }

        addOption("plate_text", function(text)
            if not text then return end

            SetVehicleNumberPlateText(currentVehicle, text)
        end, function(text)
            return { op = "plate", value = text }
        end, function()
            SetVehicleNumberPlateText(currentVehicle, installedPlate)
        end)

        if originalPlate then
            installedPlateOptions[#installedPlateOptions + 1] = "plate_text"
        end
    end

    installed["extra_plate"] = installedPlateOptions

    categories[#categories + 1] = {
        id = "extra_plate",
        label = i18nU("veh_plate"),
        description = "",
        extraUpgrades =
            plateUpgrades
    }

    local hornCount = GetNumVehicleMods(currentVehicle, 14)
    local hornMod = s.GetExtraMod(14)
    if hornCount >= 1 and hornMod then
        local hornUpgrades = {}
        local installedIdx = baseProps.mods["14"]

        for i = 1, hornCount + 1 do
            local modIndex = i - 2
            local optionId = "mod:14:" .. modIndex
            local label = modIndex == -1 and i18nU("none") or
                (s.HornNames[modIndex + 1] or (i18nU("extra") .. " " .. i))

            hornUpgrades[#hornUpgrades + 1] = {
                id = optionId,
                label = label,
                description = "",
                price = pct(hornMod.pricePercentage)
            }

            addOption(optionId, function()
                SetVehicleMod(currentVehicle, 14, modIndex)
                StartVehicleHorn(currentVehicle, 1000, `HELDDOWN`, false)
            end, function()
                return { op = "mod", name = 14, value = modIndex }
            end, function()
                StartVehicleHorn(currentVehicle, 1, `HELDDOWN`, false)
                SetVehicleMod(currentVehicle, 14, installedIdx)
            end)
        end

        installed["extra_horn"] = { "mod:14:" .. installedIdx }

        categories[#categories + 1] = {
            id = "extra_horn",
            label = i18n("veh_mod_14"),
            description = "",
            extraUpgrades =
                hornUpgrades
        }
    end

    local liveryUpgrades = { { id = "livery_none", label = i18nU("none"), description = "", price = 0 } }

    local installedLivery = baseProps.mods["48"]

    local function unpreviewLivery()
        if installedLivery == -1 then
            RemoveVehicleMod(currentVehicle, 48)
            SetVehicleLivery(currentVehicle, 0)
        else
            SetVehicleMod(currentVehicle, 48, installedLivery)
            SetVehicleLivery(currentVehicle, baseProps.modLivery)
        end
    end

    addOption("livery_none", function()
        RemoveVehicleMod(currentVehicle, 48)
        SetVehicleLivery(currentVehicle, 0)
    end, function()
        return { op = "removeLivery" }
    end, unpreviewLivery)

    local liveries = GAME.GetVehicleLiveries(currentVehicle)

    for _, livery in ipairs(liveries) do
        local liveryIndex = livery.index
        local optionId = "livery:" .. liveryIndex
        local label = livery.label or (i18nU("livery") .. " #" .. liveryIndex)

        liveryUpgrades[#liveryUpgrades + 1] = {
            id = optionId,
            label = label,
            description = "",
            price = eco.SA(
                CFG.BasicPrices["modLivery"], eco.AT.MIXED)
        }

        addOption(optionId, function()
            SetVehicleMod(currentVehicle, 48, liveryIndex)
            SetVehicleLivery(currentVehicle, liveryIndex)
        end, function()
            return { op = "modLivery", value = liveryIndex }
        end, unpreviewLivery)

        if installedLivery == liveryIndex then
            installed["extra_livery"] = { optionId }
        end
    end

    if installed["extra_livery"] == nil then
        installed["extra_livery"] = { "livery_none" }
    end

    categories[#categories + 1] = {
        id = "extra_livery",
        label = i18n("liveries"),
        description = "",
        extraUpgrades =
            liveryUpgrades
    }

    addOption("biometric", nil, function()
        return { op = "buyBiometricLock" }
    end)

    if currentProps.biometricLock then
        installed["extra_biometric"] = { "biometric" }
    end

    categories[#categories + 1] = {
        id = "extra_biometric",
        label = i18n("mechanic_biometric_lock"),
        description = i18n("biometric_lock_desc"),
        extraUpgrades = { { id = "biometric", label = i18n("mechanic_biometric_lock"), description = i18n("biometric_lock_desc"), price = eco.SA(CFG.BiometricLockPrice, eco.AT.MIXED) } },
    }

    local extrasUpgrades = {}
    local installedExtras = {}
    for extraId = 0, 12 do
        if DoesExtraExist(currentVehicle, extraId) then
            local optionId = "extra:" .. extraId
            local isOn = baseProps.extras[tostring(extraId)] == true
            local target = not isOn

            extrasUpgrades[#extrasUpgrades + 1] = {
                id = optionId,
                label = i18nU("extra") .. " " .. extraId,
                description =
                "",
                price = eco.SA(CFG.ExtraPrice, eco.AT.MIXED),
                multi = true
            }

            addOption(optionId, function()
                SetVehicleExtra(currentVehicle, extraId, not target)
            end, function()
                return { op = "updateExtra", extraId = extraId, enable = target }
            end, function()
                SetVehicleExtra(currentVehicle, extraId, target)
            end)

            if isOn then
                installedExtras[#installedExtras + 1] = optionId
            end
        end
    end

    if #extrasUpgrades > 0 then
        if #installedExtras > 0 then
            installed["extra_extras"] = installedExtras
        end

        categories[#categories + 1] = {
            id = "extra_extras",
            label = i18nU("extras"),
            description = "",
            extraUpgrades =
                extrasUpgrades
        }
    end

    local antiUpgrades = {}
    local currentLevel = Entity(currentVehicle).state.antiLockpickLevel or 0

    for level = 1, s.GetAntiLockpickUpgradeCount() do
        local upgrade = CFG.AntiLockpickUpgrades[level]
        local optionId = "antilockpick:" .. level

        antiUpgrades[#antiUpgrades + 1] = {
            id = optionId,
            label = upgrade.label,
            description = "",
            price = eco.SA(
                s.GetAntiLockpickPrice(upgrade, currentPrice), eco.AT.MIXED)
        }

        addOption(optionId, nil, function()
            return { op = "installAntiLockpick", level = level }
        end)

        if currentLevel == level then
            installed["extra_antilockpick"] = { optionId }
        end
    end

    categories[#categories + 1] = {
        id = "extra_antilockpick",
        label = i18n("anti_lockpicking"),
        description = "",
        extraUpgrades =
            antiUpgrades
    }

    return categories
end

local function buildViews(vehicle)
    local min, max = GetModelDimensions(GetEntityModel(vehicle))
    local size = max - min

    local lowZ = min.z + size.z * 0.25
    local centerZ = min.z + size.z * 0.5
    local upperZ = min.z + size.z * 0.6

    local endDistance = size.y * 0.5 + size.x
    local wheelDistance= size.y * 0.75

    local vehicleViews = {
        overview = { heading = 35.0, pitch = 10.0, zOffset = centerZ, distance = #size },
        front = { heading = 15.0, pitch = 6.0, zOffset = centerZ, distance = endDistance },
        rear = { heading = 165.0, pitch = 6.0, zOffset = centerZ, distance = endDistance },
        side = { heading = 90.0, pitch = 4.0, zOffset = centerZ, distance = size.y },
        sideRight = { heading = -90.0, pitch = 4.0, zOffset = centerZ, distance = size.y },
        frontWheel = { heading = 60.0, pitch = 6.0, zOffset = lowZ, distance = wheelDistance },
        rearWheel = { heading = 120.0, pitch = 6.0, zOffset = lowZ, distance = wheelDistance },
        underbody = { heading = 65.0, pitch = 3.0, zOffset = lowZ, distance = size.y * 0.9 },
        roof = { heading = 60.0, pitch = 45.0, zOffset = max.z, distance = size.y * 0.8 },
        hood = { heading = 10.0, pitch = 40.0, zOffset = upperZ, distance = endDistance, doors = { VEHICLE_DOOR.HOOD } },
        interior = { heading = 90.0, pitch = 30.0, zOffset = upperZ, distance = size.x * 1.7, doors = { VEHICLE_DOOR.FRONT_LEFT } },
    }

    for _, view in pairs(vehicleViews) do
        view.distance = math.max(view.distance, MIN_VIEW_DISTANCE)
        view.doors = view.doors or {}
    end

    return vehicleViews
end

local function getBodyModType(categoryId)
    return tonumber(categoryId:match("^body_(%d+)$"))
end

local function getCategoryView(categoryId)
    if not categoryId then
        return views.overview
    end

    local bodyModType <const> = getBodyModType(categoryId)
    if bodyModType then
        return views[VIEW_BY_BODY_MOD[bodyModType] or "side"]
    end

    if categoryId:find("^wheels_type_") then
        return views.frontWheel
    end

    return views[VIEW_BY_CATEGORY[categoryId] or "overview"]
end

local function getCategoryDoors(categoryId, view)
    local doors <const> = {}

    for _, door in ipairs(view.doors) do
        doors[door] = true
    end

    local bodyModType <const> = categoryId and getBodyModType(categoryId)
    local bodyModDoors <const> = bodyModType and s.GetExtraMod(bodyModType)?.doorsToOpen or {}

    for _, door in ipairs(bodyModDoors) do
        doors[door] = true
    end

    return doors
end

local function setOpenDoors(doors)
    for door in pairs(openedDoors) do
        if not doors[door] then
            SetVehicleDoorShut(currentVehicle, door, false)
            openedDoors[door] = nil
        end
    end

    for door in pairs(doors) do
        if not openedDoors[door] and GetIsDoorValid(currentVehicle, door) then
            SetVehicleDoorOpen(currentVehicle, door, false, false)
            openedDoors[door] = true
        end
    end
end

local function showCategoryView(categoryId)
    if not mechanicCam then
        return
    end

    local view <const> = getCategoryView(categoryId)

    setOpenDoors(getCategoryDoors(categoryId, view))
    GAME.SetRotatingEntityCameraTarget(nil, view.zOffset, view.distance, view.heading, CAMERA_TRANSITION_SMOOTHING, view.pitch)
end

local function closeUI()
    if not isOpen then return end

    restoreVehicle()
    setOpenDoors({})

    if mechanicCam then
        GAME.DestroyCam(mechanicCam)
        mechanicCam = nil
    end

    FreezeEntityPosition(currentVehicle, false)
    SetVehicleLights(currentVehicle, 0)

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "jobMechanics", data = { visible = false } })
    ui.vueUi:Unfocus()

    inventory.SetInventoryOpenable(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    onCloseFn()
    isOpen = false
    isHidden = false
end

local function createMechanicCam()
    local overview <const> = views.overview

    return GAME.CreateRotatingEntityCamera(currentVehicle, {
        zOffset = overview.zOffset,
        distFromEntity = overview.distance,
        headingOffset = overview.heading,
        pitch = overview.pitch,
        enablePitch = true,
    })
end

function m.OpenMechanicUI(jobId, vehicle, props, monetaryValue, onClose)
    local installedProps = GAME.GetEntityProperties(vehicle)

    if not GetIsVehiclePrimaryColourCustom(vehicle) then
        installedProps.customColor1 = nil
    end

    if not GetIsVehicleSecondaryColourCustom(vehicle) then
        installedProps.customColor2 = nil
    end

    currentJobId = jobId
    currentVehicle = vehicle
    currentProps = props
    baseProps = buildBaseProps(installedProps, props)
    currentPrice = monetaryValue
    currentOptions = {}
    onCloseFn = onClose
    isOpen = true

    inventory.SetInventoryOpenable(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)
    FreezeEntityPosition(vehicle, true)
    SetVehicleLights(vehicle, 2)

    views = buildViews(vehicle)
    openedDoors = {}

    mechanicCam = createMechanicCam()

    m:ThreadNow(function()
        while isOpen do
            if not isHidden then
                DisableAllControlActions(0)
                DisableAllControlActions(1)
                DisableAllControlActions(2)
                GAME.DisableAllAddonControlActions()
                EnableControlAction(0, 249, true)
            end

            Wait(0)
        end
    end)

    local upgrades = {
        paintings = {},
        performances = {},
        vehicleBodies = {},
        wheelsAndTires = {},
        lights = {},
        extraUpgrades = {},
    }

    local model = GetEntityModel(currentVehicle)
    local identifier <const> = Entity(currentVehicle).state.identifier

    ui.vueUi:SendMessage({
        action = "jobMechanics_init",
        mechanicsShop = {
            paintingCategories = buildPaintings(upgrades.paintings),
            performanceCategories = buildPerformances(upgrades.performances),
            vehicleBodyCategories = buildBodies(upgrades.vehicleBodies),
            wheelsAndTiresCategories = buildWheels(upgrades.wheelsAndTires),
            lightsCategories = buildLights(upgrades.lights),
            extraUpgradesCategories = buildExtras(upgrades.extraUpgrades),
        },
        currentVehicle = {
            vehicleId = identifier and tostring(identifier) or nil,
            vehicleLabel = GetLabelText(GetDisplayNameFromVehicleModel(model)),
            vehicleCategoryLabel = SEED.GetLabelText("VEH_CLASS_" .. GetVehicleClass(currentVehicle)),
            currentUpgrades = upgrades,
        },
    })

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "jobMechanics", data = { visible = true } })
    ui.vueUi:Focus(true, true)
end

local CUSTOMER_PICK_DISTANCE <const> = 10.0

local function hideUI()
    isHidden = true

    setOpenDoors({})
    GAME.DestroyCam(mechanicCam)
    mechanicCam = nil

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "jobMechanics", data = { visible = false } })
    ui.vueUi:Unfocus()
end

local function showUI()
    isHidden = false
    mechanicCam = createMechanicCam()

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "jobMechanics", data = { visible = true } })
    ui.vueUi:Focus(true, true)
end

local function pickCustomer()
    local picked = promise.new()

    targetSelection.StartSelection(false, true, function(_, serverId)
        picked:resolve(serverId)
    end, function()
        picked:resolve(false)
    end, nil, CUSTOMER_PICK_DISTANCE)

    return Citizen.Await(picked) or nil
end

local UiReceivers = {
    ["jobMechanics_hideUI"] = function(_, cb)
        closeUI()
        cb({})
    end,

    ["jobMechanics_showCategoryView"] = function(data, cb)
        showCategoryView(data.categoryId)
        cb({})
    end,

    ["jobMechanics_previewOption"] = function(data, cb)
        local option = currentOptions[data.optionId]
        if option and option.preview then
            option.preview(data.value)
        end

        cb({})
    end,

    ["jobMechanics_unpreviewOption"] = function(data, cb)
        local option = currentOptions[data.optionId]
        if option and option.unpreview then
            option.unpreview()
        end

        cb({})
    end,

    ["jobMechanics_clearPreview"] = function(_, cb)
        restoreVehicle()
        cb({})
    end,

    ["jobMechanics_restoreCart"] = function(data, cb)
        if not isOpen then
            cb({})
            return
        end

        local items = data.items or {}
        local ids = {}

        for i = 1, #items do
            local option = currentOptions[items[i].id]
            if option and (not option.preview or pcall(option.preview, items[i].value)) then
                ids[#ids + 1] = items[i].id
            end
        end

        cb({ ids = ids })
    end,

    ["jobMechanics_confirmCart"] = function(data, cb)
        local items = data.items or {}
        local list = {}
        for i = 1, #items do
            local option = currentOptions[items[i].id]
            if option and option.request then
                local descriptor = option.request(items[i].value)
                if descriptor then
                    list[#list + 1] = descriptor
                end
            end
        end

        local applied = true
        local customerServerId = nil

        if #list > 0 then
            if data.billedTotal > 0 then
                hideUI()

                customerServerId = pickCustomer()
                if not customerServerId then
                    showUI()
                    cb({ applied = false })
                    return
                end
            end

            local p = promise.new()
            m:TriggerServerCallback("mechanic:applyCart", function(err)
                if err then
                    applied = false
                end

                if type(err) == "string" then
                    GAME.Notification(i18n(err))
                end

                p:resolve()
            end, currentJobId, list, customerServerId, data.marginPercent, data.discountPercent)

            Citizen.Await(p)
        end

        closeUI()
        cb({ applied = applied })
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
