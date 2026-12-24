--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('armories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicArmoryShop = Class.Define('PublicArmoryShop', { extends = worldEditorMod.WorldNode, manual = true })

function PublicArmoryShop.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'editor_label_seller_npc',
            type = 'node',
            nodeType = 'npcs',
        },
        {
            name = "categories",
            label = "editor_label_armory_catalog",
            help = "editor_help_armory_catalog",
            type = "weaponCategory",
            isArray = true,
            optional = true,
        },
        {
            name = "blip",
            label = "blip",
            type = "node",
            nodeType = "blips",
            optional = true,
        },
        {
            name = 'coords',
            label = 'editor_label_terminal_position',
            type = 'vector3',
            spawnPosition = true,
        },
        {
            name = 'gunPreviewCoords',
            label = 'editor_label_preview_position_2',
            type = 'vector3',
        },
        {
            name = 'canSellParachutes',
            label = 'editor_label_sells_parachutes',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'exclusiveParachutes',
            label = 'editor_label_sells_only_parachutes',
            help = 'editor_help_sells_only_parachutes',
            type = 'boolean',
            optional = true,
        },
        {
            name = "cashOnly",
            label = "editor_label_armory_cash_only",
            help = "editor_help_armory_cash_only",
            type = "boolean",
            optional = true,
        },
        {
            name = "licenseRequired",
            label = "editor_label_armory_permit_required",
            help = "editor_help_armory_permit_required",
            type = "boolean",
            optional = true,
        },
        {
            name = "sellsSuppressors",
            label = "editor_label_armory_sells_suppressors",
            type = "boolean",
            optional = true,
        },
        {
            name = "blockedComponents",
            label = "editor_label_forbidden_accessories",
            help = "editor_help_armory_forbidden_accessories",
            type = "string",
            isArray = true,
            optional = true,
        },
        {
            name = "blockedTints",
            label = "editor_label_forbidden_tints",
            help = "editor_help_armory_forbidden_tints",
            type = "string",
            isArray = true,
            optional = true,
        },
    }
end

function PublicArmoryShop.GetEditorProperties()
    return {
        label = i18n('gun_shop'),
        icon = 'gavel',
        description = i18n('node_type_armories_description')
    }
end

function PublicArmoryShop:HasCategory(categoryId)
    for i = 1, #self.categories do
        if self.categories[i] == categoryId then
            return true
        end
    end

    return false
end

local function toSet(names)
    local set = {}

    for i = 1, #names do
        set[names[i]] = true
    end

    return set
end

function PublicArmoryShop:GetBlockedComponents()
    return toSet(self.blockedComponents)
end

function PublicArmoryShop:GetBlockedTints()
    return toSet(self.blockedTints)
end

m.PublicArmoryShop = PublicArmoryShop
worldEditorMod.RegisterNodeType('armories', PublicArmoryShop)
