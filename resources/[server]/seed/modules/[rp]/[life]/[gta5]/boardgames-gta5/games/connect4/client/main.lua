--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local ConnectFour = m.ConnectFour
local ClientDuel = m.ClientDuel
local ACTIONS <const> = m.DuelActions
local WHITE <const> = m.Colors.WHITE
local BLACK <const> = m.Colors.BLACK

local DISC_MODELS <const> = { [WHITE] = "sd_bg_c4_red", [BLACK] = "sd_bg_c4_yellow" }
local COLS <const> = ConnectFour.COLS
local CELL <const> = 0.04
local BOTTOM <const> = 0.022
local TOP <const> = BOTTOM + ConnectFour.ROWS * CELL
local DROP_FROM <const> = TOP + 0.035
local FACE <const> = 0.0085
local FALL_SPEED <const> = 0.0012
local RELEASE_DURATION <const> = 250
local SEND_COOLDOWN <const> = 1500
local HOVER_KEY <const> = "hover"
local VIEW_DISTANCE <const> = 0.7
local VIEW_PITCH <const> = 15.0
local VIEW_HEIGHT <const> = 0.15

local DISCS_PER_SIDE <const> = COLS * ConnectFour.ROWS // 2
local DISC_THICKNESS <const> = 0.0065
local DISC_FLAT <const> = vec3(0.0, 90.0, 0.0)
local STOCK_SPOTS <const> = { [WHITE] = vec3(-0.035, 0.19, 0.0), [BLACK] = vec3(0.035, -0.19, 0.0) }

local HOLE <const> = 0.0155
local RING_SEGMENTS <const> = 24
local COLOR_LANDING <const> = { [WHITE] = { 215, 30, 35, 130 }, [BLACK] = { 245, 200, 20, 130 } }
local COLOR_LANDING_RING <const> = { 255, 255, 255, 150 }
local COLOR_LINE <const> = { 255, 215, 60, 230 }

local game = m.Game(m.GameTypes.CONNECT_FOUR)

local function dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

local function columnY(col)
    return (col - (COLS - 1) / 2) * CELL
end

