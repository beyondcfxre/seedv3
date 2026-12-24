--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('characters')

local function getWorldEditor()
    return Modules.Get('world-editor')
end

local function toModelHash(value)
    if type(value) == 'number' then
        return value
    end

    if type(value) == 'string' and value ~= '' then
        return GetHashKey(value)
    end

    return 0
end

local function nodeOrder(node)
    return tonumber(node.position) or tonumber(node.order) or 0
end

local function sortOutfits(a, b)
    if a.isDefault ~= b.isDefault then
        return a.isDefault == true
    end

    return (a.label or ''):lower() < (b.label or ''):lower()
end

function m.GetCreationOutfitCollections(model)
    local worldEditor = getWorldEditor()

    if not worldEditor or not worldEditor.GetNodeManager then
        return {}
    end

    local outfitManager = worldEditor.GetNodeManager('creation-outfits')

    if not outfitManager or not outfitManager.GetAllNodes then
        return {}
    end

    local categoryManager = worldEditor.GetNodeManager('creation-outfit-categories')
    local categories = {}

    if categoryManager and categoryManager.GetAllNodes then
        for id, category in pairs(categoryManager:GetAllNodes()) do
            categories[id] = {
                label = category.label or 'Outfits',
                order = nodeOrder(category),
                outfits = {},
            }
        end
    end

    for _, node in pairs(outfitManager:GetAllNodes()) do
        local outfit = node.outfit

        if type(outfit) == 'table' and toModelHash(node.model) == model then
            local categoryKey = node.category or '__default'
            local category = categories[categoryKey]

            if not category then
                category = { label = 'Outfits', order = 999, outfits = {} }
                categories[categoryKey] = category
            end

            category.outfits[#category.outfits + 1] = {
                id = node.id,
                label = node.label or 'Outfit',
                isDefault = node.isDefault == true,
                outfit = {
                    components = outfit.components or {},
                    props = outfit.props or {},
                },
            }
        end
    end

    local collections = {}

    for _, category in pairs(categories) do
        if #category.outfits > 0 then
            table.sort(category.outfits, sortOutfits)

            collections[#collections + 1] = {
                label = category.label,
                order = category.order,
                outfits = category.outfits,
            }
        end
    end

    table.sort(collections, function(a, b)
        if a.order ~= b.order then
            return a.order < b.order
        end

        return (a.label or ''):lower() < (b.label or ''):lower()
    end)

    return collections
end
