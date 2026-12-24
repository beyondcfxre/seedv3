--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local clothesShopsMod = Modules.Get('clothes-shops-gta5')

local JobJewelry = Class.Define('JobJewelry', { extends = m.WorldJob, manual = true })

function JobJewelry.GetEditorFields()
    return m.WorldJob.MergeFields({
        {
            name = "clothesShop",
            label = "editor_label_private_shop",
            type = "node",
            nodeType = "clothes-shops",
            optional = true,
            section = "editor_section_shop",
        },
    })
end

function JobJewelry.GetEditorProperties()
    return {
        label = i18n('node_type_jewelry_label'),
        icon = 'diamond',
        description = i18n('node_type_jewelry_description')
    }
end

m.JobJewelry = JobJewelry
worldEditorMod.RegisterNodeType('jewelry', JobJewelry)
