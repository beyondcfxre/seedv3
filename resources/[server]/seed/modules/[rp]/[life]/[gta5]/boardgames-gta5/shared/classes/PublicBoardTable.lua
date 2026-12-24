--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicBoardTable = Class.Define("PublicBoardTable", { extends = worldEditorMod.WorldNode, manual = true })

function PublicBoardTable.GetEditorFields()
    return {
        {
            name = "gameType",
            label = "editor_label_game",
            type = "number",
            default = m.GameTypes.CHESS,
            options = {
                { label = "editor_label_chess", value = m.GameTypes.CHESS },
                { label = "editor_label_checkers", value = m.GameTypes.CHECKERS },
                { label = "editor_label_ouija_board", value = m.GameTypes.OUIJA },
                { label = "editor_label_monopoly", value = m.GameTypes.MONOPOLY },
                { label = "editor_label_connect4", value = m.GameTypes.CONNECT_FOUR },
            },
        },
        {
            name = "coords",
            label = "editor_label_board_position",
            type = "vector3",
            spawnPosition = true,
            help = "editor_help_board_position",
        },
        {
            name = "heading",
            label = "editor_label_heading",
            type = "number",
            min = 0,
            max = 360,
            default = 0.0,
        },
        {
            name = "mapBoard",
            label = "editor_label_map_board",
            type = "boolean",
            optional = true,
            help = "editor_help_map_board",
        },
        {
            name = "mapBoardFlipped",
            label = "editor_label_map_board_flipped",
            type = "boolean",
            optional = true,
            help = "editor_help_map_board_flipped",
        },
    }
end

function PublicBoardTable.GetEditorProperties()
    return {
        label = i18n("node_type_boardgames_tables_label"),
        icon = "extension",
        description = i18n("node_type_boardgames_tables_description"),
    }
end

m.PublicBoardTable = PublicBoardTable
worldEditorMod.RegisterNodeType("boardgames-tables", PublicBoardTable)
