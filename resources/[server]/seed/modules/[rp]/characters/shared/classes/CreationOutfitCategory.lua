--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("characters")

local worldEditorMod = Modules.Get("world-editor")

local CreationOutfitCategory = Class.Define("CreationOutfitCategory", { extends = worldEditorMod.WorldNode, manual = true })

function CreationOutfitCategory.GetEditorFields()
    return {
        {
            name = "label",
            label = "editor_label_category_name",
            type = "string"
        }
    }
end

function CreationOutfitCategory.GetEditorProperties()
    return {
        label = i18n("node_type_creation_outfit_categories_label"),
        icon = "category",
        description = i18n("node_type_creation_outfit_categories_description")
    }
end

m.CreationOutfitCategory = CreationOutfitCategory
worldEditorMod.RegisterNodeType("creation-outfit-categories", CreationOutfitCategory, { serverOnly = true })
