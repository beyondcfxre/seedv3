--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('environment')
if not m then
    return
end

local PRESET_COLLECTION <const> = 'environment_interiors'
local currentPresets = {}

function m.GetInteriorPreset(interiorId)
    return currentPresets[interiorId]
end

function m.GetInteriorPresets()
    return currentPresets
end

function m.SetInteriorPreset(interiorId, presetId)
    local interior = m.GetInterior and m.GetInterior(interiorId)

    if not interior or not interior.presets or not interior.presets[presetId] then
        return false
    end

    currentPresets[interiorId] = {
        interiorId = interiorId,
        presetId = presetId,
        updatedAt = os.time(),
    }

    DB.Set(PRESET_COLLECTION, interiorId, currentPresets[interiorId])

    local playerIds = {}
    for source in pairs(SEED.GetPlayers()) do
        playerIds[#playerIds + 1] = source
    end

    m:EmitClients('interiors:preset', playerIds, interiorId, presetId)

    return true
end

CreateThread(function()
    Wait(0)

    for interiorId, document in pairs(DB.All(PRESET_COLLECTION)) do
        if document and document.presetId then
            currentPresets[interiorId] = document
        end
    end
end)
