--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()
local Fuel = m.Fuel

local target = Modules.Get('target')
local entityStreamer = Modules.Get('entity-streamer')
local weaponsMod = Modules.Get('weapons')

local eco = Modules.Get('economy')

local PETROL_CAN <const> = 'weapon_petrolcan'

local SCAN_MS <const> = 3000
local SCAN_RANGE <const> = 150.0
local FORGET_RANGE <const> = 220.0
local DISABLED_RADIUS <const> = 25.0

local PUMP_HINT_DISTANCE <const> = 4.0
local PROP_REACH <const> = 1.6
local PROP_HINT_DISTANCE <const> = 3.5
local PROP_PROMPT_LIFT <const> = vec3(0.0, 0.0, 0.35)
local BATTERY_PROMPT_LOWER <const> = 0.25

local PICKUP_DICT <const> = 'pickup_object'
local PICKUP_ANIM <const> = 'pickup_low'
local PICKUP_MS <const> = 800

local pumps = {}

local stations = {}

local pumpModels = {}

local buying = false

function m.FindPump(coords)
    return pumps[Fuel.PumpKey(coords)]
end

local geometryByModel = nil

local function signed(hash)
    return hash > 0x7FFFFFFF and hash - 0x100000000 or hash
end

local function modelHash(model)
    return signed(type(model) == 'string' and GetHashKey(model) or model)
end

local function settingsGeometry(entry)
    local default <const> = CFG.PumpGeometry.Default
    local geometry = { sides = entry.sides, nozzle = entry.nozzle, screen = entry.screen, facing = entry.facing }

    if entry.displayWidth or entry.displayHeight then
        geometry.display = { width = entry.displayWidth or CFG.PumpDisplay.width, height = entry.displayHeight or CFG.PumpDisplay.height }
    end

    if entry.can then
        geometry.can = vec4(entry.can.x, entry.can.y, entry.can.z, entry.canHeading or default.can.w)
    end

    if entry.battery then
        geometry.battery = vec4(entry.battery.x, entry.battery.y, entry.battery.z, entry.batteryHeading or default.battery.w)
    end

    for _, side in ipairs(entry.otherSides or {}) do
        geometry['nozzle' .. side.side] = side.nozzle
        geometry['screen' .. side.side] = side.screen
        geometry['facing' .. side.side] = side.facing
    end

    return geometry
end

local function geometryField(pump, name)
    if not geometryByModel then
        geometryByModel = {}

        for _, entry in ipairs(CFG.PumpGeometries or {}) do
            if entry.model then
                geometryByModel[modelHash(entry.model)] = settingsGeometry(entry)
            end
        end
    end

    local own <const> = geometryByModel[signed(GetEntityModel(pump.entity))]

    if own and own[name] ~= nil then
        return own[name]
    end

    return CFG.PumpGeometry.Default[name]
end

local function sideOffset(pump, name, side)
    if side ~= 1 then
        local own <const> = geometryField(pump, name .. side)

        if own then
            return own.x, own.y, own.z
        end
    end

    local offset <const> = geometryField(pump, name)

    if side == 1 then
        return offset.x, offset.y, offset.z
    end

    return -offset.x, -offset.y, offset.z
end

local function worldPoint(pump, name, side)
    local x <const>, y <const>, z <const> = sideOffset(pump, name, side)

    return GetOffsetFromEntityInWorldCoords(pump.entity, x, y, z)
end

local function facingOf(pump, side)
    local degrees = geometryField(pump, 'facing')

    if side ~= 1 then
        local own <const> = geometryField(pump, 'facing' .. side)

        degrees = own or degrees + 180.0
    end

    local heading <const> = math.rad(GetEntityHeading(pump.entity) + degrees)

    return vec2(-math.sin(heading), math.cos(heading))
end

function m.GetPumpHoseAnchor(pump, side)
    return worldPoint(pump, 'nozzle', side)
end

function m.GetPumpScreen(pump, side)
    return worldPoint(pump, 'screen', side), facingOf(pump, side), geometryField(pump, 'display') or CFG.PumpDisplay
end

function m.GetNearestPump(coords)
    local nearest, nearestDistance = nil, 10.0

    for _, pump in pairs(pumps) do
        local distance <const> = #(pump.coords - coords)

        if distance < nearestDistance then
            nearest, nearestDistance = pump, distance
        end
    end

    return nearest
end

function m.IsSlotInUse(coords, side)
    local key <const> = Fuel.SlotKey(coords, side)
    local own <const> = m.GetFuelSession()

    return (own ~= nil and Fuel.SlotKey(own.pump, own.side) == key) or m.IsSlotHosed(key)
end

local stationPumps = {}

