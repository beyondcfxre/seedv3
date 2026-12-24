--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local SENTINEL <const> = 'seed-phone'

local LIVE_OPTIONS <const> = {
    icon = true, title = true, text = true, color = true, progress = true, badge = true, expandable = true,
    buttons = true, duration = true, removable = true, embed = true, handlers = true,
}

local MUSIC_OPTIONS <const> = {
    title = true, artist = true, album = true, cover = true, duration = true, position = true, playing = true,
    color = true, permissions = true, handlers = true,
}

local LUA_ONLY <const> = { handlers = true, buttons = true }

local liveTrays = {}

local function validateEmbed(embed)
    if embed == nil then
        return
    end

    assert(type(embed) == 'table', 'options.embed must be a table')
    assert(type(embed.url) == 'string' or type(embed.html) == 'string', 'options.embed must contain either url or html')
    assert(not (embed.url and embed.html), 'options.embed cannot contain both url and html')
    assert(embed.size == nil or embed.size == 3 or embed.size == 4 or embed.size == 5,
        'options.embed.size must be 3, 4 or 5')
end

local function splitButtons(buttons)
    if buttons == nil then
        return nil, {}
    end

    assert(type(buttons) == 'table', 'options.buttons must be a table')

    local ui, handlers = {}, {}

    for i = 1, #buttons do
        local button <const> = buttons[i]
        assert(type(button) == 'table', ('options.buttons[%d] must be a table'):format(i))
        assert(type(button.id) == 'string', ('options.buttons[%d].id must be a string'):format(i))

        handlers[button.id] = button.click
        ui[i] = { id = button.id, label = button.label, icon = button.icon, color = button.color }
    end

    return ui, handlers
end

local function removeLiveTray(id)
    liveTrays[id] = nil
    m.UI.Send('liveTray:remove', id)
end

local function updateLiveTray(id, resourceName, patch)
    local tray <const> = liveTrays[id]

    if not tray then
        return false, 'Live tray does not exist'
    elseif tray.resourceName ~= resourceName then
        return false, 'Live tray was not created by ' .. resourceName
    end

    for key in pairs(patch) do
        if not LIVE_OPTIONS[key] then
            return false, 'Invalid live tray option: ' .. tostring(key)
        end
    end

    validateEmbed(patch.embed)

    if patch.handlers ~= nil then
        assert(type(patch.handlers) == 'table', 'options.handlers must be a table')
        tray.handlers = patch.handlers
    end

    local update <const> = { id = id }

    if patch.buttons ~= nil then
        tray.data.buttons, tray.buttonHandlers = splitButtons(patch.buttons)
        update.buttons = tray.data.buttons
    end

    for key, value in pairs(patch) do
        if not LUA_ONLY[key] then
            tray.data[key] = value
            update[key] = value
        end
    end

    m.UI.Send('liveTray:update', update)

    return true
end

function m.impl.ShowLiveTray(options, resourceName)
    resourceName = resourceName or SENTINEL

    assert(type(options) == 'table', 'options must be a table')
    assert(type(options.title) == 'string', 'options.title must be a string')
    validateEmbed(options.embed)
    assert(options.handlers == nil or type(options.handlers) == 'table', 'options.handlers must be a table')

    local buttons <const>, buttonHandlers <const> = splitButtons(options.buttons)
    local id = 'livetray-' .. math.random(1, 1000000000)

    while liveTrays[id] do
        id = 'livetray-' .. math.random(1, 1000000000)
    end

    liveTrays[id] = {
        resourceName = resourceName,
        data = {
            id = id,
            resourceName = resourceName,
            icon = options.icon,
            title = options.title,
            text = options.text,
            color = options.color,
            progress = options.progress,
            badge = options.badge,
            expandable = options.expandable,
            buttons = buttons,
            duration = options.duration,
            removable = options.removable,
            embed = options.embed,
        },
        handlers = options.handlers or {},
        buttonHandlers = buttonHandlers,
    }

    m.UI.Send('liveTray:show', liveTrays[id].data)

    return id
end

function m.impl.UpdateLiveTray(id, keyOrPatch, value, resourceName)
    if not id then
        return false, 'No id provided'
    end

    if type(keyOrPatch) == 'string' then
        if not LIVE_OPTIONS[keyOrPatch] then
            return false, 'Invalid live tray option: ' .. keyOrPatch
        end

        keyOrPatch = { [keyOrPatch] = value }
    elseif type(keyOrPatch) ~= 'table' then
        return false, 'No update provided'
    end

    return updateLiveTray(id, resourceName or SENTINEL, keyOrPatch)
end

function m.impl.RemoveLiveTray(id, resourceName)
    resourceName = resourceName or SENTINEL

    if not id then
        for trayId, tray in pairs(liveTrays) do
            if tray.resourceName == resourceName then
                removeLiveTray(trayId)
            end
        end

        return true
    end

    local tray <const> = liveTrays[id]

    if not tray then
        return false, 'Live tray does not exist'
    elseif tray.resourceName ~= resourceName then
        return false, 'Live tray was not created by ' .. resourceName
    end

    removeLiveTray(id)

    return true
end

local function call(handler, ...)
    if handler then
        handler(...)
    end
end

