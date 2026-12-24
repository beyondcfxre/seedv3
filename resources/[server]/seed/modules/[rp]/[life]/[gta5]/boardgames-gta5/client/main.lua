--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local CFG = m:CFG()

local netEventMod = Modules.Get("net-event")

local ui = Modules.Get("ui")

local audio = Modules.Get("audio")

local pauseMenu = Modules.Get("pausemenu")

local INPUT_FRONTEND_CANCEL <const> = rageE.Controls.INPUT_FRONTEND_CANCEL
local INPUT_CURSOR_CANCEL <const> = rageE.Controls.INPUT_CURSOR_CANCEL
local INPUT_CURSOR_SCROLL_UP <const> = rageE.Controls.INPUT_CURSOR_SCROLL_UP

local tables = {}

local HUD_ID <const> = "boardGames"
local KIND_NAMES <const> = {
    [m.GameTypes.CHESS] = "chess",
    [m.GameTypes.CHECKERS] = "checkers",
    [m.GameTypes.OUIJA] = "ouija",
    [m.GameTypes.MONOPOLY] = "monopoly",
    [m.GameTypes.CONNECT_FOUR] = "connect4",
}

local RESULT_TIME <const> = 5000
local SOUND_DISTANCE <const> = 8.0
local SOUND_VOLUME <const> = 0.6
local RESULT_VOLUME <const> = 0.25

local SOUND_TAKES <const> = { piece_place = 3, checker_place = 3, c4_drop = 3 }

local RULES_KVP <const> = "boardgames:rulesSeen:%d"

local BENCH_SCENARIO <const> = "PROP_HUMAN_SEAT_BENCH"
local BENCH_DISTANCE <const> = 1.2
local BENCH_HEIGHT <const> = -0.2
local BENCH_EXIT_DISTANCE <const> = 1.8

local resultId = 0
local rulesShown = 0
local hiddenHudComponents

local benchTable
local benchExit
local benchHeading

m.activeTable = nil

m.lobbyTable = nil

m.hudHovered = false

local function sendHud(data)
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = HUD_ID, data = data })
end

local function soundUrl(name)
    return ("%s/sounds/%s.ogg"):format(m:GetCfxNuiPath(), name)
end

function m.PlayTableSound(tbl, name, volume)
    if SOUND_TAKES[name] then
        name = ("%s_%d"):format(name, math.random(SOUND_TAKES[name]))
    end

    audio.PlaySound(nil, soundUrl(name), E.SoundTypes.EFFECT, tbl.data.coords, { volume = volume or SOUND_VOLUME, distance = SOUND_DISTANCE, spatial = true })
end

function m.PushHud(tbl)
    if m.lobbyTable == tbl then
        sendHud({
            visible = true,
            game = KIND_NAMES[tbl.game.type],
            title = i18n(tbl.game.label),
            lobby = tbl:LobbyData(),
            result = tbl.result or false,
        })
        return
    end

    if m.activeTable ~= tbl then
        return
    end

    local section, data = tbl.game:Call("Hud", tbl, tbl:MySeat())
    local hud = {
        visible = true,
        game = KIND_NAMES[tbl.game.type],
        title = i18n(tbl.game.label),
        turnClock = tbl:TurnClock(),
        lobby = false,
        result = tbl.result or false,
        spectator = tbl:MySeat() == nil,
    }

    hud[section] = data
    sendHud(hud)
end

function m.OpenLobby(tbl)
    if m.activeTable or m.lobbyTable then
        return
    end

    m.lobbyTable = tbl
    ui.vueUi:Focus(true, false, HUD_ID)
    m.PushHud(tbl)

    CreateThread(function()
        while m.lobbyTable == tbl do
            if tables[tbl.id] ~= tbl or #(CPlayer().Coords - tbl.data.coords) > m.INTERACT_DISTANCE + 1.0 then
                m.CloseLobby()
                break
            end

            Wait(250)
        end
    end)
end

function m.CloseLobby()
    if not m.lobbyTable then
        return
    end

    m.lobbyTable = nil

    if not m.activeTable then
        ui.vueUi:Unfocus(HUD_ID)
        sendHud({ visible = false, lobby = false })
    end
end

