--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

m.SYNC_DISTANCE = 10.0
m.INTERACT_DISTANCE = 2.0
m.PLACE_DISTANCE = 2.5

local Game = {}
Game.__index = Game

local games = {}

function m.NetEventId(tableId)
    return "boardgames:" .. tableId
end

function m.ParseNetEventId(id)
    return tonumber(id:match("^boardgames:(%d+)$"))
end

function m.Game(gameType)
    local game = games[gameType]

    if not game then
        game = setmetatable({ type = gameType, defineds = {}, seats = {}, minPlayers = 0 }, Game)
        games[gameType] = game
    end

    return game
end

function m.GetGames()
    return games
end

function Game:Label(label)
    self.label = label
    return self
end

function Game:Item(name)
    self.item = name
    return self
end

function Game:Board(model)
    self.board = model
    return self
end

function Game:Scale(scale)
    self.scale = scale
    return self
end

function Game:Seats(seats, minPlayers)
    self.seats = seats
    self.minPlayers = minPlayers or #seats
    return self
end

function Game:AutoStart()
    self.autoStart = true
    return self
end

function Game:Bots(delaySetting)
    self.bots = true
    self.botDelaySetting = delaySetting or "BotDelay"
    return self
end

function Game:Define(name, fn)
    self.defineds[name] = fn
    return self
end

function Game:Call(name, ...)
    local fn = self.defineds[name]
    if not fn then
        return nil
    end

    return fn(...)
end
