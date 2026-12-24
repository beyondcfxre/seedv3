--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("paintball-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicPaintballArena = Class.Define('PublicPaintballArena', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPaintballArena.GetEditorFields()
    return {
        {
            name = "npc",
            label = 'editor_label_organizer_npc',
            type = "node",
            nodeType = "npcs"
        },
        {
            name = "teams",
            label = 'editor_label_teams',
            type = "group",
            isArray = true,
            fields = {
                { name = "label", label = 'layouts.words.name', type = "string" },
                { name = "color", label = 'editor_label_paint_color', type = "color" },
                { name = "spawns", label = 'editor_label_spawn_points', type = "vector4", isArray = true }
            }
        },
        {
            name = "exitPoint",
            label = 'editor_label_exit_point',
            help = 'editor_help_paintball_exit_point',
            type = "vector4",
            optional = true
        },
        {
            name = "weapons",
            label = 'markers',
            help = 'editor_help_the_first_in_the_list_is_the_default_marker',
            type = "weapon",
            isArray = true
        },
        {
            name = "roundDuration",
            label = 'editor_label_round_duration_seconds',
            type = "number",
            min = 10,
            default = 180
        },
        {
            name = "maxRounds",
            label = 'editor_label_maximum_number_of_rounds',
            type = "number",
            min = 1,
            default = 3
        },
        {
            name = "outfits",
            label = 'outfits',
            type = "group",
            isArray = true,
            optional = true,
            fields = {
                { name = "model", label = 'editor_label_player_model', type = "pedModel" },
                { name = "mask", label = 'mask', type = "number", min = 0 },
                { name = "maskTexture", label = 'editor_label_mask_texture', type = "number", min = 0 },
                { name = "kevlar", label = 'editor_label_vest', type = "number", min = 0 },
                { name = "kevlarTexture", label = 'editor_label_vest_texture', type = "number", min = 0 }
            }
        }
    }
end

function PublicPaintballArena.GetEditorProperties()
    return {
        label = i18n('node_type_paintball_arenas_label'),
        icon = "sports_esports",
        description = i18n('node_type_paintball_arenas_description')
    }
end

function PublicPaintballArena:GetTeamColor(teamIndex)
    local hex = self.teams[teamIndex].color

    return { tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16) }
end

function PublicPaintballArena:GetExitPoint()
    return self.exitPoint or m.DefaultExitPoint
end

function PublicPaintballArena:HasWeapon(weaponHash)
    for i = 1, #self.weapons do
        if ujoaat(self.weapons[i]) == weaponHash & 0xFFFFFFFF then
            return true
        end
    end

    return false
end

m.PublicPaintballArena = PublicPaintballArena
worldEditorMod.RegisterNodeType("paintball-arenas", PublicPaintballArena)
