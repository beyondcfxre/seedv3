--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('tattoo')
local CFG = s:Get('cfg')

local tattoosMod = Modules.Get('tattoos-gta5')
local ui = Modules.Get('ui')

local isHandlingCustomer = false
local lastJobId = nil
local pendingProposal = nil
local customerCam = nil
local lastUpdateGroup = nil

local BACK_TATTOOS_FACINGS <const> = {
    [1] = true,
    [5] = true,
    [7] = true
}

local function destroyCam(cam)
    GAME.DestroyCam(cam)
    RenderScriptCams(false, false, 0, false, false)

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
end

local function leaveTattooSession(force)
    tattoosMod.CloseTattooArtistUI()

    ClearPedTasks(CPlayer().Ped)

    isHandlingCustomer = false
    pendingProposal = nil

    if not force then
        m:EmitServer('tattoo:stopSession')
    end

    m:Emit('tattooSessionLeft')
end

local function createCam(customerPed, camOffsetFromCustomer, camFov, oldCam)
    if not oldCam then
        DisplayRadar(false)
        ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    end

    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)
    local customerRot = GetEntityRotation(customerPed)
    local camCoords = GetOffsetFromEntityInWorldCoords(customerPed, camOffsetFromCustomer.x, camOffsetFromCustomer.y, camOffsetFromCustomer.z)

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    SetCamRot(cam, -90.0, 0.0, customerRot.z)
    SetCamFov(cam, camFov)

    if not oldCam then
        SetCamActive(cam, true)
    else
        SetCamActiveWithInterp(cam, oldCam, 250, 1, 1)
    end

    RenderScriptCams(true, false, 0, true, false)

    return cam
end

local function getCamOffsetForUpdateGroup(updateGroup)
    local camOffset = CFG.UpdateGroupsCamOffsets[updateGroup]
    if camOffset then
        return camOffset, 55.0
    end

    return vec3(0.0, 0.0, 1.0), 60.0
end

local function openArtistUI(customerPed, customerTattoos)
    local opened = tattoosMod.OpenTattooArtistUI(customerPed, customerTattoos, {
        preview = function(item)
            m:EmitServer('tattoo:tryToApplyToCustomer', lastJobId, item.collection, item.preset, item.facing, item.updateGroup)
        end,
        clearPreview = function()
            m:EmitServer('tattoo:clearCustomerPreview', lastJobId)
        end,
        propose = function(item, answer)
            if pendingProposal then
                answer(false)
                return
            end

            pendingProposal = { normalizeHash(item.collection), normalizeHash(item.preset), answer = answer }

            m:TriggerServerCallback('tattoo:proposeTattoo', function(errorCode)
                if errorCode then
                    pendingProposal = nil
                    GAME.Notification(CFG.Errors[errorCode] or CFG.Errors[0x1])
                    answer(false)
                    return
                end

                GAME.Notification(i18n('tattoo_proposal_sent'))
            end, lastJobId, item.collection, item.preset)
        end,
        close = function()
            m:EmitServer('tattoo:restoreCustomerTattoos', lastJobId)
            leaveTattooSession()
        end
    })

    if not opened then
        leaveTattooSession()
    end
end

function s.HandleCustomer(chairId, doneCb)
    if isHandlingCustomer then return end

    local chair = m.tattooChairsById[chairId]
    if not chair then return end

    local coords = chair.coords

    if m.tattooBusyChairs[chairId] == CPlayer().ServerID then
        GAME.Notification(i18n('tattoo_cannot_tattoo_yourself'))
        return
    end

    isHandlingCustomer = true
    lastJobId = chair.societyId

    local playerPed = CPlayer().Ped

    GAME.TurnTo(playerPed, coords, { timeout = 5000 })

    m:TriggerServerCallback('tattoo:handleCustomer', function(errorCode, svCustomerTattoos)
        if errorCode then
            isHandlingCustomer = false
            GAME.Notification(CFG.Errors[errorCode])
            return
        end

        local customerSrc = m.tattooBusyChairs[chairId]
        if not customerSrc then
            isHandlingCustomer = false
            GAME.Notification(CFG.Errors[0x1])
            return
        end

        local dict <const> = 'misstattoo_parlour@shop_ig_4'
        local freeAnimDict = GAME.RequestAnimDict(dict)
        TaskPlayAnim(CPlayer().Ped, dict, 'tattooist_loop', 8.0, -8.0, -1, rageE.AF.LOOPING | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON | rageE.AF.UPPERBODY, 0.0, false, false, false)
        freeAnimDict()

        local customerPlayer = GetPlayerFromServerId(customerSrc)
        local customerPlayerPed = GetPlayerPed(customerPlayer)

        openArtistUI(customerPlayerPed, svCustomerTattoos)

        local customerZone = chair.customerZone
        if customerZone then
            customerZone:PauseHelp()
        end

        m:ThreadNow(function()
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

            while isHandlingCustomer do
                GAME.DisableAllAddonControlActions()
                DisableAllControlActions(0)
                EnableControlAction(0, 249 , true)
                EnableControlAction(0, 1 , true)
                EnableControlAction(0, 2 , true)
                Wait(0)
            end

            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

            if customerZone then
                customerZone:ResumeHelp()
            end
        end)

        if doneCb then
            doneCb()
        end
    end, chair.societyId, chairId)
