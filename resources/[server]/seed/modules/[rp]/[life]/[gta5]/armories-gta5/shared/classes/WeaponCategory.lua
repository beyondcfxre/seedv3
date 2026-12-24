--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('armories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local WeaponCategory = Class.Define('WeaponCategory', { extends = worldEditorMod.WorldNode, manual = true })

function WeaponCategory.GetEditorFields()
    return {
        {
            name = 'label',
            label = 'editor_label_category_name',
            type = 'string',
        },
        {
            name = 'brand',
            label = 'editor_label_brand',
            type = 'string',
            optional = true,
        },
        {
            name = 'isWeaponCategory',
            label = 'weapon_category',
            type = 'boolean',
            optional = true,
            default = true,
        },
        {
            name = 'isAmmoCategory',
            label = 'editor_label_ammo_category',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'licenseRequired',
            label = 'editor_label_weapon_permit_required',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'items',
            label = 'editor_label_objects_for_sale',
            type = 'group',
            isArray = true,
            optional = true,
            fields = {
                { name = 'item', label = 'object', type = 'weapon' },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
                { name = 'fov', label = 'editor_label_preview_fov', type = 'number', optional = true },
            },
        },
    }
end

function WeaponCategory.GetEditorProperties()
    return {
        label = i18n('weapon_category'),
        icon = 'category',
        description = i18n('node_type_weapon_categories_description')
    }
end

function WeaponCategory:GetItem(itemName)
    for i = 1, #self.items do
        if self.items[i].item == itemName then
            return self.items[i]
        end
    end

    return nil
end

m.WeaponCategory = WeaponCategory
worldEditorMod.RegisterNodeType('weapon-categories', WeaponCategory)
