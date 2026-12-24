--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('barber')
local CFG = s:Get('cfg')

local target = Modules.Get('target')
local paymentGateway = Modules.Get('payment-gateway-gta5')
local barberMod = Modules.Get('barbers-gta5')

local IDLE_ANIMS <const> = { 'player_idle_a', 'player_idle_b', 'player_idle_c', 'player_idle_d' }
local PED_ORIGIN_HEIGHT <const> = 1.0
local SEAT_PROMPT_HEIGHT <const> = 0.6
local ZONE_HEIGHT <const> = 1.5
local currentChairId = nil
local isHandledByBarber = false
local oldPartialSkin = nil
m.activeHairOverlay = nil

m.barberDict = 'misshair_shop@barbers'

m.barberChairsById = {}
m.barberBusyChairs = {}

local function getRandomIdleAnim()
    return IDLE_ANIMS[math.random(1, #IDLE_ANIMS)]
end

local function getFloorCoords(coords)
    return coords.xyz - vec3(0.0, 0.0, PED_ORIGIN_HEIGHT)
end

local function leaveChair(chairId, doNotTellServer)
    local chair = m.barberChairsById[chairId]
    local coords = chair and chair.coords

    if coords then
        local animDuration <const> = 2100
        local playerPed = CPlayer().Ped

        TaskPlayAnimAdvanced(playerPed, m.barberDict, 'player_exitchair', coords.x, coords.y, coords.z, 0.0, 0.0, coords.w, 8.0, -8.0, animDuration, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME | rageE.AF.NOT_INTERRUPTABLE)
        Wait(animDuration)

        SetPedCanLegIk(playerPed, true)
        SetPedLegIkMode(playerPed, 2)
    end

    if not doNotTellServer then
        m:EmitServer('barber:leftChair')
    end

    currentChairId = nil

    if isHandledByBarber then
        isHandledByBarber = false
    end

    if oldPartialSkin then
        CPlayer.ApplyPartialSkin(oldPartialSkin)
        oldPartialSkin = nil
    end

    if m.activeHairOverlay then
        CPlayer.RestorePedDecorations()
        m.activeHairOverlay = nil
    end
end

local function tryToEnterChair(chairId)
    local chair = m.barberChairsById[chairId]
    if not chair then return end

    local coords = chair.coords

    m:TriggerServerCallback('barber:canEnterChair', function(canEnter)
        if not canEnter then
            GAME.Notification(i18n('barber_cannot_sit_here'))
            return
        end

        currentChairId = chairId

        local freeAnimDict <const> = GAME.RequestAnimDict(m.barberDict)
        local playerPed <const> = CPlayer().Ped

        TaskPlayAnimAdvanced(playerPed, m.barberDict, getRandomIdleAnim(), coords.x, coords.y, coords.z, 0.0, 0.0, coords.w, 8.0, -8.0, -1, rageE.AF.TURN_OFF_COLLISION | rageE.AF.HOLD_LAST_FRAME | rageE.AF.NOT_INTERRUPTABLE)
        SetPedCanLegIk(playerPed, false)
        SetPedLegIkMode(playerPed, 0)

        m:ThreadNow(function()
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

            while currentChairId do
                GAME.DisableAllAddonControlActions(E.AddonControlGroups.DEFAULT)

                if not isHandledByBarber then
                    GAME.HelpText(i18n('barber_wait_for_barber'))

                    if IsControlJustPressed(0, 194) then
                        leaveChair(chairId)
                    end
                else
                    GAME.HelpText(i18n('barber_taking_care_of_you'))
                end

                Wait(0)
            end

            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
            freeAnimDict()
        end)
    end, chairId)
end

local function refreshOldPartialSkin()
    oldPartialSkin = CPlayer.GetPartialSkin({
        "hair", "hairColor", "hairSecondColor",
        "eyebrows", "eyebrowsOpacity", "eyebrowsColor", "eyebrowsSecondColor",
        "facialHair", "facialHairOpacity", "facialHairColor", "facialHairSecondColor"
    })
end

local function isChairCustomerFree(chairId)
    local busy = m.barberBusyChairs[chairId]
    return busy == nil or busy == CPlayer().ServerID
end

local function createEmployeeZone(chairId)
    local chair = m.barberChairsById[chairId]
    if not chair or chair.employeeZone then
        return
    end

    local coords = chair.coords
    local zone = target.Circle({ coords = getFloorCoords(coords), radius = 1.0 }, { mode = 'prompt' })

    zone:ShowWhen(function()
        return CPlayer.GetCharacterSociety(chair.societyId) ~= nil
    end)

    local prompt = zone:AddOption(i18n('barber_take_customer'))

    prompt:on('select', function()
        if isChairCustomerFree(chairId) then
            GAME.Notification(i18n('barber_no_customer_on_chair'))
            return
        end

        s.HandleCustomer(chairId, function()
            zone:PauseHelp()

            m:Once('barberSessionLeft', function()
                zone:ResumeHelp()
            end)
        end)
    end)

    chair.employeeZone = zone
end


function s.RegisterChair(societyId, index, coords)
    local chairId = societyId .. ':' .. index
    local chair = { coords = coords, societyId = societyId, index = index }
    m.barberChairsById[chairId] = chair

    chair.seatTarget = target.Box({ coords = getFloorCoords(coords), width = 1.0, length = 1.0, heading = coords.w, z = { 0.0, ZONE_HEIGHT } }, {
        distance = 1.0,
        mode = 'prompt',
        promptOffset = vec3(0.0, 0.0, SEAT_PROMPT_HEIGHT)
    })

    local sitDown = chair.seatTarget:AddOption(i18n('barber_wait_option'), 'scissors')

    sitDown:ShowWhen(function()
        return currentChairId == nil
    end)

    sitDown:UnlockWhen(function()
        if not isChairCustomerFree(chairId) then
            return false, i18n('busy')
        end

        return true
    end)

    sitDown:on('select', function()
        tryToEnterChair(chairId)
    end)

    createEmployeeZone(chairId)
end

function s.UnregisterChairs(societyId)
    for chairId, chair in pairs(m.barberChairsById) do
        if chair.societyId == societyId then
            chair.seatTarget:Destroy()

            if chair.employeeZone then
                chair.employeeZone:Destroy()
            end

            m.barberChairsById[chairId] = nil
            m.barberBusyChairs[chairId] = nil
        end
    end
end

m:OnNet('barber:setPlayerAsHandled', function()
    isHandledByBarber = true
    refreshOldPartialSkin()
    m.activeHairOverlay = CPlayer.GetPedDecorationHairOverlay() or { collectionHash = nil, nameHash = nil }
end)

local LOOK_FIELDS <const> = {
    'hair', 'hairColor', 'hairSecondColor',
    'facialHair', 'facialHairOpacity', 'facialHairColor',
    'eyebrows', 'eyebrowsOpacity', 'eyebrowsColor',
}

m:OnNet('barber:previewLook', function(look)
    if not isHandledByBarber or type(look) ~= 'table' then
        return
    end

    local partialSkin = {}
    for i = 1, #LOOK_FIELDS do
        local field <const> = LOOK_FIELDS[i]
        if type(look[field]) == 'number' then
            partialSkin[field] = look[field]
        end
    end

    CPlayer.ApplyPartialSkin(partialSkin)

    local overlay <const> = look.hairOverlay
    if overlay == nil then
        return
    end

    local active <const> = m.activeHairOverlay
    CPlayer.RestorePedDecorations(function(decoration)
        return not active or decoration.collectionHash ~= active.collectionHash or decoration.nameHash ~= active.nameHash
    end)

    if type(overlay) == 'table' and type(overlay[1]) == 'number' and type(overlay[2]) == 'number' then
        AddPedDecorationFromHashes(CPlayer().Ped, overlay[1], overlay[2])
    end
end)

m:OnNet('barber:sendBasketProposalToCustomer', function(basket)
    local function accept(paymentMethod)
        m:TriggerServerCallback('barber:acceptBasketProposal', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(s.Errors[errorCode]))
                return
            end

            barberMod.ApplyBasket(CPlayer.Get('GM').character, basket)
            refreshOldPartialSkin()
            m.activeHairOverlay = CPlayer.GetPedDecorationHairOverlay() or { collectionHash = nil, nameHash = nil }
        end, paymentMethod)
    end

    if CFG.UseAutomaticPaymentSystem then
        local price <const> = barberMod.GetBasketPrice(basket, CPlayer.GetModel())

        paymentGateway.OpenPaymentMenu(price, true, nil, function(paymentMethod)
            if not paymentMethod then
                m:EmitServer('barber:denyBasketProposal')
                return
            end

            accept(paymentMethod)
        end)
    else
        GAME.ChoiceNotification(i18n('barber_shop'), i18n('offer'), i18n('barber_accept_changes'), nil, nil, function()
            accept(nil)
        end, function()
            m:EmitServer('barber:denyBasketProposal')
        end)
    end
end)

m:OnNet('barber:leaveChair', function()
    if not currentChairId then return end

    leaveChair(currentChairId, true)
end)

m:OnStart(function()
    if DEV then
        RegisterCommand('barber', function()
            local firstChairId = next(m.barberChairsById)
            if firstChairId then
                tryToEnterChair(firstChairId)
            end
        end)
    end
end)
