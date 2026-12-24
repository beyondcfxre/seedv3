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

local barberMod = Modules.Get('barbers-gta5')

local isHandlingCustomer = false
local lastJobId = nil
local pendingProposal = nil

local function leaveBarberSession(force)
    barberMod.CloseBarberArtistUI()

    if not force then
        local dict <const> = 'misshair_shop@hair_dressers'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(CPlayer().Ped, dict, 'keeper_exitchair', 8.0, -8.0, 5000, rageE.AF.HIDE_WEAPON)
        freeAnimDict()
    else
        ClearPedTasks(CPlayer().Ped)
    end

    isHandlingCustomer = false
    pendingProposal = nil

    if not force then
        m:EmitServer('barber:stopSession')
    end

    m:Emit('barberSessionLeft')
end

local function openArtistUI(customerPed, customerSkin)
    local opened = barberMod.OpenBarberArtistUI(customerPed, customerSkin, {
        preview = function(look)
            m:EmitServer('barber:previewOnCustomer', lastJobId, look)
        end,
        propose = function(basket, answer)
            if pendingProposal then
                answer(false)
                return
            end

            pendingProposal = { answer = answer }

            m:TriggerServerCallback('barber:proposeBasketToCustomer', function(errorCode)
                if errorCode then
                    pendingProposal = nil
                    GAME.Notification(i18n(s.Errors[errorCode] or s.Errors[0x1]))
                    answer(false)
                    return
                end

                GAME.Notification(i18n('barber_changes_proposed'))
            end, lastJobId, basket)
        end,
        close = function()
            leaveBarberSession()
        end
    }, CFG.UseAutomaticPaymentSystem == true)

    if not opened then
        leaveBarberSession()
    end
end

function s.HandleCustomer(chairId, doneCb)
    if isHandlingCustomer then return end

    local chair = m.barberChairsById[chairId]
    if not chair then return end

    local coords = chair.coords
    isHandlingCustomer = true
    lastJobId = chair.societyId

    local playerPed = CPlayer().Ped

    GAME.TurnTo(playerPed, coords, { timeout = 5000 })

    m:TriggerServerCallback('barber:handleCustomer', function(errorCode, svCustomerSkin)
        if errorCode then
            isHandlingCustomer = false
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        local customerSrc = m.barberBusyChairs[chairId]
        if not customerSrc then
            isHandlingCustomer = false
            GAME.Notification(i18n('generic_error'))
            return
        end

        local freeAnimDict = GAME.RequestAnimDict(m.barberDict)
        TaskPlayAnim(playerPed, m.barberDict, 'keeper_base', 8.0, -8.0, -1, rageE.AF.LOOPING | rageE.AF.HIDE_WEAPON | rageE.AF.TURN_OFF_COLLISION)
        freeAnimDict()

        local targetPlayer = GetPlayerFromServerId(customerSrc)
        local targetPlayerPed = GetPlayerPed(targetPlayer)

        TaskLookAtEntity(playerPed, targetPlayerPed, -1, 2048, 3)

        openArtistUI(targetPlayerPed, svCustomerSkin)

        m:ThreadNow(function()
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

            while isHandlingCustomer do
                GAME.DisableAllAddonControlActions()
                DisableAllControlActions(0)
                EnableControlAction(0, 249 , true)
                Wait(0)
            end

            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        end)

        if doneCb then
            doneCb()
        end
    end, chair.societyId, chairId)
end

m:OnNet('barber:updateBusyChairs', function(busyChairs)
    for chairId, playerServerId in pairs(busyChairs) do
        m.barberBusyChairs[chairId] = playerServerId
    end

    IO.Debug('Received busy chairs', Utils.StringSerializer(busyChairs))
end)

m:OnNet('barber:updateBusyChairPlayer', function(chairId, playerServerId)
    m.barberBusyChairs[chairId] = playerServerId
end)

m:OnNet('barber:proposalAnswered', function(accepted)
    if accepted then
        local anim <const> = 'keeper_idle_b'
        local animFlag <const> = rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.HIDE_WEAPON | rageE.AF.TURN_OFF_COLLISION
        local playerPed = CPlayer().Ped
        local freeAnimDict = GAME.RequestAnimDict(m.barberDict)

        TaskPlayAnim(playerPed, m.barberDict, anim, 8.0, -8.0, -1, animFlag)
        freeAnimDict()
    end

    local proposal = pendingProposal
    pendingProposal = nil

    if not proposal then
        return
    end

    GAME.Notification(i18n(accepted and 'barber_customer_accepted' or 'barber_customer_refused'))
    proposal.answer(accepted)
end)

m:OnNet('barber:stopBarberSession', function()
    leaveBarberSession(true)
end)
