--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('laboratories-gta5')
local CFG = m:CFG()

local eco = Modules.Get('economy')

local worldEditorMod = Modules.Get('world-editor')

local materialsByItem = {}
local materialsList = {}

local function indexSettings()
    table.wipe(materialsByItem)
    table.wipe(materialsList)

    for key, material in pairs(CFG.DeliveryItems or {}) do
        if type(material) == 'table' then
            material.item = material.item or (type(key) == 'string' and key or nil)

            if material.item then
                material.name = material.name or material.item
                materialsByItem[material.item] = material
                materialsList[#materialsList + 1] = material
            end
        end
    end

    table.sort(materialsList, function(a, b)
        return tostring(a.item) < tostring(b.item)
    end)
end

indexSettings()

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'DeliveryItems') then
        indexSettings()
    end
end)

worldEditorMod.BindSettingsItems('laboratories-gta5', function()
    local items = {}

    for key, material in pairs(CFG.DeliveryItems or {}) do
        items[material.item or key] = {
            label = material.name,
            icon = material.icon,
            weight = material.weight,
            description = material.description,
        }
    end

    return items
end)

function m.GetMaterial(itemName)
    return materialsByItem[itemName]
end

function m.GetMaterials()
    return materialsList
end

function m.CalculateDeliveryPrice(materials)
    local totalPrice = 0

    for itemName, amount in pairs(materials) do
        local material = materialsByItem[itemName]

        if material and amount >= 1 then
            totalPrice += (amount * material.price)
        end
    end

    return eco.SA(totalPrice, eco.AT.LIFE_COSTS)
end
