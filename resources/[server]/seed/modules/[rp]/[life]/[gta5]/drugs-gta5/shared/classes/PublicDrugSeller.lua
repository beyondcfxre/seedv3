--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDrugSeller = Class.Define('PublicDrugSeller', { extends = worldEditorMod.WorldNode, manual = true })

function PublicDrugSeller.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_seller_coordinates',
            type = 'vector4',
            placement = {
                type = 'ped',
                modelField = 'models'
            }
        },
        {
            name = 'models',
            label = 'editor_label_possible_models',
            help = 'editor_help_a_model_is_randomly_chosen_at_each_spawn',
            type = 'pedModel',
            isArray = true,
        },
    }
end

function PublicDrugSeller.GetEditorProperties()
    return {
        label = i18n('seed_seller'),
        icon = 'spa',
        description = i18n('node_type_drug_sellers_description')
    }
end

m.PublicDrugSeller = PublicDrugSeller
worldEditorMod.RegisterNodeType('drug-sellers', PublicDrugSeller)
