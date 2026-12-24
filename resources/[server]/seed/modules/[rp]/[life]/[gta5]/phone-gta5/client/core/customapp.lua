--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local MODULE_OWNER <const> = 'seed'
local DEFAULT_SIZE <const> = 42000
local BUTTON_COLORS <const> = { blue = true, red = true, green = true, yellow = true }

local COMPONENT_RESULTS <const> = {
    gallery = { 'image' },
    gif = { 'gif' },
    emoji = { 'emoji' },
    camera = { 'url' },
    colorpicker = { 'color' },
    contactselector = { 'contact' },
}

local state <const> = m.phoneState

local apps = {}

local builtinApps

local function isBuiltinApp(identifier)
    if not builtinApps then
        local content <const> = LoadResourceFile(GetCurrentResourceName(), m:GetPath() .. '/data/apps.json')
        local ok <const>, config <const> = pcall(json.decode, content or '')

        builtinApps = ok and type(config) == 'table' and type(config.apps) == 'table' and config.apps or {}
    end

    return builtinApps[identifier] ~= nil
end

local function formatForUI(app)
    return {
        identifier = app.identifier,
        resourceName = app.resourceName,
        custom = true,
        name = app.name,
        icon = app.icon,
        description = app.description,
        images = app.images,
        developer = app.developer,
        size = app.size,
        price = app.price,
        game = app.game,
        landscape = app.landscape,
        removable = not app.defaultApp,
        disableInAppNotifications = app.disableInAppNotifications,
        ui = app.ui,
        fixBlur = app.fixBlur,
        access = m.impl.HasAccessToApp(app.identifier),
    }
end

function m.impl.GetCustomAppsForUI()
    local formatted = {}

    for identifier, app in pairs(apps) do
        formatted[identifier] = formatForUI(app)
    end

    return formatted
end

local function appError(identifier)
    if not identifier then
        return 'No identifier provided'
    end

    if not apps[identifier] then
        return 'App does not exist'
    end
end

function m.impl.AddCustomApp(def)
    if type(def) ~= 'table' or not def.identifier then
        return false, 'No identifier provided'
    elseif not def.name then
        return false, 'No name provided'
    elseif not def.description then
        return false, 'No description provided'
    end

    local identifier <const> = def.identifier
    local existing <const> = apps[identifier]

    if isBuiltinApp(identifier) then
        return false, 'App already exists'
    end

    apps[identifier] = {
        identifier = identifier,
        resourceName = MODULE_OWNER,
        name = def.name,
        description = def.description,
        icon = def.icon,
        images = def.images,
        developer = def.developer,
        size = def.size or DEFAULT_SIZE,
        price = def.price,
        game = def.game,
        landscape = def.landscape or false,
        defaultApp = def.defaultApp,
        disableInAppNotifications = def.disableInAppNotifications,
        ui = def.ui,
        keepOpen = def.keepOpen,
        fixBlur = def.fixBlur,
        onOpen = def.onOpen,
        onClose = def.onClose,
        onUse = def.onUse,
        onDelete = def.onDelete,
        onInstall = def.onInstall,
    }

    if existing then
        m.UI.Send('removeCustomApp', identifier)
    end

    m.UI.Send('addCustomApp', formatForUI(apps[identifier]))

    return true
end

function m.impl.RemoveCustomApp(identifier)
    local err <const> = appError(identifier)

    if err then
        return false, err
    end

    apps[identifier] = nil
    m.UI.Send('removeCustomApp', identifier)

    return true
end

function m.impl.SendCustomAppMessage(identifier, message)
    local err <const> = appError(identifier)

    if err then
        IO.Warn(('phone SendCustomAppMessage(%s): %s'):format(tostring(identifier), err))
        return false, err
    end

    m.UI.Send('customApp:sendMessage', { identifier = identifier, message = message })

    return true
end

m.UI.On('CustomApp', function(data, cb)
    cb('ok')

    local action <const> = type(data) == 'table' and data.action
    local app <const> = action and apps[data.app]

    if not app then
        return
    end

    if action == 'open' then
        if not app.ui and not app.keepOpen then
            m.impl.ToggleOpen(false)
        end

        if app.onUse then
            Citizen.CreateThreadNow(function() app.onUse() end)
        end

        if app.onOpen then
            Citizen.CreateThreadNow(function() app.onOpen() end)
        end
    elseif action == 'close' and app.onClose then
        app.onClose()
    elseif action == 'install' and app.onInstall then
        app.onInstall()
    elseif action == 'uninstall' and app.onDelete then
        app.onDelete()
    end
end)

