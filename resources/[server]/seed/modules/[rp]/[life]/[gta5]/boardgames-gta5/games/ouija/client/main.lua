--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local Geometry = m.OuijaGeometry
local ACTIONS <const> = m.OuijaActions
local WORDS <const> = m.OuijaWords

local PLANCHETTE_MODEL <const> = "sd_bg_ouija_planchette"
local PLANCHETTE_KEY <const> = "planchette"
local MOVE_TIME <const> = 750
local REST_TIME <const> = 350
local PAUSE_TIME <const> = 600
local WOBBLE <const> = 7.0
local HANDS_DICT <const> = "amb@prop_human_parking_meter@female@base"
local HANDS_ANIM <const> = "base_female"
local HANDS_FLAGS <const> = 1 | 16 | 32
local GRAB_RADIUS <const> = 0.05
local SNAP_RADIUS <const> = 0.03
local DRAG_LIFT <const> = 0.01
local VIEW_PITCH <const> = 80.0
local FOCUS_ZOOM <const> = 0.75
local FOCUS_PULL <const> = 0.5
local SPELL_ALPHA <const> = 170

local HUD_WORDS <const> = { yes = WORDS.YES, no = WORDS.NO, goodbye = WORDS.GOODBYE }

local game = m.Game(m.GameTypes.OUIJA)
local CFG = m:CFG()

local function planchettePos(spot)
    local pos = Geometry.Spot(spot) or Geometry.Spot("REST")

    return pos - Geometry.PlanchetteWindow
end

local function focus(tbl, spot)
    if m.activeTable == tbl then
        m.View.Focus(spot and spot.x * FOCUS_PULL, spot and spot.y * FOCUS_PULL, FOCUS_ZOOM)
    end
end

local function playSpell(tbl, spots)
    local set = tbl.pieces

    tbl.spelling = (tbl.spelling or 0) + 1
    tbl.busy = true
    tbl.spelled = {}
    m.PushHud(tbl)

    local token = tbl.spelling

    SetEntityAlpha(set:Get(PLANCHETTE_KEY).entity, SPELL_ALPHA, false)

    CreateThread(function()
        for _, spot in ipairs(spots) do
            if tbl.spelling ~= token then
                return
            end

            if spot == m.OUIJA_PAUSE then
                tbl.spelled[#tbl.spelled + 1] = " "
                Wait(PAUSE_TIME)
            else
                focus(tbl, Geometry.Spot(spot))
                set:Move(PLANCHETTE_KEY, planchettePos(spot), (math.random() * 2 - 1) * WOBBLE, MOVE_TIME, 0.0)
                m.PlayTableSound(tbl, "planchette_slide", 0.45)
                Wait(MOVE_TIME)
                tbl.spelled[#tbl.spelled + 1] = spot
                m.PushHud(tbl)
                Wait(REST_TIME)
            end
        end

        if tbl.spelling == token then
            ResetEntityAlpha(set:Get(PLANCHETTE_KEY).entity)
            tbl.busy = false
            focus(tbl, nil)
            m.PushHud(tbl)
        end
    end)
end

local function setHands(tbl, on)
    local ped = CPlayer().Ped

    if on and not tbl.handsOn then
        local freeDict = GAME.RequestAnimDict(HANDS_DICT)

        GAME.TurnTo(ped, tbl.data.coords, { timeout = 500 })
        TaskPlayAnim(ped, HANDS_DICT, HANDS_ANIM, 4.0, -4.0, -1, HANDS_FLAGS, 0.0, false, false, false)
        freeDict()
    elseif not on and tbl.handsOn then
        StopAnimTask(ped, HANDS_DICT, HANDS_ANIM, 2.0)
    end

    tbl.handsOn = on
end

game:Define("ViewSide", function()
    return 0.0, 0.55, VIEW_PITCH
end)

game:Define("Update", function(tbl, data, event)
    local state = data.state or { spot = "REST" }

    if not tbl.pieces:Get(PLANCHETTE_KEY) then
        tbl.pieces:Spawn(PLANCHETTE_KEY, PLANCHETTE_MODEL, planchettePos(state.spot), 0.0)
    end

    if event and event.spell then
        playSpell(tbl, event.spell)
    elseif not tbl.pieces:IsMoving() then
        tbl.pieces:Spawn(PLANCHETTE_KEY, PLANCHETTE_MODEL, planchettePos(state.spot), 0.0)
    end

    CreateThread(function()
        setHands(tbl, tbl:MySeat() ~= nil and m.activeTable == tbl)
    end)
end)

game:Define("Unload", function(tbl)
    tbl.spelling = nil

    if tbl.handsOn then
        setHands(tbl, false)
    end
end)

game:Define("EnterView", function(tbl)
    CreateThread(function()
        setHands(tbl, true)
    end)
end)

game:Define("LeaveView", function(tbl)
    local object = tbl.dragging and tbl.pieces:Get(PLANCHETTE_KEY)

    setHands(tbl, false)

    tbl.dragging = nil

    if object then
        object.moving = nil
        tbl.pieces:Place(object.entity, object.pos, object.heading)
    end
end)

game:Define("Hud", function(tbl)
    return "ouija", { busy = tbl.busy or false, maxLength = CFG.OuijaMaxMessageLength, spelled = tbl.spelled or {} }
end)

game:Define("HudAction", function(tbl, _, payload)
    if payload.action == "spell" then
        tbl:Action(ACTIONS.SPELL, payload.text)
    elseif payload.action == "word" then
        tbl:Action(ACTIONS.SPELL, HUD_WORDS[payload.word])
    elseif payload.action == "spirit" then
        tbl:Action(ACTIONS.SPIRIT)
    end
end)

game:Define("Frame", function(tbl, seat)
    local object = tbl.pieces:Get(PLANCHETTE_KEY)
    if not seat or not object then
        return
    end

    local point = m.View.CursorOnBoard(Geometry.Top)

    if not tbl.dragging then
        local window = object.pos + Geometry.PlanchetteWindow

        if not tbl.busy and point and #(vec2(point.x, point.y) - vec2(window.x, window.y)) < GRAB_RADIUS and m.View.BoardClicked() then
            tbl.dragging = true
            tbl.pieces:Hold(PLANCHETTE_KEY)
        end

        return
    end

    if m.View.BoardHeld() and not tbl.busy then
        if point then
            tbl.pieces:Place(object.entity, vec3(point.x, point.y, Geometry.Top) - Geometry.PlanchetteWindow + vec3(0.0, 0.0, DRAG_LIFT), object.heading)
        end

        return
    end

    local spot = not tbl.busy and point and Geometry.SpotAt(point.x, point.y, SNAP_RADIUS)

    tbl.dragging = nil

    if tbl.busy then
        return
    end

    object.moving = nil

    if spot then
        object.pos = vec3(point.x, point.y, Geometry.Top) - Geometry.PlanchetteWindow
        tbl:Action(ACTIONS.SPELL, WORDS[spot] or spot)
    end

    tbl.pieces:Place(object.entity, object.pos, object.heading)
end)