function m.ShowResult(tbl, result)
    local shown = m.activeTable or m.lobbyTable

    if shown and shown ~= tbl then
        return
    end

    resultId += 1
    result.id = resultId
    audio.PlaySound(nil, soundUrl("result_" .. result.outcome), E.SoundTypes.EFFECT, nil, { volume = RESULT_VOLUME })
    result.actions = m.activeTable == tbl
    tbl.result = result

    if shown then
        m.PushHud(tbl)
    else
        sendHud({ visible = true, game = KIND_NAMES[tbl.game.type], title = i18n(tbl.game.label), lobby = false, result = result })
    end

    if result.actions then
        return
    end

    SetTimeout(RESULT_TIME, function()
        if tbl.result ~= result then
            return
        end

        tbl.result = nil

        if m.activeTable == tbl or m.lobbyTable == tbl then
            m.PushHud(tbl)
        elseif not m.activeTable and not m.lobbyTable then
            sendHud({ visible = false })
        end
    end)
end

local function hideHud()
    if hiddenHudComponents then
        return
    end

    local components <const> = ui.HudComponent

    hiddenHudComponents = {}

    for _, id in pairs(components) do
        if id ~= components.NOTIFICATIONS and id ~= components.HELP_CONTROLS and ui.IsHudComponentVisible(id) then
            hiddenHudComponents[#hiddenHudComponents + 1] = id
            ui.ChangeHudComponentVisibility(id, false)
        end
    end
end

local function restoreHud()
    local hidden = hiddenHudComponents

    hiddenHudComponents = nil

    for i = 1, #(hidden or {}) do
        ui.ChangeHudComponentVisibility(hidden[i], true)
    end
end

local function sitOnBench(tbl, side)
    local forward, right = GetEntityMatrix(tbl.entity)
    local yaw = math.rad(side)
    local away = norm(norm(right) * -math.sin(yaw) + norm(forward) * -math.cos(yaw))
    local seat = tbl.data.coords + away * BENCH_DISTANCE

    benchTable = tbl
    benchExit = tbl.data.coords + away * BENCH_EXIT_DISTANCE
    benchHeading = math.deg(math.atan(away.x, -away.y))

    TaskStartScenarioAtPosition(CPlayer().Ped, BENCH_SCENARIO, seat.x, seat.y, seat.z + BENCH_HEIGHT, benchHeading, 0, true, true)
end

local function standUp()
    if not benchTable then
        return
    end

    local ped = CPlayer().Ped
    local found, groundZ = GetGroundZFor_3dCoord(benchExit.x, benchExit.y, benchExit.z, false)

    benchTable = nil

    ClearPedTasksImmediately(ped)
    SetEntityCoords(ped, benchExit.x, benchExit.y, found and groundZ or benchExit.z, false, false, false, false)
    SetEntityHeading(ped, benchHeading)
end

function m.LeaveView(keepBench)
    local tbl = m.activeTable
    if not tbl then
        return
    end

    m.activeTable = nil
    m.hudHovered = false
    tbl.result = nil
    m.View.Close()
    ui.vueUi:Unfocus(HUD_ID)
    sendHud({ visible = false })
    restoreHud()
    tbl.game:Call("LeaveView", tbl)

    if not keepBench then
        standUp()
    end
end

function m.EnterView(tbl)
    m.CloseLobby()
    m.LeaveView(benchTable == tbl)

    local seat = tbl:MySeat()
    local side, distance, pitch, height = tbl.game:Call("ViewSide", tbl, seat)

    m.activeTable = tbl
    m.View.Open(tbl.entity, side or 0.0, distance, pitch, height)

    if seat and tbl.data.mapBoardSize and benchTable ~= tbl then
        sitOnBench(tbl, side or 0.0)
    end

    hideHud()
    ui.vueUi:Focus(true, true, HUD_ID)
    m.PushHud(tbl)

    if seat then
        tbl.game:Call("EnterView", tbl)
    end

    local rulesKey = RULES_KVP:format(tbl.game.type)

    if GetResourceKvpInt(rulesKey) == 0 then
        SetResourceKvpInt(rulesKey, 1)
        rulesShown += 1
        sendHud({ showRules = rulesShown })
    end

    local hints = ui.Hints.New({ exclusive = true })

    hints:Add(i18nU("boardgames_hint_quit"), INPUT_FRONTEND_CANCEL, { onClick = m.LeaveView })
    hints:Add(i18nU("boardgames_hint_turn"), INPUT_CURSOR_CANCEL)
    hints:Add(i18nU("boardgames_hint_zoom"), INPUT_CURSOR_SCROLL_UP)
    hints:Show()

    CreateThread(function()
        while m.activeTable == tbl do
            m.View.DisableControls()
            m.View.UpdateControls()
            tbl.game:Call("Frame", tbl, tbl:MySeat())

            Wait(0)
        end

        hints:Destroy()
    end)
end

netEventMod:On("netEventReplicatedCreated", function(netEvent)
    local id = m.ParseNetEventId(netEvent.id)
    if not id then
        return
    end

    netEvent:on("subscribed", function(_, data)
        if data and not tables[id] then
            tables[id] = m.BoardTable.New(id, data)
        end
    end)

    local function unload()
        local tbl = tables[id]

        if tbl then
            tbl:Unload()
            tables[id] = nil
        end
    end

    netEvent:on("unsubscribed", unload)
    netEvent:on("destroyed", unload)
end)

netEventMod:OnNet("boardgames:update", function(id, data, event)
    local tbl = tables[id]

    if tbl then
        tbl:Update(data, event)
    end
end)

netEventMod:OnNet("boardgames:notify", function(id, key, args)
    if tables[id] then
        GAME.Notification(i18n(key, table.unpack(args or {})))
    end
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == HUD_ID .. "_hover" then
            m.hudHovered = data.over
            cb({})
        elseif data.action == HUD_ID .. "_action" then
            local tbl = m.activeTable
            local seat = tbl and tbl:MySeat()

            if seat then
                tbl.game:Call("HudAction", tbl, seat, data.payload)
            end

            cb({})
        elseif data.action == HUD_ID .. "_lobby" then
            if m.lobbyTable then
                m.lobbyTable:LobbyAction(data.op, data.seat)
            end

            cb({})
        elseif data.action == HUD_ID .. "_result" then
            local tbl = m.activeTable

            if tbl then
                tbl.result = nil

                if data.op == "replay" then
                    tbl:LobbyAction("start")
                    m.PushHud(tbl)
                elseif data.op == "lobby" then
                    m.LeaveView()
                    m.OpenLobby(tbl)
                elseif data.op == "leave" then
                    m.LeaveView()
                    tbl:LobbyAction("leave")
                end
            end

            cb({})
        elseif data.action == HUD_ID .. "_close" then
            m.CloseLobby()
            cb({})
        elseif data.action == HUD_ID .. "_leave" then
            if m.activeTable then
                pauseMenu.SwallowEscape()
                m.LeaveView()
            end

            cb({})
        end
    end)
end)

