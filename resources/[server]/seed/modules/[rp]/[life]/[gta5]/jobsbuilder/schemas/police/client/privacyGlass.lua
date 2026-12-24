--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("police")
local CFG = s:Get("cfg")

local INTERACT_DISTANCE <const> = 1.0
local SWITCH_ANIM_DICT <const> = "anim@heists@prison_heiststation@cop_reactions"
local SWITCH_ANIM <const> = "cop_b_idle"
local SWITCH_DURATION <const> = 2500
local STAND_DISTANCE <const> = 0.75
local WALK_TIMEOUT <const> = 3000
local TURN_TIMEOUT <const> = 1000
local FADE_DURATION <const> = 250
local BLACK_DURATION <const> = 150

local statesByZone = {}
local promptsByZone = {}
local switching = false

local function applyGlass(room, glass, state)
    local interior = GetInteriorAtCoords(room.coords.x, room.coords.y, room.coords.z)
    if interior == 0 then
        return 0
    end

    local setOn = state and glass.entitySetOn or glass.entitySetOff
    local setOff = state and glass.entitySetOff or glass.entitySetOn

    if IsInteriorEntitySetActive(interior, setOn) and not IsInteriorEntitySetActive(interior, setOff) then
        return 0
    end

    DeactivateInteriorEntitySet(interior, setOff)
    ActivateInteriorEntitySet(interior, setOn)

    return interior
end

local function getPromptText(glass, state)
    return i18n(state and glass.clearKey or glass.tintKey)
end

local function blink(update)
    m:Thread(function()
        SEED.DoScreenFadeOut(FADE_DURATION)
        Wait(FADE_DURATION)

        update()

        Wait(BLACK_DURATION)

        SEED.DoScreenFadeIn(FADE_DURATION)
    end)
end

local function switchGlass(zoneIdx, roomIdx, glassIdx)
    local room = CFG.PrivacyGlasses[zoneIdx].rooms[roomIdx]
    local glass = room.glasses[glassIdx]
    local state = statesByZone[zoneIdx][roomIdx][glassIdx] ~= true
    local ped = CPlayer().Ped

    switching = true

    GAME.WalkTo(ped, glass.coords.xy, room.heading, { timeout = WALK_TIMEOUT, radius = STAND_DISTANCE, slide = 0.0 })
    GAME.TurnTo(ped, glass.coords, { timeout = TURN_TIMEOUT })

    local progressBar = SEED.Classes.ProgressBar(i18n("privacy_glass_switching"), SWITCH_DURATION, { cancelable = true })
    if not progressBar then
        switching = false
        return
    end

    local freeAnimDict = GAME.RequestAnimDict(SWITCH_ANIM_DICT)

    TaskPlayAnim(ped, SWITCH_ANIM_DICT, SWITCH_ANIM, 8.0, -8.0, -1, rageE.AF.LOOPING, 0.0, false, false, false)
    freeAnimDict()

    local completed = progressBar:Await()

    StopAnimTask(ped, SWITCH_ANIM_DICT, SWITCH_ANIM, 2.0)
    switching = false

    if completed then
        m:EmitServer("privacyGlass:set", zoneIdx, roomIdx, glassIdx, state)
    end
end

local function removePrompts(zoneIdx)
    local prompts = promptsByZone[zoneIdx]
    if not prompts then
        return
    end

    for i = 1, #prompts do
        for j = 1, #prompts[i] do
            prompts[i][j]:Remove()
        end
    end

    promptsByZone[zoneIdx] = nil
end

local function addPrompts(zoneIdx)
    removePrompts(zoneIdx)

    local rooms = CFG.PrivacyGlasses[zoneIdx].rooms
    local prompts = {}

    for i = 1, #rooms do
        local glasses = rooms[i].glasses
        local roomPrompts = {}

        for j = 1, #glasses do
            roomPrompts[j] = SEED.AddPrompt3D({
                text = getPromptText(glasses[j], statesByZone[zoneIdx][i][j] == true),
                coords = glasses[j].coords,
                distance = INTERACT_DISTANCE,
                enabled = function()
                    return not switching
                end,
                onInteract = function()
                    m:Thread(function()
                        switchGlass(zoneIdx, i, j)
                    end)
                end
            })
        end

        prompts[i] = roomPrompts
    end

    promptsByZone[zoneIdx] = prompts
end

local function bindNetEvent(zoneIdx, netEvent)
    netEvent:on("subscribed", function(_, data)
        local rooms = CFG.PrivacyGlasses[zoneIdx].rooms
        local interiors = {}

        statesByZone[zoneIdx] = data.states

        for i = 1, #rooms do
            local glasses = rooms[i].glasses

            for j = 1, #glasses do
                local state = data.states[i][j] == true
                local interior = applyGlass(rooms[i], glasses[j], state)

                if state and interior ~= 0 then
                    interiors[interior] = true
                end
            end
        end

        if next(interiors) then
            blink(function()
                for interior in pairs(interiors) do
                    RefreshInterior(interior)
                end
            end)
        end

        addPrompts(zoneIdx)
    end)

    netEvent:on("unsubscribed", function()
        removePrompts(zoneIdx)
    end)
end

m:OnStart(function()
    for i = 1, #m.PrivacyGlassNetEvents do
        bindNetEvent(i, m.PrivacyGlassNetEvents[i])
    end
end)

m:OnNet("privacyGlass:stateChanged", function(zoneIdx, roomIdx, glassIdx, state)
    local zone = CFG.PrivacyGlasses[zoneIdx]
    local room = zone and zone.rooms[roomIdx]
    local glass = room and room.glasses[glassIdx]
    local zoneStates = statesByZone[zoneIdx]
    if not glass or not zoneStates then
        return
    end

    zoneStates[roomIdx][glassIdx] = state

    blink(function()
        local interior = applyGlass(room, glass, state)

        if interior ~= 0 then
            RefreshInterior(interior)
        end
    end)

    local prompts = promptsByZone[zoneIdx]

    if prompts then
        prompts[roomIdx][glassIdx]:SetText(getPromptText(glass, state))
    end
end)
