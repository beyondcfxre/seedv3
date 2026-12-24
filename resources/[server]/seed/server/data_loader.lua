--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SEED.Data = SEED.Data or {}

function SEED.GetData(resourceName, fileType)
    local resourceData = SEED.Data[resourceName]
    return resourceData and resourceData[fileType] or nil
end

local function loadCoreJson(filePath)
    local content = LoadResourceFile(CURRENT_RESOURCE, filePath)

    if not content then
        return nil
    end

    local ok, decoded = pcall(json.decode, content)

    if not ok or type(decoded) ~= 'table' then
        IO.Warn(('data_loader: %s is not valid JSON'):format(filePath))
        return nil
    end

    return decoded
end

local CORE_DATA <const> = {
    vehicles = 'shared/data/gta5/vehicles.json',
    weapons = 'shared/data/gta5/weapons.json',
    masks = 'shared/data/gta5/masks.json',
}

CreateThread(function()
    local resourceData = SEED.Data[CURRENT_RESOURCE] or {}
    SEED.Data[CURRENT_RESOURCE] = resourceData

    for fileType, filePath in pairs(CORE_DATA) do
        local content = loadCoreJson(filePath)

        if content then
            resourceData[fileType] = content
        end
    end

    IO.Debug('data_loader: core data files loaded')
end)
