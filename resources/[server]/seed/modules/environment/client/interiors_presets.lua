--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('environment')

local function unloadInteriorPreset(interior, presetId)
    local gameInteriorId = GetInteriorAtCoords(interior.coords.x, interior.coords.y, interior.coords.z)

    if not IsValidInterior(gameInteriorId) then
        return
    end

    local preset = interior.presets[presetId]

    for i = 1, #preset.entitySets do
        local entitySet = preset.entitySets[i]

        if entitySet.enable then
            DisableInteriorProp(gameInteriorId, entitySet.name)
        end
    end

    RefreshInterior(gameInteriorId)
end

local function loadInteriorPreset(interior, presetId)
    local gameInteriorId = GetInteriorAtCoords(interior.coords.x, interior.coords.y, interior.coords.z)

    if not IsValidInterior(gameInteriorId) then
        return
    end

    local preset = interior.presets[presetId]

    for i = 1, #preset.entitySets do
        local entitySet = preset.entitySets[i]

        if entitySet.enable then
            EnableInteriorProp(gameInteriorId, entitySet.name)

            if entitySet.color then
                SetInteriorPropColor(gameInteriorId, entitySet.name, entitySet.color)
            end
        else
            DisableInteriorProp(gameInteriorId, entitySet.name)
        end
    end

    RefreshInterior(gameInteriorId)
end

m:Thread(function()
    while GlobalState.InteriorsPresets == nil do
        Wait(0)
    end

    local interiorsPresets = GlobalState.InteriorsPresets

    for i = 1, #m.InteriorsPresets do
        local interior = m.InteriorsPresets[i]
        if not interior.ipl or not interior.coords then
            print(('^1Error while loading interior %s.'):format(i))
            goto continue
        end

        RequestIpl(interior.ipl)

        if interior.defaultPreset then
            local currentPresetId = interiorsPresets[interior.id]
            if not currentPresetId then
                currentPresetId = interior.defaultPreset
                interiorsPresets[interior.id] = currentPresetId
            end

            loadInteriorPreset(interior, currentPresetId)
        end

        :: continue ::
    end

    AddStateBagChangeHandler('InteriorsPresets', 'global', function(bagName, key, value)
        local oldInteriorsPresets = interiorsPresets
        interiorsPresets = value

        for interiorId, presetId in pairs(oldInteriorsPresets) do
            local interior = m.GetInterior(interiorId)

            if interior then
                unloadInteriorPreset(interior, presetId)
            end
        end

        for interiorId, presetId in pairs(value) do
            local interior = m.GetInterior(interiorId)

            if interior then
                loadInteriorPreset(interior, presetId)
            end
        end
    end)
end)