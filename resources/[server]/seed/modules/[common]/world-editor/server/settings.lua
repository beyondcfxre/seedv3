--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('world-editor')

if not m then
    return
end

local Settings = m.Settings
local Errors = m.MANAGE_ERRORS

local targetIds = {}

local function rememberTarget(settingsId)
    if not targetIds[settingsId] then
        targetIds[#targetIds + 1] = settingsId
        table.sort(targetIds)
    end
end

local registerTarget = m.RegisterSettingsTarget

m.RegisterSettingsTarget = function(settingsId, moduleName, getConfig)
    registerTarget(settingsId, moduleName, getConfig)
    rememberTarget(settingsId)
end

function Settings.Remember(settingsId)
    rememberTarget(settingsId)
end

function Settings.TargetIds()
    return targetIds
end

local assign

local function isVector(value)
    local kind = type(value)
    return kind == 'vector2' or kind == 'vector3' or kind == 'vector4'
end

local function fieldType(name, value)
    local kind = isVector(value) and type(value) or type(value)

    if kind == 'number' or kind == 'string' or kind == 'boolean' then
        return kind
    end

    if kind == 'vector2' or kind == 'vector3' or kind == 'vector4' then
        return 'vector3'
    end

    return 'json'
end

local function flatten(prefix, value, out)
    for name, entry in pairs(value) do
        if type(entry) ~= 'function' then
            local fullName = prefix and ('%s.%s'):format(prefix, name) or name
            local kind = type(entry)

            if kind == 'table' and not isVector(entry) and #entry == 0 then
                flatten(fullName, entry, out)
            else
                out[#out + 1] = {
                    key = fullName,
                    name = fullName,
                    label = fullName,
                    type = fieldType(fullName, entry),
                    value = entry,
                }
            end
        end
    end
end

local function readPath(cfg, path)
    local target = cfg

    for segment in path:gmatch('[^.]+') do
        if type(target) ~= 'table' then
            return nil
        end

        target = target[segment]
    end

    return target
end

function Settings.Build(settingsId)
    local cfg = Settings.GetConfig(settingsId)
    local fields, values = {}, {}

    if type(cfg) == 'table' then
        flatten(nil, cfg, fields)

        for i = 1, #fields do
            values[fields[i].key] = fields[i].value
            fields[i].value = nil
        end
    end

    return fields, values, cfg
end

function Settings.ApplyStored()
    for settingsId, stored in pairs(m.Store.settings) do
        if type(settingsId) == 'string' and settingsId:sub(1, 7) ~= 'folder:' then
            local cfg = Settings.GetConfig(settingsId)

            if cfg and type(stored.values) == 'table' then
                for name, value in pairs(stored.values) do
                    assign(cfg, name, value)
                end
            end
        end
    end
end

function Settings.Catalog()
    local entries = {}

    for i = 1, #targetIds do
        local settingsId = targetIds[i]
        local module = Settings.GetModule(settingsId)
        local name = module and module:GetName() or settingsId

        entries[#entries + 1] = {
            id = settingsId,
            label = name,
            description = '',
            icon = 'settings',
            moduleId = settingsId,
            modules = { settingsId },
            playerPerm = m.EditorPermissions.MANAGE,
        }
    end

    return { entries = entries, folders = {} }
end

function Settings.Get(settingsId)
    local fields, values, cfg = Settings.Build(settingsId)

    if type(cfg) ~= 'table' then
        return nil, Errors.SETTINGS_NOT_FOUND
    end

    return {
        id = settingsId,
        moduleId = settingsId,
        fields = fields,
        values = values,
        labels = {},
    }
end

function assign(cfg, path, value)
    local segments = {}

    for segment in path:gmatch('[^.]+') do
        segments[#segments + 1] = segment
    end

    if #segments == 0 then
        return false
    end

    local target = cfg

    for i = 1, #segments - 1 do
        local segment = segments[i]

        if type(target[segment]) ~= 'table' then
            target[segment] = {}
        end

        target = target[segment]
    end

    target[segments[#segments]] = value

    return true
end

function Settings.Save(settingsId, values, actor)
    local cfg, module = Settings.GetConfig(settingsId)

    if not cfg or not module then
        return nil, Errors.SETTINGS_NOT_FOUND
    end

    local previous = {}
    local changed = {}

    for name, value in pairs(values or {}) do
        if type(name) == 'string' then
            local old = readPath(cfg, name)
            previous[name] = type(old) == 'table' and Utils.Table.DeepClone(old) or old
            assign(cfg, name, value)
            changed[#changed + 1] = name
        end
    end

    local names = {}

    for i = 1, #changed do
        names[i] = changed[i]
    end

    module:EmitSync('settingsChanged', names, settingsId)

    local stored = m.Store.GetSettings(settingsId)
    local overrides = stored.values or {}

    for name, value in pairs(values or {}) do
        overrides[name] = value
    end

    m.Store.SaveSettings(settingsId, overrides, actor)
    m.Sync.Settings(settingsId, values or {})

    return {
        id = settingsId,
        moduleId = settingsId,
        values = values or {},
        previous = previous,
        changed = names,
    }
end

function Settings.SaveBatch(batch, actor)
    local outcome = { settings = {}, errors = {} }

    for settingsId, payload in pairs(batch or {}) do
        local values = type(payload) == 'table' and (payload.values or payload) or nil

        if type(values) ~= 'table' then
            outcome.errors[settingsId] = Errors.INVALID_SETTINGS_VALUES
        else
            local saved, err = Settings.Save(settingsId, values, actor)

            if not saved then
                outcome.errors[settingsId] = err
            else
                outcome.settings[settingsId] = saved
            end
        end
    end

    return outcome
end

function Settings.GetPermissions(settingsId)
    local stored = m.Store.GetSettings(settingsId)
    return stored.permissions or {}
end

function Settings.PermissionsView(settingsId)
    local module = Settings.GetModule(settingsId)

    return {
        moduleId = settingsId,
        label = module and module:GetName() or settingsId,
        folderPath = '',
        parentEffective = {},
        ownPermissions = Settings.GetPermissions(settingsId),
    }
end

function Settings.FolderPermissionsView(folderId)
    return {
        settingsFolderId = folderId,
        folderName = tostring(folderId),
        folderPath = '',
        isRoot = folderId == 'settings-root',
        parentEffective = {},
        ownPermissions = Settings.FolderPermissions(folderId),
    }
end

function Settings.SetPermissions(settingsId, permissions, actor)
    if type(settingsId) ~= 'string' or #settingsId > 128 then
        return {}
    end

    local stored = m.Store.GetSettings(settingsId)
    local clean = {}

    for roleId, mask in pairs(type(permissions) == 'table' and permissions or {}) do
        local value = tonumber(mask)

        if type(roleId) == 'string' and value then
            clean[roleId] = math.max(0, math.min(m.EditorPermissions.MANAGE, math.tointeger(value) or 0))
        end
    end

    stored.permissions = clean
    m.Store.settings[settingsId] = stored
    DB.Set('we_settings', settingsId, stored)

    return clean
end

function Settings.FolderPermissions(folderId)
    local stored = m.Store.GetSettings('folder:' .. tostring(folderId))
    return stored.permissions or {}
end

function Settings.SetFolderPermissions(folderId, permissions)
    if type(folderId) ~= 'string' or #folderId > 128 then
        return {}
    end

    local key = 'folder:' .. folderId
    local stored = m.Store.GetSettings(key)
    local clean = {}

    for roleId, mask in pairs(type(permissions) == 'table' and permissions or {}) do
        local value = tonumber(mask)

        if type(roleId) == 'string' and value then
            clean[roleId] = math.max(0, math.min(m.EditorPermissions.MANAGE, math.tointeger(value) or 0))
        end
    end

    stored.permissions = clean

    m.Store.settings[key] = stored
    DB.Set('we_settings', key, stored)

    return stored.permissions
end
