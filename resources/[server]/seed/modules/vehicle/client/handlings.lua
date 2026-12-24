--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("vehicle")

local worldEditorMod = Modules.Get("world-editor")

local ui = Modules.Get("ui")

local DEFAULT_HANDLING_CLASS <const> = "CHandlingData"

local savedByModel = {}

local savedByHash = {}

local valuesBeforeEditByVehicle = {}

local function readHandlingField(vehicle, fieldDef)
    local class = fieldDef.class or DEFAULT_HANDLING_CLASS

    if fieldDef.vector then
        return GetVehicleHandlingVector(vehicle, class, fieldDef.vector)[fieldDef.axis]
    end

    if fieldDef.int then
        local value = GetVehicleHandlingInt(vehicle, class, fieldDef.field or fieldDef.name)

        return fieldDef.flags and value & 0xFFFFFFFF or value
    end

    return GetVehicleHandlingFloat(vehicle, class, fieldDef.field or fieldDef.name)
end

local function writeHandlingField(vehicle, fieldDef, value)
    local class = fieldDef.class or DEFAULT_HANDLING_CLASS

    if fieldDef.vector then
        local vector = GetVehicleHandlingVector(vehicle, class, fieldDef.vector)
        local x, y, z = vector.x, vector.y, vector.z

        if fieldDef.axis == "x" then
            x = value + 0.0
        elseif fieldDef.axis == "y" then
            y = value + 0.0
        else
            z = value + 0.0
        end

        SetVehicleHandlingVector(vehicle, class, fieldDef.vector, vector3(x, y, z))
        return
    end

    if fieldDef.int then
        SetVehicleHandlingInt(vehicle, class, fieldDef.field or fieldDef.name, math.floor(value))
        return
    end

    SetVehicleHandlingFloat(vehicle, class, fieldDef.field or fieldDef.name, value + 0.0)
end

local function getValuesBeforeEdit(vehicle)
    local model = GetEntityModel(vehicle)

    local beforeEdit = valuesBeforeEditByVehicle[vehicle]
    if not beforeEdit or beforeEdit.model ~= model then
        beforeEdit = { model = model, values = {} }
        valuesBeforeEditByVehicle[vehicle] = beforeEdit
    end

    return beforeEdit
end

local function applyHandling(vehicle, values)
    local beforeEdit = getValuesBeforeEdit(vehicle)

    for name, value in pairs(beforeEdit.values) do
        if values[name] == nil then
            writeHandlingField(vehicle, m.HANDLING_FIELDS[name], value)
            beforeEdit.values[name] = nil
        end
    end

    for name, value in pairs(values) do
        local fieldDef = m.HANDLING_FIELDS[name]

        if fieldDef then
            if beforeEdit.values[name] == nil then
                beforeEdit.values[name] = readHandlingField(vehicle, fieldDef)
            end

            writeHandlingField(vehicle, fieldDef, value)
        end
    end
end

local function applySavedHandling(vehicle)
    applyHandling(vehicle, savedByHash[GetEntityModel(vehicle)] or {})
end

local function setSavedHandling(model, values)
    savedByModel[model] = values or nil
    savedByHash[joaat(model)] = values or nil

    local vehicle = CPlayer().Vehicle
    if vehicle ~= 0 then
        applySavedHandling(vehicle)
    end
end

local VehicleHandling = m.VehicleHandling

function VehicleHandling.New(baseNode, model, values)
    local self = VehicleHandling:Adopt(baseNode)

    self.model = model
    self.values = values or {}

    return self
end

function VehicleHandling.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return VehicleHandling.New(baseNode, clData.model, clData.values)
end

local function syncHandlingFromNode(node, values)
    local model = node.model:lower()

    setSavedHandling(model, values)

    ui.SendHud({ action = "worldEditor_vehicleHandlingUpdated", model = model })
end

local handlingNodes = worldEditorMod.GetNodeManager("vehicle-handlings")

handlingNodes:on("created", function(node)
    syncHandlingFromNode(node, node:GetValues())
end)

handlingNodes:on("destroyed", function(node)
    syncHandlingFromNode(node, nil)
end)

SEED.On("playerEnteredVehicleNow", applySavedHandling)