end

m:OnNet('tattoo:applyToCustomer', function(collectionHash, preset, facing, updateGroup)
    local playerPed = CPlayer().Ped

    CPlayer.RestorePedDecorations()
    AddPedDecorationFromHashes(playerPed, collectionHash, preset)

    local neededAnim = BACK_TATTOOS_FACINGS[facing] and s.chairAnims.front or s.chairAnims.back
    if not IsEntityPlayingAnim(playerPed, neededAnim.dict, neededAnim.anim, 3) then
        local animFlags <const> = rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON
        TaskPlayAnim(playerPed, neededAnim.dict, neededAnim.anim, 8.0, -8.0, -1, animFlags)
    end

    if not customerCam then
        local offset, fov = getCamOffsetForUpdateGroup(updateGroup)
        customerCam = createCam(playerPed, offset, fov)
    elseif updateGroup ~= lastUpdateGroup then
        local offset, fov = getCamOffsetForUpdateGroup(updateGroup)
        local newCam = createCam(playerPed, offset, fov, customerCam)

        GAME.DestroyCam(customerCam)
        customerCam = newCam
    end

    lastUpdateGroup = updateGroup
end)

m:OnNet('tattoo:clearPreview', function()
    CPlayer.RestorePedDecorations()
end)

m:OnNet('tattoo:restoreTattoos', function()
    if customerCam then
        destroyCam(customerCam)
        customerCam = nil
    end

    CPlayer.RestorePedDecorations()
end)

m:OnNet('tattoo:sendTattooProposal', function(collectionHash, preset, isRemoval)
    GAME.ChoiceNotification(i18n('jobsbuilder_schema_tattoo'), not isRemoval and i18n('tattoo_new_tattoo') or i18n('tattoo_removal'), i18n('tattoo_do_you_accept'), nil, nil, function()
        m:TriggerServerCallback('tattoo:acceptProposal', function(errorCode)
            if errorCode then
                GAME.Notification(CFG.Errors[errorCode])
                return
            end

            collectionHash, preset = normalizeHash(collectionHash), normalizeHash(preset)

            local charSkin = CPlayer.Get('GM').character.skin
            if not isRemoval then
                CPlayer.AddPedDecoration(collectionHash, preset)
                charSkin:AddDecoration(collectionHash, preset)
            else
                CPlayer.RemovePedDecoration(collectionHash, preset)
                charSkin:RemoveDecoration(collectionHash, preset)
            end
        end)
    end, function()
        m:EmitServer('tattoo:denyProposal')
    end)
end)

m:OnNet('tattoo:updateBusyChairs', function(busyChairs)
    for chairId, playerServerId in pairs(busyChairs) do
        m.tattooBusyChairs[chairId] = playerServerId
    end

    IO.Debug('tattoo: Received busy chairs', Utils.StringSerializer(busyChairs))
end)

m:OnNet('tattoo:updateBusyChairPlayer', function(chairId, playerServerId)
    m.tattooBusyChairs[chairId] = playerServerId
end)

m:OnNet('tattoo:proposalAnswered', function(accepted)
    local proposal = pendingProposal
    pendingProposal = nil

    if not proposal then
        return
    end

    GAME.Notification(i18n(accepted and 'tattoo_customer_accepted' or 'tattoo_customer_refused'))
    proposal.answer(accepted)
end)

m:OnNet('tattoo:stopTattooistSession', function()
    leaveTattooSession(true)
end)

s.CreateCam = createCam
s.DestroyCam = destroyCam