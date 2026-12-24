--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("shooting-range-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicShootingRange = Class.Define("PublicShootingRange", { extends = worldEditorMod.WorldNode, manual = true })

function PublicShootingRange.GetEditorFields()
    return {
        {
            name = "center",
            label = "editor_label_room_center",
            type = "vector3",
            spawnPosition = true,
        },
        {
            name = "promptOffset",
            label = "editor_label_prompt_position_from_the_booth",
            help = "editor_help_x_to_its_right_y_towards_its_front_z_up",
            type = "vector3",
            relative = true,
            optional = true,
        },
        {
            name = "lanes",
            label = "editor_label_shooting_lanes",
            type = "group",
            isArray = true,
            fields = {
                { name = "terminal", label = "editor_label_terminal_position", type = "vector3" },
                { name = "firing", label = "editor_label_firing_spot", type = "vector3" },
                { name = "targets", label = "editor_label_target_slots", type = "vector4", isArray = true, minItems = 1 },
                { name = "rest", label = "editor_label_carriages_rest_line", type = "vector3" },
                { name = "moveDistance", label = "editor_label_moving_targets_distance_m", type = "number", optional = true, min = 0.0, max = 3.0 },
            },
        },
    }
end

function PublicShootingRange.GetEditorProperties()
    return {
        label = i18n("shooting_range"),
        icon = "my_location",
        description = i18n("node_type_shooting_ranges_description"),
    }
end

m.PublicShootingRange = PublicShootingRange
worldEditorMod.RegisterNodeType("shooting-ranges", PublicShootingRange)