m:On("settingsChanged", function()
    if m.activeTable then
        m.PushHud(m.activeTable)
    end
end)

function m.RunBot(tbl)
    local data = tbl.data

    if not data.running or data.botHost ~= CPlayer().ServerID or tbl.botSync == data.syncId then
        return
    end

    local seat = tbl.game:Call("BotSeat", tbl)
    local occupant = seat and data.seats[seat]

    if not occupant or not (occupant.bot or data.autoSeat == seat) then
        return
    end

    local syncId = data.syncId

    tbl.botSync = syncId

    m:Thread(function()
        if tbl.data.syncId ~= syncId then
            return
        end

        local readyAt = GetGameTimer() + CFG[tbl.game.botDelaySetting]
        local move = table.pack(tbl.game:Call("BotThink", tbl))

        while GetGameTimer() < readyAt do
            Wait(50)
        end

        if tbl.data.syncId == syncId and tables[tbl.id] == tbl then
            m:EmitServer("botMove", tbl.id, syncId, table.unpack(move, 1, move.n))
        end
    end)
end

m:OnNet("seatLost", function(id)
    if m.activeTable and m.activeTable.id == id then
        m.LeaveView()
    end
end)

m:OnStop(function()
    m.CloseLobby()
    m.LeaveView()

    for id, tbl in pairs(tables) do
        tbl:Unload()
        tables[id] = nil
    end
end)
