--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("voice-transcript-gta5")

local CFG = m:CFG()

local ui = Modules.Get("ui")

local inventoryMod = Modules.Get("inventory")

local voiceMod = Modules.Get("voice")

local TALKING_POLL_DELAY <const> = 50
local IDLE_DELAY <const> = 500
local REFRESH_DELAY <const> = 1000
local MAX_NEARBY_PLAYERS <const> = 32
local SEGMENT_BPS <const> = 64 * 1000
local MAX_AUDIO_B64_SIZE <const> = 512 * 1024

local armed = false
local recordingPlayers = {}
local recorderIds = {}
local nearbyIds = {}
local readerItemId
local readingRecorder = false

m:Thread(function()
    local range <const> = CFG.Range

    while true do
        local coords = CPlayer().Coords
        local myPlayerId = PlayerId()
        local players = SEED.GetPlayers()

        table.wipe(recorderIds)
        table.wipe(nearbyIds)

        for i = 1, #players do
            local pid = players[i]
            if pid ~= myPlayerId then
                local ped = GetPlayerPed(pid)
                if ped ~= 0 and #(coords - GetEntityCoords(ped)) < range then
                    local serverId = GetPlayerServerId(pid)

                    if #nearbyIds < MAX_NEARBY_PLAYERS then
                        nearbyIds[#nearbyIds + 1] = serverId
                    end

                    if recordingPlayers[serverId] then
                        recorderIds[#recorderIds + 1] = serverId
                    end
                end
            end
        end

        if armed ~= (#recorderIds > 0) then
            armed = #recorderIds > 0

            ui.SendHud({ action = "voiceTranscript_setArmed", armed = armed })
        end

        Wait(REFRESH_DELAY)
    end
end)

local PROP_GROUP <const> = `voice_recorder_item`

local function setRecording(netAttachedEntity, recording)
    local serverId = netAttachedEntity.toPlayerServerId

    if netAttachedEntity.group ~= PROP_GROUP or (recordingPlayers[serverId] or false) == recording then
        return
    end

    recordingPlayers[serverId] = recording or nil

    if serverId ~= CPlayer().ServerID then
        return
    end

    inventoryMod.CloseInventory()

    GAME.Notification(i18n(recording and "voice_recorder_started" or "voice_recorder_stopped"))

    ui.SendHud({ action = "hud_setTranscriptRecording", duration = recording and CFG.MaxTranscriptionSeconds })
end

SEED.On("netAttachedEntityCreated", function(netAttachedEntity)
    setRecording(netAttachedEntity, netAttachedEntity.state == m.HandStates.RECORDING)
end)

SEED.On("netAttachedEntity:stateUpdated", function(netAttachedEntity, state)
    setRecording(netAttachedEntity, state == m.HandStates.RECORDING)
end)

SEED.On("netAttachedEntity:deleted", function(netAttachedEntity)
    setRecording(netAttachedEntity, false)
end)

local pauseMenu = Modules.Get("pausemenu")

local ANIM_DICT <const> = "seed_recorder_hold_v5"
local ANIM_NAME <const> = "base"
local KEPT_CONTROLS <const> = {
    rageE.Controls.INPUT_LOOK_LR,
    rageE.Controls.INPUT_LOOK_UD,
    rageE.Controls.INPUT_MOVE_LR,
    rageE.Controls.INPUT_MOVE_UD,
    rageE.Controls.INPUT_SPRINT,
    rageE.Controls.INPUT_PUSH_TO_TALK
}

local inHand = false

local function holdRecorder()
    local hints = ui.Hints.New()
    hints
        :Set({
            { i18n("store"), { key = "Échap" } }
        })
        :Show()

    local freeDict = GAME.RequestAnimDict(ANIM_DICT)
    local player = CPlayer()

    while inHand do
        DisableAllControlActions(0)
        GAME.DisableAllAddonControlActions()

        for i = 1, #KEPT_CONTROLS do
            EnableControlAction(0, KEPT_CONTROLS[i], true)
        end

        pauseMenu.CaptureEscape()
        hints:Show(not IsNuiFocused())

        if not IsEntityPlayingAnim(player.Ped, ANIM_DICT, ANIM_NAME, rageE.AnimType.ANIM_DEFAULT) then
            TaskPlayAnim(
                player.Ped,
                ANIM_DICT,
                ANIM_NAME,
                rageE.BlendSpeed.REALLY_SLOW_BLEND_IN,
                rageE.BlendSpeed.REALLY_SLOW_BLEND_OUT,
                -1,
                rageE.AF.LOOPING | rageE.AF.UPPERBODY | rageE.AF.SECONDARY,
                0.0,
                false,
                false,
                false
            )
        end

        if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
            m:EmitServer("putAway")
        end

        Wait(0)
    end

    hints:Destroy()
    StopAnimTask(player.Ped, ANIM_DICT, ANIM_NAME, rageE.BlendSpeed.SLOW_BLEND_OUT)
    freeDict()
end

SEED.On("inventory:handTaken", function(by)
    local enabled = by == "dictaphone"

    if inHand == enabled then
        return
    end

    inHand = enabled

    if enabled then
        m:Thread(holdRecorder)
    end
end)

m:OnNet("line", function(line, authors)
    ui.SendHud({ action = "hud_pushTranscriptLine", line = line, authors = authors })
end)

local function setReaderData(data)
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "voiceTranscript", data = data })
end

m:OnNet("transcripts", function(uniqueId, transcripts)
    inventoryMod.CloseInventory()

    if #transcripts == 0 then
        GAME.Notification(i18n("voice_recorder_no_transcripts"))
        return
    end

    readerItemId = uniqueId
    readingRecorder = true
    setReaderData({ visible = true, sheet = false, transcripts = transcripts, selected = 0, lines = {} })
    ui.vueUi:Focus(true, false)
end)

m:OnNet("sheet", function(transcript, lines)
    inventoryMod.CloseInventory()
    setReaderData({ visible = true, sheet = true, transcripts = { transcript }, selected = transcript.recordedAt, lines = lines })
    ui.vueUi:Focus(true, false)
end)

m:Thread(function()
    local talking = false

    while true do
        local isTalking = armed and not voiceMod.isMuted and MumbleIsPlayerTalking(CPlayer().ID)

        if isTalking ~= talking then
            talking = isTalking

            ui.SendHud({ action = "voiceTranscript_setTalking", talking = talking })
        end

        Wait(armed and TALKING_POLL_DELAY or IDLE_DELAY)
    end
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == "voiceTranscript_hideUI" then
            ui.vueUi:Unfocus()

            if readingRecorder then
                readingRecorder = false

                m:EmitServer("closeReader")
            end

            cb({ success = true })
            return
        end

        if data.action == "voiceTranscript_select" then
            m:EmitServerCb("lines", function(lines)
                setReaderData({ selected = data.recordedAt, lines = lines })
            end, readerItemId, data.recordedAt)

            cb({ success = true })
            return
        end

        if data.action == "voiceTranscript_print" then
            m:EmitServerCb("print", function() end, readerItemId, data.recordedAt)

            cb({ success = true })
            return
        end

        if data.action ~= "voiceTranscript_segment" then
            return
        end

        if armed and type(data.audio) == "string" and #data.audio <= MAX_AUDIO_B64_SIZE then
            m:EmitLatentServer("segment", SEGMENT_BPS, data.audio, recorderIds, nearbyIds, GetNetworkTime())
        end

        cb({ success = true })
    end)
end)
