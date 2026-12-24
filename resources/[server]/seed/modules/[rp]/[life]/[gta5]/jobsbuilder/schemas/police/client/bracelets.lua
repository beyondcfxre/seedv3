--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

local UNCUFF_DICT <const> = 'mp_arresting'
local UNCUFF_ANIM <const> = 'a_uncuff'

local BRACELET_BLIP_SCALE <const> = 0.58
local BRACELET_BLIP_COLOUR <const> = 55
local BRACELET_HIGLIGTHED_COLOUR <const> = 35

local braceletsTable = {}
s.braceletsList = {}

local function getBraceletsTableAsArray()
    local bracelets <const> = {}

    for playerServerId, braceletData in pairs(braceletsTable) do
        bracelets[#bracelets + 1] = {
            playerServerId = playerServerId,
            id = braceletData.id,
            lastPosition = braceletData.lastPosition,
            name = braceletData.name,
            blip = braceletData.blip
        }
    end

    table.sort(bracelets, function(a, b)
        return a.playerServerId < b.playerServerId
    end)

    return bracelets
end

local function startBraceletScene(targetPlayer)
    local targetPed = GetPlayerPed(targetPlayer)
    local playerPed = CPlayer().Ped

    TaskTurnPedToFaceEntity(playerPed, targetPed)
    Wait(1000)

    local freeDict = GAME.RequestAnimDict(UNCUFF_DICT)
    TaskPlayAnim(playerPed, UNCUFF_DICT, UNCUFF_ANIM, 8.0, -8.0, -1, 2, 0.0, false, false, false)
    freeDict()

    Wait(2200)
    ClearPedTasksImmediately(playerPed)
end

local function createBraceletBlip(bracelet)
    local blip = GAME.RegisterBlip(bracelet.lastPosition)
        :SetSprite(189)
        :SetName(i18nU('criminal'))
        :SetColour(BRACELET_BLIP_COLOUR)
        :SetScale(BRACELET_BLIP_SCALE)
        :SetAsShortRange(true)
        :Init()

    return blip
end

function s.HighlightBracelet(bracelet)
    local playerServerId = bracelet.playerServerId
    local braceletOfPlayer = braceletsTable[playerServerId]

    braceletOfPlayer.pulseBlip = GAME.RegisterBlip(bracelet.lastPosition)
        :SetSprite(161)
        :SetColour(BRACELET_HIGLIGTHED_COLOUR)
        :SetName(i18n('visible_player'))
        :SetScale(BRACELET_BLIP_SCALE)
        :SetAsShortRange(false)
        :Pulse()
        :Init()

    braceletOfPlayer.blip:SetAsShortRange(false)
        :SetColour(BRACELET_HIGLIGTHED_COLOUR)

    PlaySoundFrontend(-1, "End_Squelch", "CB_RADIO_SFX")
    ActivateFrontendMenu(`FE_MENU_VERSION_MP_PAUSE`, false, -1)

    m:Thread(function()
        while not IsPauseMenuActive() do
            Wait(0)
        end

        while IsPauseMenuActive() do
            if not bracelet?.blip then
                break
            end

            Wait(0)
        end

        if not bracelet?.blip then
            return
        end
        braceletOfPlayer.pulseBlip:Destroy()
        braceletOfPlayer.pulseBlip = nil
        bracelet.blip:SetAsShortRange(true)
                :SetColour(BRACELET_BLIP_COLOUR)
    end)
end

function s.StopBracelets(job)
    local p = promise.new()
    m:TriggerServerCallback("police:unsubscribeFromBracelets", function(err)
        p:resolve(err)
    end, job.id)

    local err = Citizen.Await(p)

    if err then
        GAME.Notification(i18nU("generic_error"))
        return
    end

    for _, braceletData in pairs(braceletsTable) do
        braceletData.blip:Destroy()
        if braceletData.pulseBlip then
            braceletData.pulseBlip:Destroy()
        end
    end

    braceletsTable = {}
    s.braceletsList = {}
end

function s.GetBracelets(job)
    local p = promise.new()
    m:TriggerServerCallback("police:getAndSubscribeToBracelets", function(bracelets)
        p:resolve(bracelets)
    end, job.id)

    local bracelets = Citizen.Await(p)
    s.isBraceletsInit = true

    if not bracelets then
        GAME.Notification(i18nU("generic_error"))
        return
    end

    braceletsTable = bracelets
    s.braceletsList = getBraceletsTableAsArray()

    for _, braceletData in pairs(braceletsTable) do
        braceletData.blip = createBraceletBlip(braceletData)
    end
end

function s.ToggleBracelet(targetPlayer, job)
    if not s.isBraceletsInit then
        s.GetBracelets(job)
    end

    local targetPlayerServerId = GetPlayerServerId(targetPlayer)

    local braceletName = nil
    if not braceletsTable[targetPlayerServerId] then
        local p = promise.new()
        local inputBox = SEED.Classes.InputBox(i18n('bracelet_name'), { minCharacters = 4, maxCharacters = 30, placeholder = 'John Doe' })
        inputBox:on('confirmed', function(result)
            inputBox:Close()
            p:resolve(result)
        end)

        braceletName = Citizen.Await(p)
    end

    local p = promise.new()
    m:TriggerServerCallback("police:toggleBracelet", function(err)
        p:resolve(err)
    end, job.id, targetPlayerServerId, braceletName)

    local err = Citizen.Await(p)
    if err then
        local errorLabel = s.Errors[err]

        if errorLabel then
            GAME.Notification(i18nU(errorLabel))
        end

        return
    end

    startBraceletScene(targetPlayer)
    local notification = braceletName and "add_bracelet_notif" or "remove_bracelet_notif"
    GAME.Notification(i18nU(notification))
end

m:OnNet("police:braceletAdded", function(playerServerId, braceletData)
    braceletData.blip = createBraceletBlip(braceletData)
    braceletsTable[playerServerId] = braceletData
    s.braceletsList = getBraceletsTableAsArray()
end)

m:OnNet("police:braceletRemoved", function(playerServerId)
    local braceletData = braceletsTable[playerServerId]
    if not braceletData then
        return
    end

    braceletData.blip:Destroy()
    if braceletData.pulseBlip then
        braceletData.pulseBlip:Destroy()
    end

    braceletsTable[playerServerId] = nil
    s.braceletsList = getBraceletsTableAsArray()
end)

m:OnNet("police:updateBraceletPosition", function(bracelets)
    for playerServerId, playerPosition in pairs(bracelets) do
        local cachedBraceletData = braceletsTable[playerServerId]
        if not cachedBraceletData then
            goto continue
        end

        cachedBraceletData.lastPosition = playerPosition
        cachedBraceletData.blip:SetCoords(playerPosition)
        if cachedBraceletData.pulseBlip then
            cachedBraceletData.pulseBlip:SetCoords(playerPosition)
        end

        :: continue ::
    end

    s.braceletsList = getBraceletsTableAsArray()
end)