--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local BoardTable = {}
BoardTable.__index = BoardTable

local PROMPT_OFFSET <const> = vec3(0.0, 0.0, 0.12)

local ERROR_KEYS <const> = {
    [m.Errors.TOO_FAR] = "boardgames_err_too_far",
    [m.Errors.NO_ITEM] = "boardgames_err_no_item",
    [m.Errors.SEAT_TAKEN] = "boardgames_err_seat_taken",
    [m.Errors.ALREADY_SEATED] = "boardgames_err_already_seated",
    [m.Errors.NOT_SEATED] = "boardgames_err_not_seated",
    [m.Errors.GAME_RUNNING] = "boardgames_err_game_running",
    [m.Errors.NOT_ENOUGH_PLAYERS] = "boardgames_err_not_enough_players",
    [m.Errors.NOT_YOUR_TURN] = "boardgames_err_not_your_turn",
    [m.Errors.INVALID_MOVE] = "boardgames_err_invalid_move",
    [m.Errors.NOT_OWNER] = "boardgames_err_not_owner",
    [m.Errors.BAD_SURFACE] = "boardgames_err_bad_surface",
    [m.Errors.BUSY] = "boardgames_err_busy",
}

function m.NotifyError(errorCode, game)
    if not errorCode then
        return
    end

    local key = game and game:Call("ErrorKey", errorCode) or ERROR_KEYS[errorCode] or "boardgames_err_unknown"

    GAME.Notification(i18n(key))
end

function BoardTable.New(id, data)
    local self = setmetatable({ id = id, game = m.Game(data.type), data = data }, BoardTable)

    self:Load()

    return self
end

function BoardTable:Load()
    local data = self.data
    local freeModel = GAME.RequestModel(self.game.board)

    self.entity = CreateObjectNoOffset(joaat(self.game.board), data.coords.x, data.coords.y, data.coords.z, false, false, false)
    freeModel()
    SetEntityHeading(self.entity, data.heading)

    if data.normal then
        GAME.AlignEntityToNormal(self.entity, data.normal)
    end

    FreezeEntityPosition(self.entity, true)

    if data.mapBoardSize then
        self:FitMapBoard(data.mapBoardSize)
    elseif self.game.scale then
        self.scale = self.game.scale
        m.ScaleEntity(self.entity, vec3(self.scale, self.scale, self.scale))
    end

    self.pieces = m.PieceSet.New(self.entity, self.scale, data.mapBoardSize and m.Grid.Top, data.normal and data.heading, data.normal)
    self:CreatePrompt()
    self.game:Call("Load", self)
    self.game:Call("Update", self, data)
    m.RunBot(self)
end

function BoardTable:FitMapBoard(size)
    local scale = math.min(size.x / m.Grid.Width, math.abs(size.y) / m.Grid.Length)
    local coords = self.data.coords

    self.scale = scale

    SetEntityVisible(self.entity, false, false)
    SetEntityCollision(self.entity, false, false)
    SetEntityCoordsNoOffset(self.entity, coords.x, coords.y, coords.z - m.Grid.Top * scale, false, false, false)
    m.ScaleEntity(self.entity, vec3(size.x / m.Grid.Width, size.y / m.Grid.Length, scale))
end

function BoardTable:Unload()
    if m.activeTable == self then
        m.LeaveView()
    end

    if m.lobbyTable == self then
        m.CloseLobby()
    end

    self.game:Call("Unload", self)
    self.pieces:Clear()
    self.prompt:Remove()
    GAME.DeleteEntity(self.entity)
end

function BoardTable:Update(data, event)
    local wasSeated = self:MySeat()

    if event and event.started then
        self.startedAt = GetGameTimer()
        self.result = nil
    end

    self.data = data
    self.game:Call("Update", self, data, event)
    m.RunBot(self)

    local seat = self:MySeat()

    if event and event.finished then
        self:AnnounceEnd(event, seat)
    end

    if seat and (event and event.started or not wasSeated and self.game.minPlayers == 0) then
        m.EnterView(self)
    elseif wasSeated and not seat and m.activeTable == self then
        m.LeaveView()
    else
        m.PushHud(self)
    end

    self.prompt:SetText(i18n(self:CanWatch() and "boardgames_watch" or "boardgames_play"))
end

function BoardTable:TurnClock()
    if not self.data.turnEndsAt then
        return false
    end

    return { left = math.max(0, self.data.turnEndsAt - SEED.GetSvTime()) * 1000 }
end

function BoardTable:MySeat()
    local me = CPlayer().ServerID

    for seat, occupant in pairs(self.data.seats) do
        if occupant.serverId == me then
            return seat
        end
    end
end

