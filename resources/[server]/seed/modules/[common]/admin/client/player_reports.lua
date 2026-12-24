--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local ui = Modules.Get('ui')

local MAX_MET_PLAYERS <const> = 20
local MEET_DISTANCE <const> = 20.0
local MEET_SECONDS <const> = 3
local REMEET_INTERVAL <const> = 60000
local SCAN_INTERVAL <const> = 1000
local LOS_FLAGS <const> = 17

local metPlayers = {}

local secondsInSight = {}

local reportedMetAt = {}

local isMugshotPending = false

local isEnabled = GlobalState.PlayerReportsEnabled == true

local function sendEnabled()
    ui.vueUi:SendMessage({ action = 'pauseMenu_setPlayerReports', enabled = isEnabled })
end

AddStateBagChangeHandler('PlayerReportsEnabled', 'global', function(_, _, value)
    isEnabled = value == true

    if not isEnabled then
        metPlayers = {}
        secondsInSight = {}
        reportedMetAt = {}
    end

    if ui.ready then
        sendEnabled()
    end
end)

local function findMetPlayer(field, value)
    for i = 1, #metPlayers do
        if metPlayers[i][field] == value then
            return metPlayers[i], i
        end
    end

    return nil, nil
end

local function captureMugshot(met, ped)
    if isMugshotPending or not GAME.GetPedHeadshotBase64 then
        return
    end

    isMugshotPending = true

    m:Thread(function()
        GAME.GetPedHeadshotBase64(ped, true, function(err, mugshot)
            isMugshotPending = false

            if not err and mugshot then
                met.mugshot = mugshot
            end
        end)
    end)
end

local function reportMet(serverId, ped)
    reportedMetAt[serverId] = GetGameTimer()

    m:EmitServerCb('metPlayer', function(key)
        if not key then
            return
        end

        local met, index = findMetPlayer('key', key)
        if index then
            table.remove(metPlayers, index)
        end

        met = met or { key = key }
        met.serverId = serverId
        met.metAt = SEED.GetSvTime()

        table.insert(metPlayers, 1, met)
        metPlayers[MAX_MET_PLAYERS + 1] = nil

        if not met.mugshot and DoesEntityExist(ped) then
            captureMugshot(met, ped)
        end
    end, serverId)
end

local function scan()
    local ped <const> = CPlayer().Ped
    local coords <const> = GetEntityCoords(ped)
    local localPlayer <const> = PlayerId()
    local now <const> = GetGameTimer()
    local inSight = {}

    for _, player in ipairs(GetActivePlayers()) do
        local otherPed <const> = player ~= localPlayer and GetPlayerPed(player) or 0

        if otherPed ~= 0 and IsEntityVisible(otherPed)
            and #(GetEntityCoords(otherPed) - coords) <= MEET_DISTANCE
            and HasEntityClearLosToEntity(ped, otherPed, LOS_FLAGS) then
            local serverId <const> = GetPlayerServerId(player)
            local seconds <const> = (secondsInSight[serverId] or 0) + 1
            inSight[serverId] = seconds

            local lastReported <const> = reportedMetAt[serverId]
            if seconds >= MEET_SECONDS and (not lastReported or now - lastReported >= REMEET_INTERVAL) then
                reportMet(serverId, otherPed)
            else
                local met <const> = findMetPlayer('serverId', serverId)
                if met and not met.mugshot then
                    captureMugshot(met, otherPed)
                end
            end
        end
    end

    secondsInSight = inSight
end

m:Thread(function()
    while true do
        Wait(SCAN_INTERVAL)

        if isEnabled then
            scan()
        end
    end
end)

local UiReceivers <const> = {
    ['pauseMenu_getMetPlayers'] = function(_, cb)
        local now <const> = SEED.GetSvTime()
        local players = {}

        for i = 1, #metPlayers do
            local met <const> = metPlayers[i]
            players[i] = { key = met.key, serverId = met.serverId, mugshot = met.mugshot, secondsAgo = math.max(0, now - met.metAt) }
        end

        cb({ players = players })
    end,

    ['pauseMenu_reportPlayer'] = function(data, cb)
        m:EmitServerCb('reportPlayer', function(state)
            if state == 'sent' then
                m.SetReportPending()
                GAME.Notification(i18n('admin_report_sent'))
            elseif state == 'pending' then
                GAME.Notification(i18n('admin_report_already_pending'))
            else
                GAME.Notification(i18n('invalid_message'))
            end

            cb({ state = state })
        end, tonumber(data.key), data.message)
    end,
}

ui:On('ready', function()
    sendEnabled()

    ui.vueUi:on('message', function(data, cb)
        local receiver <const> = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
