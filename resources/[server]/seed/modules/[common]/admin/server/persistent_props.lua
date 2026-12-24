--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local ERR = m.ErrorCodes or {}
local COLLECTION <const> = 'admin_persistent_props'

m.PersistentProps = m.PersistentProps or {}

local function asNumber(value)
    return type(value) == 'number' and value or nil
end

local function asVector3(coords)
    if type(coords) == 'vector3' then
        return coords
    end

    if type(coords) == 'table' then
        local x, y, z = tonumber(coords.x), tonumber(coords.y), tonumber(coords.z)

        if x and y and z then
            return vector3(x, y, z)
        end
    end

    return nil
end

local function sanitizeProp(data)
    if type(data) ~= 'table' then
        return nil
    end

    local model = data.model

    if type(model) ~= 'number' and type(model) ~= 'string' then
        return nil
    end

    local coords = asVector3(data.coords or data.position)

    if not coords then
        return nil
    end

    local rotation = data.rotation

    return {
        id = type(data.id) == 'string' and data.id or nil,
        model = model,
        coords = coords,
        rotation = type(rotation) == 'table' and {
            x = asNumber(rotation.x) or 0.0,
            y = asNumber(rotation.y) or 0.0,
            z = asNumber(rotation.z) or 0.0,
        } or nil,
        freeze = data.freeze == true or data.freezeState == true,
        scale = asNumber(data.scale),
        author = type(data.author) == 'string' and data.author or nil,
    }
end

local function publish(action, id, payload)
    local channel = m.PersistentPropsSync

    if not channel then
        return false
    end

    local methodNames = {
        Add = { 'Add', 'Set', 'Upsert', 'Register', 'Insert' },
        Update = { 'Update', 'Set', 'Upsert' },
        Remove = { 'Remove', 'Delete', 'Unset' },
    }

    for _, methodName in ipairs(methodNames[action] or {}) do
        local method = channel[methodName]

        if type(method) == 'function' then
            local ok = pcall(method, id, payload)

            if not ok then
                ok = pcall(method, channel, id, payload)
            end

            if ok then
                return true
            end
        end
    end

    return false
end

local function storeProp(prop)
    m.PersistentProps[prop.id] = prop
    DB.Set(COLLECTION, prop.id, {
        id = prop.id,
        model = prop.model,
        coords = { x = prop.coords.x, y = prop.coords.y, z = prop.coords.z },
        rotation = prop.rotation,
        freeze = prop.freeze,
        scale = prop.scale,
        author = prop.author,
    })

    publish('Add', prop.id, prop)
end

function m.LoadPersistentProps()
    table.wipe(m.PersistentProps)

    for id, document in pairs(DB.All(COLLECTION)) do
        local prop = sanitizeProp({
            id = document.id or id,
            model = document.model,
            coords = document.coords,
            rotation = document.rotation,
            freeze = document.freeze,
            scale = document.scale,
            author = document.author,
        })

        if prop then
            prop.id = document.id or id
            m.PersistentProps[prop.id] = prop
            publish('Add', prop.id, prop)
        end
    end
end

m:OnNet('registerPersistentProp', function(playerId, data, temporary)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'spawn_entities') then
        return
    end

    local list = data

    if type(data) == 'table' and (data.model ~= nil) then
        list = { data }
    end

    if type(list) ~= 'table' then
        return
    end

    for i = 1, #list do
        local prop = sanitizeProp(list[i])

        if prop then
            prop.id = prop.id or DB.GenerateId()
            prop.author = prop.author or caller:GetName()

            storeProp(prop)
        end
    end
end)

m:OnNet('updatePersistentProp', function(playerId, propId, coords, rotation, freezeState, scale)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'spawn_entities') then
        return
    end

    local prop = m.PersistentProps[propId]

    if not prop then
        return
    end

    local newCoords = asVector3(coords)

    if newCoords then
        prop.coords = newCoords
    end

    if type(rotation) == 'table' then
        prop.rotation = {
            x = asNumber(rotation.x) or 0.0,
            y = asNumber(rotation.y) or 0.0,
            z = asNumber(rotation.z) or 0.0,
        }
    end

    if freezeState ~= nil then
        prop.freeze = freezeState == true
    end

    if asNumber(scale) then
        prop.scale = asNumber(scale)
    end

    DB.Set(COLLECTION, prop.id, {
        id = prop.id,
        model = prop.model,
        coords = { x = prop.coords.x, y = prop.coords.y, z = prop.coords.z },
        rotation = prop.rotation,
        freeze = prop.freeze,
        scale = prop.scale,
        author = prop.author,
    })

    publish('Update', prop.id, prop)
end)

m:OnNet('unregisterPersistentProp', function(playerId, propId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'spawn_entities') then
        return
    end

    local ids = propId

    if type(ids) ~= 'table' then
        ids = { propId }
    end

    for i = 1, #ids do
        local id = ids[i]

        if type(id) == 'string' and m.PersistentProps[id] then
            m.PersistentProps[id] = nil
            DB.Delete(COLLECTION, id)
            publish('Remove', id)
        end
    end
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(250)
    end

    Wait(2000)
    m.LoadPersistentProps()
end)
