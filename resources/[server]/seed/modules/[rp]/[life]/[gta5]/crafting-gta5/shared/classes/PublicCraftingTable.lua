--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('crafting-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicCraftingTable = Class.Define('PublicCraftingTable', { extends = worldEditorMod.WorldNode, manual = true })

function PublicCraftingTable.GetEditorFields()
    return {
        { name = 'name', label = 'layouts.words.name', type = 'string' },
        { name = 'coords', label = 'editor_label_position', type = 'vector3' },
        { name = 'societies', label = 'editor_label_allowed_companies', type = 'society', isArray = true, optional = true },
        { name = 'recipes', label = 'recipes', type = 'craftingRecipe', isArray = true, optional = true },
        { name = 'linkedProperty', label = 'editor_label_linked_property', type = 'property', optional = true },
        { name = 'quick', label = 'editor_label_quick_craft', type = 'boolean', optional = true },
    }
end

function PublicCraftingTable.GetEditorProperties()
    return {
        label = i18n('node_type_crafting_tables_label'),
        icon = 'construction',
        description = i18n('node_type_crafting_tables_description')
    }
end

m.PublicCraftingTable = PublicCraftingTable
worldEditorMod.RegisterNodeType('crafting-tables', PublicCraftingTable)