local function readVehicleStockHandling(vehicle)
    local beforeEdit = getValuesBeforeEdit(vehicle)
    local values = {}

    for name, fieldDef in pairs(m.HANDLING_FIELDS) do
        values[name] = beforeEdit.values[name] or readHandlingField(vehicle, fieldDef)
    end

    return values
end

local function getPresentGroups(stock, saved)
    local groups = {}

    for _, group in ipairs(m.HANDLING_GROUPS) do
        local present = not group.class

        for _, fieldDef in ipairs(group.fields) do
            present = present or stock[fieldDef.name] ~= 0 or saved[fieldDef.name] ~= nil
        end

        if present then
            groups[#groups + 1] = group
        end
    end

    return groups
end

local function getOccupiedVehicleOfModel(model)
    local vehicle = CPlayer().Vehicle

    return vehicle ~= 0 and GetEntityModel(vehicle) == joaat(model) and vehicle or nil
end

local function readModelStockForAi(model)
    local freeModel = SEED.RequestModel(model)
    local coords = CPlayer().Coords

    local vehicle = CreateVehicle(model, coords.x, coords.y, coords.z - 50.0, 0.0, false, false)
    local values = {}

    for name, fieldDef in pairs(m.HANDLING_FIELDS) do
        values[name] = readHandlingField(vehicle, fieldDef)
    end

    DeleteEntity(vehicle)
    freeModel()

    return values
end

m:OnNet("vehicleHandlingStockForAi", function(id, model)
    local vehicle = CPlayer().Vehicle

    model = type(model) == "string" and model:lower() or (vehicle ~= 0 and GetEntityArchetypeName(vehicle))

    if not model or not IsModelAVehicle(joaat(model)) then
        m:EmitServer("vehicleHandlingStockForAi", id, false)
        return
    end

    local occupied = getOccupiedVehicleOfModel(model)
    local stock = occupied and readVehicleStockHandling(occupied) or readModelStockForAi(model)
    local groups = {}

    for _, group in ipairs(getPresentGroups(stock, savedByModel[model] or {})) do
        groups[#groups + 1] = group.name
    end

    m:EmitServer("vehicleHandlingStockForAi", id, { model = model, stock = stock, groups = groups })
end)

local function saveHandling(model, values, targets, cb)
    m:EmitServerCb("admin:saveVehicleHandling", function(err)
        if err then
            GAME.Notification(worldEditorMod.Errors.Text(err))
            cb({ success = false })
            return
        end

        cb({ success = true })
    end, model, values, targets)
end

local UiReceivers = worldEditorMod.Editor.UiReceivers

UiReceivers["worldEditor_getVehicleHandling"] = function(_, cb)
    local vehicle = CPlayer().Vehicle
    local groups = m.HANDLING_GROUPS
    local selection

    if vehicle ~= 0 then
        local model = GetEntityArchetypeName(vehicle)

        selection = {
            model = model,
            stock = readVehicleStockHandling(vehicle),
            saved = savedByModel[model] or {},
        }

        groups = getPresentGroups(selection.stock, selection.saved)
    end

    cb({ groups = groups, tunes = m.HANDLING_TUNES, vehicle = selection, edited = savedByModel })
end

UiReceivers["worldEditor_previewVehicleHandling"] = function(data, cb)
    local vehicle = type(data.model) == "string" and getOccupiedVehicleOfModel(data.model)

    if vehicle then
        applyHandling(vehicle, m.NormalizeHandlingValues(data.values) or {})
    end

    cb({ success = true })
end

UiReceivers["worldEditor_saveVehicleHandling"] = function(data, cb)
    saveHandling(data.model, data.values, data.targets, cb)
end

UiReceivers["worldEditor_resetAllVehicleHandlings"] = function(_, cb)
    m:EmitServerCb("admin:resetAllVehicleHandlings", function(err)
        if err then
            GAME.Notification(worldEditorMod.Errors.Text(err))
            cb({ success = false })
            return
        end

        cb({ success = true })
    end)
end

UiReceivers["worldEditor_closeVehicleHandling"] = worldEditorMod.Editor.WithoutPermission(function(_, cb)
    local vehicle = CPlayer().Vehicle

    if vehicle ~= 0 then
        applySavedHandling(vehicle)
    end

    cb({ success = true })
end)

local DRIVE_FOCUS <const> = "vehicleHandling"

local CURSOR_BLOCKED_CONTROLS <const> = {
    rageE.Controls.INPUT_LOOK_LR,
    rageE.Controls.INPUT_LOOK_UD,
    rageE.Controls.INPUT_VEH_MOUSE_CONTROL_OVERRIDE,
    rageE.Controls.INPUT_VEH_AIM,
    rageE.Controls.INPUT_VEH_ATTACK,
    rageE.Controls.INPUT_VEH_ATTACK2,
    rageE.Controls.INPUT_VEH_NEXT_RADIO,
    rageE.Controls.INPUT_VEH_PREV_RADIO,
    rageE.Controls.INPUT_VEH_RADIO_WHEEL,
    rageE.Controls.INPUT_VEH_SELECT_NEXT_WEAPON,
    rageE.Controls.INPUT_VEH_SELECT_PREV_WEAPON,
    rageE.Controls.INPUT_WEAPON_WHEEL_NEXT,
    rageE.Controls.INPUT_WEAPON_WHEEL_PREV,
}


local driveVehicle
local cursorShown = false

local cursorHints

local function setCursorShown(shown)
    local wasShown = cursorShown

    cursorShown = shown

    if shown then
        ui.vueUi:Focus(true, true, DRIVE_FOCUS)
    else
        ui.vueUi:Unfocus(DRIVE_FOCUS)
    end

    if shown and not wasShown then
        m:Thread(function()
            while cursorShown do
                for _, control in ipairs(CURSOR_BLOCKED_CONTROLS) do
                    DisableControlAction(0, control, true)
                end

                Wait(0)
            end
        end)
    end

    cursorHints = cursorHints or ui.Hints.New()
    cursorHints
        :Set({
            {
                i18n(shown and "vehicle_handling_hide_cursor" or "vehicle_handling_show_cursor"),
                'focus_cursor'
            }
        })
        :Show()
end

GAME.GetControl('focus_cursor'):on('pressed', function()
    if driveVehicle then
        setCursorShown(not cursorShown)
    end
end)

local PERFORMANCE_MODS = {
    rageE.ModType.ENGINE,
    rageE.ModType.BRAKES,
    rageE.ModType.GEARBOX,
    rageE.ModType.SUSPENSION,
    rageE.ModType.ARMOUR,
}

local function setFullPerformance(vehicle)
    SetVehicleModKit(vehicle, 0)

    for _, modType in ipairs(PERFORMANCE_MODS) do
        SetVehicleMod(vehicle, modType, GetNumVehicleMods(vehicle, modType) - 1, false)
    end

    ToggleVehicleMod(vehicle, rageE.ModType.TOGGLE_TURBO, true)
end

UiReceivers["worldEditor_driveVehicleHandling"] = function(data, cb)
    if worldEditorMod.Editor.IsOpen() then
        worldEditorMod.Editor.Close()
    end

    m:EmitServerCb("admin:driveVehicleHandling", function(netId)
        if not netId then
            cb({ success = false })
            return
        end

        local spawnTimeout = GetGameTimer() + 5000

        while not NetworkDoesEntityExistWithNetworkId(netId) and GetGameTimer() < spawnTimeout do
            Wait(0)
        end

        if not NetworkDoesEntityExistWithNetworkId(netId) then
            cb({ success = false })
            return
        end

        driveVehicle = NetToVeh(netId)

        SetPedIntoVehicle(CPlayer().Ped, driveVehicle, -1)
        setFullPerformance(driveVehicle)
        applySavedHandling(driveVehicle)

        setCursorShown(true)

        cb({ success = true })
    end, data.model)
end

UiReceivers["worldEditor_stopVehicleHandlingDrive"] = function(_, cb)
    ui.vueUi:Unfocus(DRIVE_FOCUS)

    cursorShown = false

    if cursorHints then
        cursorHints:Destroy()
        cursorHints = nil
    end

    driveVehicle = nil

    m:EmitServer("admin:stopVehicleHandlingDrive")

    worldEditorMod.SetWorldEditorDisplay(true)

    cb({ success = true })
end