function m.SetStation(node, station)
    stations[node] = station
    stationPumps[node] = nil

    if not station then
        return
    end

    local added = { models = {}, places = {} }

    for _, pump in ipairs(node.pumps) do
        added.models[modelHash(pump.model)] = true
        added.places[#added.places + 1] = pump.coords.xyz
    end

    stationPumps[node] = added
end

function m.GetStations()
    return stations
end

local function isNearAStation(coords)
    for _, station in pairs(stations) do
        if #(coords - station) <= SCAN_RANGE then
            return true
        end
    end

    for _, pump in ipairs(CFG.SpawnedPumps or {}) do
        if #(coords - vec3(pump.coords.x, pump.coords.y, pump.coords.z)) <= SCAN_RANGE then
            return true
        end
    end

    for _, added in pairs(stationPumps) do
        for _, place in ipairs(added.places) do
            if #(coords - place) <= SCAN_RANGE then
                return true
            end
        end
    end

    return false
end

local function isDisabled(coords)
    for _, station in ipairs(CFG.DisabledGasStations or {}) do
        if #(coords - station) < DISABLED_RADIUS then
            return true
        end
    end

    return false
end

m.IsOutOfService = isDisabled

local function literPrice()
    return eco.SA(CFG.LiterPrice, eco.AT.LIFE_COSTS)
end

local function money(amount)
    return SEED.LocalizeCurrency(amount, 'cash', true)
end

local function heldCan()
    local active <const> = weaponsMod.activeWeapon

    if active and active.name == PETROL_CAN and active.item and active.item.extra and active.item.extra.litters then
        return active
    end
end

local function isOnSide(pump, side)
    local facing <const> = facingOf(pump, side)
    local offset <const> = CPlayer().Coords - pump.coords

    return offset.x * facing.x + offset.y * facing.y > 0.0
end

local function sideState(pump, side)
    local own <const> = m.GetFuelSession()

    if own then
        if own.side == side and Fuel.PumpKey(own.pump) == pump.key then
            return i18n('fuel_return'), m.ReturnNozzle
        end

        return nil
    end

    if not CPlayer().OnFoot or not isOnSide(pump, side) then
        return nil
    end

    local active <const> = heldCan()
    local reason = (isDisabled(pump.coords) and 'fuel_out_of_service') or (m.IsSlotInUse(pump.coords, side) and 'fuel_blocked_busy') or nil

    if active then
        local missing <const> = math.max(0, CFG.FuelCanLitters - (active.item.extra.litters or 0))

        reason = reason or (missing < 0.5 and 'fuel_can_full') or nil

        if reason then
            return i18n(reason), function()
                GAME.Notification(i18n(reason))
            end
        end

        return i18n('fuel_fill_can', ('%d'):format(missing), money(Fuel.Cost(missing, literPrice()))), function()
            m.FillCan(pump, side)
        end
    end

    if reason then
        return i18n(reason), function()
            GAME.Notification(i18n(reason))
        end
    end

    return i18n('fuel_take', money(literPrice())), function()
        m.TakeNozzle(pump, side)
    end
end

local function makeSidePrompt(pump, side)
    local x <const>, y <const>, z <const> = sideOffset(pump, 'nozzle', side)
    local prompt

    prompt = GAME.AddPrompt3D({
        text = '',
        entity = pump.entity,
        offset = vec3(x, y, z),
        distance = CFG.NozzleReach,
        hintDistance = PUMP_HINT_DISTANCE,
        enabled = function()
            local label <const> = sideState(pump, side)

            if not label then
                return false
            end

            prompt:SetText(label)

            return true
        end,
        onInteract = function()
            local _, act <const> = sideState(pump, side)

            if act then
                act()
            end
        end
    })

    return prompt
end

local function makeSidePrompts(pump)
    pump.prompts = {}

    for side = 1, geometryField(pump, 'sides') do
        pump.prompts[side] = makeSidePrompt(pump, side)
    end
end

local function removeSidePrompts(pump)
    for _, prompt in pairs(pump.prompts) do
        prompt:Remove()
    end

    pump.prompts = {}
end

local PROPS <const> = {
    {
        name = 'can',
        geometry = 'can',
        buy = 'buyJerrycan',
        icon = 'droplet',
        model = function()
            return CFG.JerrycanModel
        end,
        label = function()
            return i18n('fuel_buy_can', ('%d'):format(CFG.FuelCanLitters), money(eco.SA(CFG.FuelCanLitters * CFG.LiterPrice + CFG.JerrycanContainerPrice, eco.AT.LIFE_COSTS)))
        end
    },
    {
        name = 'battery',
        geometry = 'battery',
        promptLift = PROP_PROMPT_LIFT - vec3(0.0, 0.0, BATTERY_PROMPT_LOWER),
        buy = 'buyBattery',
        icon = 'battery-charging',
        model = function()
            return CFG.BatteryModel
        end,
        label = function()
            return i18n('fuel_buy_battery', money(eco.SA(CFG.FuelCanLitters * CFG.LiterPrice, eco.AT.LIFE_COSTS)))
        end
    }
}

local function fadeProp(prop)
    local fade <const> = CFG.JerrycanFade

    local function ramp(from, to, duration)
        local startedAt <const> = GetGameTimer()

        while GetGameTimer() - startedAt < duration do
            if not prop.object or not DoesEntityExist(prop.object) then
                return
            end

            SetEntityAlpha(prop.object, math.floor(from + (to - from) * (GetGameTimer() - startedAt) / duration), false)
            Wait(0)
        end

        if prop.object and DoesEntityExist(prop.object) then
            SetEntityAlpha(prop.object, to, false)
        end
    end

    m:Thread(function()
        ramp(255, 0, fade.out)
        Wait(fade.hidden)
        ramp(0, 255, fade.back)

        if prop.object and DoesEntityExist(prop.object) then
            ResetEntityAlpha(prop.object)
        end

        buying = false
    end)
end

local function buyProp(pump, definition, prop)
    if buying or m.GetFuelSession() then
        return
    end

    buying = true

    m:TriggerServerCallback(definition.buy, function(ok, result)
        if not ok then
            buying = false

            if result ~= 'cooldown' then
                GAME.Notification(m.GetFuelError(result))
            end

            return
        end

        m:Thread(function()
            local freeDict <const> = GAME.RequestAnimDict(PICKUP_DICT)

            TaskPlayAnim(CPlayer().Ped, PICKUP_DICT, PICKUP_ANIM, 8.0, -8.0, PICKUP_MS, 48, 0.0, false, false, false)
            Wait(PICKUP_MS)
            freeDict()
        end)

        fadeProp(prop)
    end, pump.coords)
end

local function makeProp(pump, definition)
    local place <const> = geometryField(pump, definition.geometry)
    local origin <const> = GetOffsetFromEntityInWorldCoords(pump.entity, place.x, place.y, 0.0)
    local heading <const> = GetEntityHeading(pump.entity) + place.w

    local prop = {}

    prop.streamable = entityStreamer.StreamableEntity(rageE.EntityType.Object, definition.model(), vector4(origin.x, origin.y, pump.coords.z, heading))

    prop.streamable:on('streamedIn', function(object)
        PlaceObjectOnGroundProperly(object, false)
        SetEntityCollision(object, false, false)
        FreezeEntityPosition(object, true)

        prop.object = object
    end)

    prop.streamable:on('streamedOut', function()
        prop.object = nil
    end)

    prop.target = target.Entity(prop.streamable, { mode = 'prompt', distance = PROP_REACH, hintDistance = PROP_HINT_DISTANCE, promptOffset = definition.promptLift or PROP_PROMPT_LIFT })

    prop.target:AddOption(definition.label, definition.icon)
        :ShowWhen(function()
            return CPlayer().OnFoot and not m.GetFuelSession()
        end)
        :UnlockWhen(function()
            if buying then
                return false, i18n('fuel_can_restocking')
            end

            if isDisabled(pump.coords) then
                return false, i18n('fuel_out_of_service')
            end

            return true
        end)
        :on('select', function()
            buyProp(pump, definition, prop)
        end)

    pump.props[definition.name] = prop
end

local function makeProps(pump)
    pump.props = {}

    for i = 1, #PROPS do
        makeProp(pump, PROPS[i])
    end
end

local function forget(pump)
    removeSidePrompts(pump)

    for _, prop in pairs(pump.props) do
        prop.target:Destroy()
        prop.streamable:Delete()
    end

    pumps[pump.key] = nil
end

local function isUpright(object)
    local _, _, up <const> = GetEntityMatrix(object)

    return up.z > 0.0
end

local STATION_RADIUS <const> = 40.0

local function isStationPump(model, coords)
    for node, added in pairs(stationPumps) do
        if added.models[model] then
            if #(coords - stations[node]) <= STATION_RADIUS then
                return true
            end

            for _, place in ipairs(added.places) do
                if #(coords - place) <= STATION_RADIUS then
                    return true
                end
            end
        end
    end

    return false
end

local function isPump(object)
    local model <const> = signed(GetEntityModel(object))

    return pumpModels[model] or isStationPump(model, GetEntityCoords(object))
end

local function scan(playerCoords)
    local objects <const> = GetGamePool('CObject')

    for i = 1, #objects do
        local object <const> = objects[i]

        if isPump(object) and isUpright(object) then
            local coords <const> = GetEntityCoords(object)

            if #(coords - playerCoords) <= SCAN_RANGE then
                local key <const> = Fuel.PumpKey(coords)
                local pump = pumps[key]

                if not pump then
                    pump = { key = key, coords = coords, entity = object }
                    pumps[key] = pump

                    makeSidePrompts(pump)
                    makeProps(pump)
                elseif pump.entity ~= object then
                    pump.entity = object
                    removeSidePrompts(pump)
                    makeSidePrompts(pump)
                end
            end
        end
    end

    for _, pump in pairs(pumps) do
        if #(pump.coords - playerCoords) > FORGET_RANGE then
            forget(pump)
        end
    end
end

function m.RefreshPumps()
    for _, pump in pairs(pumps) do
        forget(pump)
    end

    geometryByModel = nil

    table.wipe(pumpModels)

    for _, model in ipairs(CFG.PumpModels or {}) do
        pumpModels[modelHash(model)] = true
    end
end

m:Thread(function()
    while true do
        local playerCoords <const> = CPlayer().Coords

        if (next(pumpModels) or next(stationPumps)) and isNearAStation(playerCoords) then
            scan(playerCoords)
        end

        Wait(SCAN_MS)
    end
end)

m:OnStop(function()
    for _, pump in pairs(pumps) do
        forget(pump)
    end
end)
