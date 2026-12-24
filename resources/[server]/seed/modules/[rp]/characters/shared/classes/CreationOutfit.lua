--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("characters")

local worldEditorMod = Modules.Get("world-editor")

local CreationOutfit = Class.Define("CreationOutfit", { extends = worldEditorMod.WorldNode, manual = true })

function CreationOutfit.GetEditorFields()
    return {
        {
            name = "model",
            label = "editor_label_outfit_gender",
            type = "string",
            options = {
                { label = "editor_label_man", value = "mp_m_freemode_01" },
                { label = "editor_label_woman", value = "mp_f_freemode_01" }
            }
        },
        {
            name = "label",
            label = "editor_label_outfit_name",
            type = "string"
        },
        {
            name = "category",
            label = "category",
            type = "creationOutfitCategory"
        },
        {
            name = "isDefault",
            label = "editor_label_outfit_default",
            type = "boolean",
            optional = true
        },
        {
            name = "outfit",
            label = "editor_label_outfit",
            type = "pedOutfit",
            modelField = "model",
            default = { components = {}, props = {} }
        }
    }
end

function CreationOutfit.GetEditorProperties()
    return {
        label = i18n("node_type_creation_outfits_label"),
        icon = "checkroom",
        description = i18n("node_type_creation_outfits_description")
    }
end

m.CreationOutfit = CreationOutfit
worldEditorMod.RegisterNodeType("creation-outfits", CreationOutfit, { serverOnly = true })
