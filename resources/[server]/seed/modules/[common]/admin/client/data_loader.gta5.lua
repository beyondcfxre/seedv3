--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local loadedFiles = {}

local function loadDataFile(relPath)
    if loadedFiles[relPath] then
        return true
    end

    loadedFiles[relPath] = true

    local fullPath = ('%s/data/gta5/%s'):format(m:GetPath(), relPath)
    local source = LoadResourceFile(CURRENT_RESOURCE, fullPath)
    if not source then
        IO.Error(('admin: missing lazy data file %s'):format(fullPath))
        return false
    end

    local chunk, err = load(source, '@' .. fullPath, 't')
    if not chunk then
        IO.Error(('admin: failed to compile %s: %s'):format(fullPath, err))
        return false
    end

    chunk()
    return true
end

local function registerLazy(relPath, fnNames)
    for i = 1, #fnNames do
        local fnName = fnNames[i]
        m[fnName] = function(...)
            local stub = m[fnName]
            if not loadDataFile(relPath) or m[fnName] == stub then
                return nil
            end

            return m[fnName](...)
        end
    end
end

registerLazy('objects.lua', {
    'GetObjects',
    'GetObjectNameFromHash',
    'GetObjectsAlphabet',
    'GetObjectsByCategory',
})

registerLazy('particles.lua', {
    'GetParticles',
    'GetParticlesDictOrdered',
})

registerLazy('peds.lua', {
    'GetPeds',
    'GetPedNameFromHash',
    'GetPedsOrdered',
    'GetPedCategory',
})

registerLazy('animpostfx.lua', {
    'GetAnimPostfx',
})

registerLazy('vehicles.lua', {
    'GetVehicles',
})
