--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local eventsByType = {}
local truckModelHashes = {}

local function indexSettings()
    table.wipe(eventsByType)
    table.wipe(truckModelHashes)

    for key, eventCfg in pairs(CFG.Events or {}) do
        if type(eventCfg) == 'table' then
            local fireType = tonumber(eventCfg.fireType) or tonumber(key)

            if fireType then
                eventCfg.fireType = fireType
                eventsByType[fireType] = eventCfg
            end
        end
    end

    local waterCannon = CFG.WaterCannon or {}
    for _, model in ipairs(waterCannon.truckModels or {}) do
        local hash = type(model) == 'number' and model or GetHashKey(model)
        truckModelHashes[hash] = true
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Events', 'WaterCannon') then
        indexSettings()
    end
end)

function m.GetEventSettings(fireType)
    return eventsByType[fireType]
end

function m.GetAllEventSettings()
    return eventsByType
end

function m.IsWaterCannonTruckModel(modelHash)
    return truckModelHashes[modelHash] == true
end