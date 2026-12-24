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

function m.GetConfigFiles()
    local files = {}

    for path in pairs(SEED.LoadedConfigs or {}) do
        files[#files + 1] = path
    end

    table.sort(files)
    return files
end

function m.ReadConfigFile(path)
    if type(path) ~= 'string' or path:find('%.%.') or not (SEED.LoadedConfigs or {})[path] then
        return nil
    end

    return LoadResourceFile(CURRENT_RESOURCE, path)
end

function m.GetConfigOverrides(path)
    if not ConfigOverrides then
        return nil
    end

    local key = 'core/' .. path

    if ConfigOverrides.Get then
        local ok, value = pcall(ConfigOverrides.Get, key)
        return ok and value or nil
    end

    return nil
end

m:OnNetCb('admin:getConfigFiles', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_world_editor') then
        return reply(ERR.NO_PERMISSION)
    end

    reply(nil, m.GetConfigFiles())
end)

m:OnNetCb('admin:getConfigSource', function(playerId, reply, path)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_world_editor') then
        return reply(ERR.NO_PERMISSION)
    end

    local source = m.ReadConfigFile(path)

    if not source then
        return reply(ERR.INVALID_PARAM)
    end

    reply(nil, source, m.GetConfigOverrides(path))
end)
