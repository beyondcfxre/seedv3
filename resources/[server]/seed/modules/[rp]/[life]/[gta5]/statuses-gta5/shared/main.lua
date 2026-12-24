--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')

local CFG = m:CFG()

function m.MakeDefaultDrinkAnim(propModel, offset, rotation, boneTag)
    return {
        dict = 'mp_player_intdrink',
        name = 'loop_bottle',
        flag = 49,
        minDuration = 5000,
        prop = { model = propModel or `ba_prop_club_water_bottle`, options = { offset = offset or vec3(-0.000, -0.039, -0.137), rotation = rotation or vec3(-11.476, -15.121, -141.350), boneTag = boneTag or 0x67F4 } },
    }
end

function m.MakeDefaultEatAnim(propModel, offset, rotation, boneTag)
    return {
        dict = 'mp_player_inteat@burger',
        name = 'mp_player_int_eat_burger',
        flag = 49,
        minDuration = 5000,
        prop = { model = propModel or `prop_cs_burger_01`, options = { offset = offset or vec3(0.093, 0.055, 0.024), rotation = rotation or vec3(-47.998, -152.740, 91.155), boneTag = boneTag or 0x8CBD } },
    }
end

m.HEALTH_STATUS = 'health'
m.IsHealthStatusEnabled = GlobalCFG.Statuses.life == nil

function m.GetConsumableStatusTypes()
    local types = {}

    for statusType in pairs(GlobalCFG.Statuses) do
        types[#types + 1] = statusType
    end

    table.sort(types)

    if m.IsHealthStatusEnabled then
        types[#types + 1] = m.HEALTH_STATUS
    end

    return types
end

function m.NormalizeConsumableStatuses(statusList)
    if not statusList then
        return {}
    end

    if type(statusList[1]) == 'string' then
        return { statusList }
    end

    return statusList
end

function m.GetConsumableHealthGain(statusList)
    local gain = 0

    for _, status in ipairs(m.NormalizeConsumableStatuses(statusList)) do
        if status[1] == m.HEALTH_STATUS then
            gain = gain + (tonumber(status[2]) or 0)
        end
    end

    return gain
end

local consumables = {}

function m.GetConsumableStatuses(itemName)
    local consumable = consumables[itemName]
    if not consumable or not consumable.statuses then
        return nil
    end

    local statusList = consumable.statuses
    if type(statusList[1]) == "string" then
        return { statusList[1] }
    end

    local names = {}
    for i = 1, #statusList do
        names[i] = statusList[i][1]
    end

    return names
end
m.ConsumablesAnimsPresets = {
    [m.ConsumablesAnimPresets.EAT] = function(consumableModel)
        return m.MakeDefaultEatAnim(consumableModel)
    end,
    [m.ConsumablesAnimPresets.DRINK] = function(consumableModel)
        return m.MakeDefaultDrinkAnim(consumableModel)
    end
}

m:LoadConfigs({
    MakeDefaultEatAnim = m.MakeDefaultEatAnim,
    MakeDefaultDrinkAnim = m.MakeDefaultDrinkAnim,
    ConsumablesAnimPresets = m.ConsumablesAnimPresets,
})

function m.GetConsumableObjectModel(itemName, objectModel)
    if objectModel then
        return objectModel
    end

    local inventory = Modules.Get('inventory')
    return inventory and inventory.GetItemOwnObjectModel(itemName) or nil
end

function m.MakeCustomAnim(custom, itemName, objectModel)
    local prop = custom.prop
    local hasPlacement = prop and prop.offset and prop.rotation
    local model = hasPlacement and (m.GetConsumableObjectModel(itemName, objectModel) or prop.model)

    return {
        dict = custom.dict,
        name = custom.name,
        flag = custom.flag,
        minDuration = custom.minDuration,
        prop = model and {
            model = model,
            options = {
                offset = vec3(prop.offset.x, prop.offset.y, prop.offset.z),
                rotation = vec3(prop.rotation.x, prop.rotation.y, prop.rotation.z),
                boneTag = prop.boneTag,
            },
        } or nil,
    }
end

function m.GetConsumable(itemName)
    return consumables[itemName]
end

function m.GetConsumables()
    return consumables
end

function m.SetAdditionalConsumable(itemName, consumableCfg)
    consumables[itemName] = consumableCfg
end