function BoardTable:SeatName(seat)
    local occupant = self.data.seats[seat]
    if not occupant then
        return nil
    end

    return occupant.bot and i18n("boardgames_bot", i18n(self.game.seats[seat])) or occupant.name
end

function BoardTable:AnnounceEnd(event, seat)
    if not seat then
        self:AnnounceEndToSpectator(event)
        return
    end

    local outcome = not event.winnerSeat and "draw" or event.winnerSeat == seat and "win" or "lose"
    local stats = self.game:Call("Stats", self, seat) or {}

    if self.startedAt then
        table.insert(stats, 1, { key = "duration", value = GetGameTimer() - self.startedAt, kind = "duration" })
    end

    m.ShowResult(self, {
        outcome = outcome,
        winner = event.winnerSeat and (self:SeatName(event.winnerSeat) or event.winnerName),
        reason = i18n("boardgames_reason_" .. event.reason),
        stats = stats,
        canReplay = self.game.minPlayers > 0,
    })
end

function BoardTable:AnnounceEndToSpectator(event)
    if m.activeTable ~= self then
        return
    end

    local reason = i18n("boardgames_reason_" .. event.reason)

    if not event.winnerSeat then
        GAME.Notification(i18n("boardgames_watch_draw", reason))
        return
    end

    GAME.Notification(i18n("boardgames_watch_won", self:SeatName(event.winnerSeat) or event.winnerName, reason))
end

function BoardTable:CanWatch()
    return self.data.running and self.game.minPlayers > 0 and not self:MySeat()
end

function BoardTable:Action(action, ...)
    m:EmitServerCb("action", function(errorCode)
        m.NotifyError(errorCode, self.game)

        if errorCode and DoesEntityExist(self.entity) then
            self.game:Call("Update", self, self.data)
        end
    end, self.id, action, ...)
end

function BoardTable:CreatePrompt()
    self.prompt = GAME.AddPrompt3D({
        text = i18n(self:CanWatch() and "boardgames_watch" or "boardgames_play"),
        entity = self.entity,
        offset = PROMPT_OFFSET,
        distance = m.INTERACT_DISTANCE,
        enabled = function()
            return not m.activeTable and not m.lobbyTable and CPlayer().OnFoot
        end,
        onInteract = function()
            if self:CanWatch() then
                m.EnterView(self)
                return
            end

            m.OpenLobby(self)
        end,
    })
end

function BoardTable:IsOwner()
    return not self.data.permanent and self.data.ownerId ~= nil and self.data.ownerId == CPlayer.GetCharacterIdentifier()
end

function BoardTable:LobbyData()
    local game = self.game
    local mySeat = self:MySeat()
    local running = self.data.running
    local canChangeSeats = not running or game.minPlayers == 0
    local seats, seated = {}, 0

    for seat = 1, #game.seats do
        local occupant = self.data.seats[seat]

        if occupant then
            seated += 1
        end

        seats[seat] = {
            seat = seat,
            label = i18n(game.seats[seat]),
            name = occupant and self:SeatName(seat) or nil,
            bot = occupant and occupant.bot or false,
            me = seat == mySeat,
            canSit = not occupant and not mySeat and canChangeSeats,
            canAddBot = not occupant and game.bots and mySeat ~= nil and not running,
            canRemoveBot = occupant and occupant.bot and not running or false,
        }
    end

    return {
        seats = seats,
        running = running,
        seated = mySeat ~= nil,
        minPlayers = game.minPlayers,
        canStart = mySeat ~= nil and game.minPlayers > 0 and not running,
        startReady = seated >= game.minPlayers,
        canView = mySeat ~= nil and (running or game.minPlayers == 0),
        canWatch = mySeat == nil and (running or game.minPlayers == 0),
        canPackUp = self:IsOwner() and not running,
    }
end

local LOBBY_ACTIONS <const> = {
    sit = function(self, seat) m:EmitServerCb("join", m.NotifyError, self.id, seat) end,
    addBot = function(self, seat) m:EmitServerCb("addBot", m.NotifyError, self.id, seat) end,
    removeBot = function(self, seat) m:EmitServerCb("removeBot", m.NotifyError, self.id, seat) end,
    start = function(self) m:EmitServerCb("start", m.NotifyError, self.id) end,
    view = function(self) m.EnterView(self) end,
    leave = function(self) m:EmitServer("leave", self.id) end,
    packUp = function(self)
        m.CloseLobby()
        m:EmitServerCb("pickUp", m.NotifyError, self.id)
    end,
}

function BoardTable:LobbyAction(op, seat)
    LOBBY_ACTIONS[op](self, seat)
end

m.BoardTable = BoardTable
