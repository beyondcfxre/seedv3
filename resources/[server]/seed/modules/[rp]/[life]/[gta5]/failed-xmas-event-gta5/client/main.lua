--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('failed-xmas-event-gta5')

local ui = Modules.Get('ui')

local frame = nil

local eventState = nil
local playerTeam = nil
local oldPartialSkin = nil

local missionTextThread = nil
local missionText = nil

local showUiLock = false

local function setMissionText(text)
    missionText = text

    if not missionTextThread then
        missionTextThread = true

        m:ThreadNow(function()
            while eventState and missionText do
                if not frame or not frame.visible then
                    GAME.MissionText(('~y~Objectif :~s~ %s'):format(missionText))
                end

                Wait(0)
            end

            missionTextThread = nil
        end)
    end
end

local function showUi()
    if showUiLock then
        return
    end

    if not frame then
        showUiLock = true

        while not SEED.Frames.Ready do
            Wait(0)
        end

        frame = SEED.AddFrame('failed-xmas-event-gta5', ('%s/ui/index.html'):format(m:GetCfxNuiPath()), false)

        frame:on('message', function(data, cb)
            if data.action == 'selectButton' then
                m:Emit('buttonSelected', data.buttonIndex)
            end

            cb({})
        end)

        showUiLock = false
    else
        if frame.visible then
            return
        end
    end

    while not frame.loaded do
        Wait(0)
    end

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

    frame:Show()
    frame:Focus(true, false)
end

local function hideUi()
    if not frame or not frame.visible then
        return
    end

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    frame:Hide()
    frame:Unfocus()
end

if DEV then
    RegisterCommand('failed_xmas_ui', showUi)
end

local readyForEvent = false

SEED.On('playerSpawned', function(_, firstSpawn)
    if not firstSpawn then
        return
    end

    eventState = GlobalState.FailedXmasEvent
    readyForEvent = true
end)

local function getTeamEventMissionText(teamId)
    if teamId == m.eTEAMS.ELF then
        return eventState.ElfObjective
    elseif teamId == m.eTEAMS.SNOWMAN then
        return eventState.SnowmanObjective
    end

    return nil
end

AddStateBagChangeHandler('FailedXmasEvent', 'global', function(bagName, key, value)
    eventState = value

    if value then
        if value.Start then
            m.StartSleighSequence()
        end

        if not playerTeam then
            showUi()
        end

        setMissionText(getTeamEventMissionText(playerTeam))
    else
        hideUi()

        playerTeam = nil

        if oldPartialSkin then
            CPlayer.ApplyPartialSkin(oldPartialSkin)
            CPlayer.SetFlag(E.PlayerFlags.DisableClothesChanges, nil)
            oldPartialSkin = nil
        end

        missionText = nil
    end
end)

m:OnNet('askChooseTeam', function()
    while not readyForEvent do
        Wait(1000)
    end

    if not eventState then
        return
    end

    showUi()
end)

local function applyTeam(teamId)
    hideUi()

    playerTeam = teamId

    local pedOutfit = m.OUTFITS[CPlayer.GetModel()]
    if pedOutfit then
        local updatedIds = {}
        for key in pairs(pedOutfit[teamId]) do
            updatedIds[#updatedIds + 1] = key
        end

        oldPartialSkin = CPlayer.GetPartialSkin(updatedIds)
        CPlayer.ApplyPartialSkin(pedOutfit[teamId])
        CPlayer.SetFlag(E.PlayerFlags.DisableClothesChanges, true)
    end
end

m:OnNet('setTeam', function(teamId)
    while not readyForEvent do
        Wait(1000)
    end

    if not eventState then
        return
    end

    applyTeam(teamId)
end)

m:On('buttonSelected', function(buttonIndex)
    IO.Debug('buttonSelected', buttonIndex)

    local teamId = nil

    if buttonIndex == 1 then
        teamId = m.eTEAMS.ELF
    elseif buttonIndex == 2 then
        teamId = m.eTEAMS.SNOWMAN
    end

    m:TriggerServerCallback('chooseTeam', function(err)
        if err then
            if err == 0x4 then
                GAME.Notification("Vous avez déjà choisi une équipe.")
            elseif err == 0x5 then
                GAME.Notification("L'équipe n'a plus de place.")
            end

            return
        end

        applyTeam(teamId)
    end, teamId)
end)