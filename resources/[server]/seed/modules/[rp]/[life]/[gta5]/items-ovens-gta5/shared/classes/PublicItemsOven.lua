--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("items-ovens-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicItemsOven = Class.Define("PublicItemsOven", { extends = worldEditorMod.WorldObject, manual = true })

function PublicItemsOven.GetEditorFields()
    return {
        {
            name = "coords",
            label = "editor_label_object_coordinates",
            type = "vector4",
            spawnPosition = true,
            placement = { type = "object" },
        },
        { name = "societies", label = "editor_label_allowed_companies", type = "society", isArray = true, minItems = 1 },
    }
end

function PublicItemsOven.GetEditorProperties()
    return {
        label = i18n("node_type_items_ovens_label"),
        icon = "local_fire_department",
        markerStyle = "entity",
        description = i18n("node_type_items_ovens_description")
    }
end

m.PublicItemsOven = PublicItemsOven
worldEditorMod.RegisterNodeType("items-ovens", PublicItemsOven)