m.UI.On('LiveTray', function(data, cb)
    cb('ok')

    if type(data) ~= 'table' or type(data.id) ~= 'string' or type(data.action) ~= 'string' then
        return
    end

    local tray <const> = liveTrays[data.id]

    if not tray or tray.resourceName ~= data.resourceName then
        return
    end

    local action <const> = data.action
    local handlers <const> = tray.handlers

    if action == 'tap' then
        call(handlers.tap)
    elseif action == 'remove' or action == 'autoHide' then
        call(handlers[action])
        removeLiveTray(data.id)
    elseif action == 'button' then
        call(type(data.buttonId) == 'string' and tray.buttonHandlers[data.buttonId] or nil)
    elseif action == 'update' and type(data.patch) == 'table' then
        local patch = {}
        for key, value in pairs(data.patch) do
            if not LUA_ONLY[key] then
                patch[key] = value
            end
        end

        if updateLiveTray(data.id, tray.resourceName, patch) then
            call(handlers.update, patch)
        end
    end

    if action == 'button' then
        call(handlers.action, action, data.buttonId)
    elseif action == 'update' then
        call(handlers.action, action, data.patch)
    else
        call(handlers.action, action)
    end
end)

local musicTrays = {}

local function validatePermissions(permissions)
    if permissions == nil then
        return
    end

    assert(type(permissions) == 'table', 'options.permissions must be a table')

    for _, key in ipairs({ 'seek', 'next', 'previous' }) do
        assert(permissions[key] == nil or type(permissions[key]) == 'boolean',
            ('options.permissions.%s must be a boolean'):format(key))
    end
end

local function applyPermissions(data, permissions)
    data.canSeek = permissions and permissions.seek
    data.canSkipNext = permissions and permissions.next
    data.canSkipPrev = permissions and permissions.previous
end

local function removeMusicTray(id)
    musicTrays[id] = nil
    m.UI.Send('musicTray:remove', id)
end

function m.impl.ShowMusicTray(options, resourceName)
    resourceName = resourceName or SENTINEL

    assert(type(options) == 'table', 'options must be a table')
    assert(type(options.title) == 'string', 'options.title must be a string')
    assert(options.id == nil or type(options.id) == 'string', 'options.id must be a string')
    validatePermissions(options.permissions)
    assert(options.handlers == nil or type(options.handlers) == 'table', 'options.handlers must be a table')

    local id <const> = options.id or ('music-' .. math.random(1, 1000000000))

    if musicTrays[id] then
        return false, 'Music tray already exists'
    end

    local data <const> = {
        id = id,
        resourceName = resourceName,
        title = options.title,
        artist = options.artist,
        album = options.album,
        cover = options.cover,
        duration = options.duration,
        position = options.position,
        playing = options.playing,
        color = options.color,
    }
    applyPermissions(data, options.permissions)

    musicTrays[id] = { resourceName = resourceName, data = data, handlers = options.handlers or {} }
    m.UI.Send('musicTray:show', data)

    return id
end

function m.impl.UpdateMusicTray(id, keyOrPatch, value, resourceName)
    resourceName = resourceName or SENTINEL

    if not id then
        return false, 'No id provided'
    end

    local tray <const> = musicTrays[id]

    if not tray then
        return false, 'Music tray does not exist'
    elseif tray.resourceName ~= resourceName then
        return false, 'Music tray was not created by ' .. resourceName
    end

    local patch = keyOrPatch

    if type(keyOrPatch) == 'string' then
        patch = { [keyOrPatch] = value }
    elseif type(keyOrPatch) ~= 'table' then
        return false, 'No update provided'
    end

    for key in pairs(patch) do
        if not MUSIC_OPTIONS[key] then
            return false, 'Invalid music tray option: ' .. tostring(key)
        end
    end

    local update <const> = { id = id }

    if patch.permissions ~= nil then
        validatePermissions(patch.permissions)
        applyPermissions(tray.data, patch.permissions)
        update.canSeek = tray.data.canSeek
        update.canSkipNext = tray.data.canSkipNext
        update.canSkipPrev = tray.data.canSkipPrev
    end

    if patch.handlers ~= nil then
        assert(type(patch.handlers) == 'table', 'options.handlers must be a table')
        tray.handlers = patch.handlers
    end

    for key, v in pairs(patch) do
        if key ~= 'permissions' and key ~= 'handlers' then
            tray.data[key] = v
            update[key] = v
        end
    end

    m.UI.Send('musicTray:update', update)

    return true
end

function m.impl.RemoveMusicTray(id, resourceName)
    resourceName = resourceName or SENTINEL

    if not id then
        for trayId, tray in pairs(musicTrays) do
            if tray.resourceName == resourceName then
                removeMusicTray(trayId)
            end
        end

        return true
    end

    local tray <const> = musicTrays[id]

    if not tray then
        return false, 'Music tray does not exist'
    elseif tray.resourceName ~= resourceName then
        return false, 'Music tray was not created by ' .. resourceName
    end

    removeMusicTray(id)

    return true
end

local MUSIC_ACTIONS <const> = { play = true, pause = true, next = true, previous = true, seek = true }

m.UI.On('MusicTray', function(data, cb)
    cb('ok')

    if type(data) ~= 'table' or type(data.id) ~= 'string' or not MUSIC_ACTIONS[data.action] then
        return
    end

    local tray <const> = musicTrays[data.id]

    if not tray or tray.resourceName ~= data.resourceName then
        return
    end

    local action <const> = data.action
    local handlers <const> = tray.handlers

    if action == 'seek' then
        call(handlers.seek, data.position)
        call(handlers.action, action, data.position)
    else
        call(handlers[action])
        call(handlers.action, action)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    for id, tray in pairs(liveTrays) do
        if tray.resourceName == resourceName then
            removeLiveTray(id)
        end
    end

    for id, tray in pairs(musicTrays) do
        if tray.resourceName == resourceName then
            removeMusicTray(id)
        end
    end
end)