local function prepareButtons(buttons, nuiCb, required)
    assert(type(buttons) == 'table' and #buttons > 0, 'You need at least one button')

    local copies = {}

    for i = 1, #buttons do
        local button <const> = buttons[i]
        assert(type(button) == 'table' and button.title, 'You need a title for each button')
        assert(BUTTON_COLORS[button.color or 'blue'], 'Invalid color')

        local fn <const> = button.cb
        local callbackId <const> = button.callbackId

        if required then
            assert(nuiCb and callbackId ~= nil or not nuiCb and fn, 'You need a callback for each button')
        end

        local copy = {}
        for k, v in pairs(button) do
            copy[k] = v
        end
        copy.cb = nil

        if not nuiCb and fn then
            copy.cb = m.impl.AddComponentCallback(function()
                fn(callbackId)
            end)
        elseif nuiCb and callbackId ~= nil then
            copy.cb = m.impl.AddComponentCallback(function()
                nuiCb(callbackId)
            end)
        end

        copies[i] = copy
    end

    return copies
end

local function prepareInput(input, index, fromNui)
    local copy = {}
    for k, v in pairs(input) do
        copy[k] = v
    end

    local onChange <const> = input.onChange

    if onChange then
        copy.onChange = m.impl.AddComponentCallback(fromNui and function(value)
            m.UI.Send('customApp:sendMessage', {
                identifier = 'any',
                message = { type = 'popUpInputChanged', index = index, value = value },
            })
        end or function(value)
            onChange(value)
        end)
    end

    return copy
end

function m.impl.SetPopUp(data, nuiCb)
    assert(type(data) == 'table', 'You need at least one button')

    local popUp = {}
    for k, v in pairs(data) do
        popUp[k] = v
    end

    popUp.buttons = prepareButtons(data.buttons, nuiCb, false)

    if type(data.inputs) == 'table' then
        local inputs = {}

        for i = 1, #data.inputs do
            inputs[i] = prepareInput(data.inputs[i], i - 1, nuiCb ~= nil)
        end

        popUp.inputs = inputs
    end

    if type(data.input) == 'table' then
        popUp.input = prepareInput(data.input, 0, nuiCb ~= nil)
    end

    m.UI.Send('onComponentUse', { type = 'popup', data = popUp })
end

function m.impl.SetContextMenu(data, nuiCb)
    assert(type(data) == 'table', 'You need at least one button')

    local menu = {}
    for k, v in pairs(data) do
        menu[k] = v
    end

    menu.buttons = prepareButtons(data.buttons, nuiCb, true)

    m.UI.Send('onComponentUse', { type = 'contextmenu', data = menu })
end

function m.impl.SetContactModal(number)
    assert(number, 'You need to provide a phone number')
    m.UI.Send('onComponentUse', { type = 'contactmodal', data = number })
end

function m.impl.ShowComponent(data, cb)
    local component <const> = type(data) == 'table' and data.component
    assert(component, 'You need to specify a component')

    local results <const> = COMPONENT_RESULTS[component]
    assert(results, 'Invalid component')

    local options = {}
    for k, v in pairs(data) do
        options[k] = v
    end

    options.id = m.impl.AddComponentCallback(function(answer)
        local values = {}

        for i = 1, #results do
            values[i] = answer[results[i]]
        end

        cb(table.unpack(values, 1, #results))
    end)

    m.UI.Send('onComponentUse', { type = component, data = options })
end

function m.impl.SetCameraComponent(data, cb)
    local options = {}
    for k, v in pairs(type(data) == 'table' and data or {}) do
        options[k] = v
    end

    local wasOpen <const> = state.open
    local result <const> = not cb and promise.new() or nil

    options.id = m.impl.AddComponentCallback(function(answer)
        if cb then
            cb(answer.url)
        else
            result:resolve(answer.url)
        end

        if not wasOpen then
            m.impl.ToggleOpen(false)
        end
    end)

    if not wasOpen then
        m.impl.ToggleOpen(true)
    end

    m.UI.Send('onComponentUse', { type = 'camera', data = options })

    if result then
        return Citizen.Await(result)
    end
end

m.UI.On('SetPopUp', function(data, cb)
    m.impl.SetPopUp(data, cb)
end)

m.UI.On('SetContextMenu', function(data, cb)
    m.impl.SetContextMenu(data, cb)
end)

m.UI.On('SetContactModal', function(number, cb)
    m.impl.SetContactModal(number)
    cb('ok')
end)

m.UI.On('ShowComponent', function(data, cb)
    m.impl.ShowComponent(data, cb)
end)

m.UI.On('GetSettings', function(_, cb)
    cb(state.settings)
end)

m.UI.On('SendNotification', function(data, cb)
    if type(data) == 'table' and type(data.customData) == 'table' and data.customData.buttons then
        data.customData.buttons = nil
        IO.Debug('phone: notifications from the NUI cannot have buttons')
    end

    local sendNotification <const> = m.impl.SendNotification

    if sendNotification and type(data) == 'table' then
        sendNotification(data)
    end

    cb(true)
end)

m.UI.On('CreateCall', function(data, cb)
    local createCall <const> = m.impl.CreateCall

    if createCall then
        createCall(data)
    end

    cb('ok')
end)
