--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local worldEditorMod = Modules.Get("world-editor")

local PublicBoardTable = m.PublicBoardTable

function PublicBoardTable.New(baseNode, gameType, coords, heading, mapBoard, mapBoardFlipped)
    local self = PublicBoardTable:Adopt(baseNode)
    self.gameType = gameType
    self.coords = coords
    self.heading = heading
    self.mapBoard = mapBoard
    self.mapBoardFlipped = mapBoardFlipped

    return self
end

function PublicBoardTable.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return PublicBoardTable.New(
        baseNode,
        clData.gameType,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil,
        clData.heading,
        clData.mapBoard,
        clData.mapBoardFlipped
    )
end
