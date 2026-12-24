--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

m.GameTypes = {
    CHESS = 1,
    CHECKERS = 2,
    OUIJA = 3,
    MONOPOLY = 4,
    CONNECT_FOUR = 5,
}

m.Colors = {
    WHITE = 1,
    BLACK = 2,
}

m.DuelActions = {
    MOVE = 1,
    RESIGN = 2,
    OFFER_DRAW = 3,
    ACCEPT_DRAW = 4,
}

m.GameEndReasons = {
    CHECKMATE = 1,
    STALEMATE = 2,
    INSUFFICIENT_MATERIAL = 3,
    FIFTY_MOVES = 4,
    NO_MOVES = 5,
    RESIGN = 6,
    DRAW_AGREED = 7,
    BANKRUPTCY = 8,
    PLAYER_LEFT = 9,
    NO_PROGRESS = 10,
    FOUR_IN_A_ROW = 11,
    BOARD_FULL = 12,
}

m.Errors = {
    UNKNOWN = 1,
    TOO_FAR = 2,
    NO_ITEM = 3,
    SEAT_TAKEN = 4,
    ALREADY_SEATED = 5,
    NOT_SEATED = 6,
    GAME_RUNNING = 7,
    NOT_ENOUGH_PLAYERS = 8,
    NOT_YOUR_TURN = 9,
    INVALID_MOVE = 10,
    NOT_OWNER = 11,
    BAD_SURFACE = 12,
    BUSY = 13,
}

m.EMPTY = 0

function m.MakePiece(color, kind)
    return kind + (color - 1) * 8
end

function m.PieceColor(piece)
    if piece == m.EMPTY then
        return nil
    end

    return piece > 8 and m.Colors.BLACK or m.Colors.WHITE
end

function m.PieceKind(piece)
    return piece > 8 and piece - 8 or piece
end

function m.OtherColor(color)
    return color == m.Colors.WHITE and m.Colors.BLACK or m.Colors.WHITE
end