local function cellPos(cell)
    return vec3(0.0, columnY(cell % COLS), BOTTOM + (cell // COLS + 0.5) * CELL)
end

local function desired(tbl, board)
    local pieces = {}
    local played = { [WHITE] = 0, [BLACK] = 0 }

    for cell = 0, COLS * ConnectFour.ROWS - 1 do
        local color = board[cell + 1]

        if color ~= m.EMPTY then
            played[color] += 1
            pieces[ClientDuel.SquareKey(cell)] = { model = DISC_MODELS[color], pos = cellPos(cell), heading = 0.0 }
        end
    end

    for color, spot in pairs(STOCK_SPOTS) do
        local base = tbl.pieces:OnSurface(spot)

        for index = 1, DISCS_PER_SIDE - played[color] do
            local pos = base + vec3(0.0, 0.0, (index - 0.5) * DISC_THICKNESS)

            pieces[("stock:%d:%d"):format(color, index)] = { model = DISC_MODELS[color], pos = pos, heading = 0.0, rotation = DISC_FLAT }
        end
    end

    return pieces
end

local function release(tbl, wanted)
    local set = tbl.pieces
    local released = {}

    for _, key in ipairs(set:Keys()) do
        local object = set:Get(key)

        if key:find("^sq:") then
            local outKey = "out:" .. key

            ClientDuel.Rekey(tbl, key, outKey)
            set:Move(outKey, vec3(object.pos.x, object.pos.y, 0.005), 0.0, RELEASE_DURATION, 0.0)
            wanted[outKey] = { model = object.model, pos = object.pos, heading = 0.0 }
            released[#released + 1] = outKey
        end
    end

    if #released == 0 then
        return
    end

    m.PlayTableSound(tbl, "c4_release")

    SetTimeout(RELEASE_DURATION, function()
        for _, key in ipairs(released) do
            set:Remove(key)
        end
    end)
end

local function drop(tbl, move)
    local set = tbl.pieces
    local key = ClientDuel.SquareKey(move.to)
    local pos = cellPos(move.to)
    local held = set:Get(HOVER_KEY)

    if held and held.model == DISC_MODELS[move.color] and math.abs(held.pos.y - pos.y) < 0.001 then
        ClientDuel.Rekey(tbl, HOVER_KEY, key)
    else
        set:Spawn(key, DISC_MODELS[move.color], vec3(0.0, pos.y, DROP_FROM), 0.0)
    end

    local duration = math.floor((set:Get(key).pos.z - pos.z) / FALL_SPEED)

    set:Move(key, pos, 0.0, duration, 0.0)
    SetTimeout(math.max(0, duration - 60), function()
        m.PlayTableSound(tbl, "c4_drop")
    end)
end

local function hoveredColumn(board)
    local cursorX, cursorY = GetNuiCursorPosition()
    local width, height = GetActiveScreenResolution()
    local origin, ray = GAME.ScreenPositionToCameraRay(cursorX / width, cursorY / height)
    local center = GetEntityCoords(board)
    local normal = GetOffsetFromEntityInWorldCoords(board, 1.0, 0.0, 0.0) - center
    local denom = dot(ray, normal)

    if math.abs(denom) < 1e-4 then
        return nil
    end

    local t = dot(center - origin, normal) / denom
    if t <= 0 then
        return nil
    end

    local hit = origin + ray * t
    local point = GetOffsetFromEntityGivenWorldCoords(board, hit.x, hit.y, hit.z)
    local col = math.floor(point.y / CELL + COLS / 2)

    if col < 0 or col >= COLS or point.z < BOTTOM or point.z > DROP_FROM + CELL then
        return nil
    end

    return col
end

local function drawTriangle(a, b, c, color)
    local r, g, bl, al = color[1], color[2], color[3], color[4]

    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, r, g, bl, al)
    DrawPoly(a.x, a.y, a.z, c.x, c.y, c.z, b.x, b.y, b.z, r, g, bl, al)
end

local function drawRing(tbl, face, cell, inner, outer, color)
    local board, pos = tbl.entity, cellPos(cell)
    local lastIn, lastOut

    for i = 0, RING_SEGMENTS do
        local angle = i / RING_SEGMENTS * 2 * math.pi
        local dy, dz = math.cos(angle), math.sin(angle)
        local pointIn = GetOffsetFromEntityInWorldCoords(board, face, pos.y + dy * inner, pos.z + dz * inner)
        local pointOut = GetOffsetFromEntityInWorldCoords(board, face, pos.y + dy * outer, pos.z + dz * outer)

        if lastIn then
            drawTriangle(lastIn, lastOut, pointOut, color)

            if inner > 0 then
                drawTriangle(lastIn, pointOut, pointIn, color)
            end
        end

        lastIn, lastOut = pointIn, pointOut
    end
end

ClientDuel.Define(game, {
    BotMove = m.ConnectFourBotMove,
    BotDepthSetting = "ConnectFourBotDepth",
    ColorNames = { [WHITE] = "red", [BLACK] = "yellow" },

    Render = function(tbl, state, event)
        local board = state and state.board or ConnectFour.New().board
        local wanted = desired(tbl, board)

        if event and event.started then
            release(tbl, wanted)
        end

        if event and event.move and state then
            drop(tbl, event.move)
        end

        ClientDuel.Reconcile(tbl, wanted)
    end,
})

game:Define("ViewSide", function(_, seat)
    return seat == WHITE and 90.0 or -90.0, VIEW_DISTANCE, VIEW_PITCH, VIEW_HEIGHT
end)

game:Define("LeaveView", function(tbl)
    tbl.pieces:Remove(HOVER_KEY)
end)

game:Define("Frame", function(tbl, seat)
    local data = tbl.data
    local state = data.running and data.state or tbl.lastState

    if not state or not seat then
        return
    end

    local face = seat == WHITE and -FACE or FACE
    local last = state.lastMove

    for _, cell in ipairs(last and last.line or {}) do
        drawRing(tbl, face, cell, HOLE, HOLE + 0.004, COLOR_LINE)
    end

    local sent = tbl.c4Sent
    local waiting = sent and sent.sync == data.syncId and GetGameTimer() - sent.at < SEND_COOLDOWN
    local col = data.running and state.turn == seat and not waiting and not m.hudHovered and hoveredColumn(tbl.entity)

    if not col or not ConnectFour.CanPlay(state, col) then
        tbl.pieces:Remove(HOVER_KEY)
        return
    end

    local landing = ConnectFour.Cell(col, state.heights[col + 1])

    drawRing(tbl, face, landing, 0.0, HOLE, COLOR_LANDING[seat])
    drawRing(tbl, face, landing, HOLE, HOLE + 0.0025, COLOR_LANDING_RING)
    tbl.pieces:Spawn(HOVER_KEY, DISC_MODELS[seat], vec3(0.0, columnY(col), DROP_FROM), 0.0)

    if m.View.BoardClicked() then
        tbl.c4Sent = { sync = data.syncId, at = GetGameTimer() }
        tbl:Action(ACTIONS.MOVE, col, col)
    end
end)
