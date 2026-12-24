--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('government')
local CFG = s:Get('cfg')

local npcs = Modules.Get('npcs')

local eco = Modules.Get('economy')

local paymentGateway = Modules.Get('payment-gateway-gta5')

local screenshot = Modules.Get('screenshot')

local ui = Modules.Get('ui')

local worldEditorMod = Modules.Get('world-editor')

local currentPed = nil
local currentPedIndex = nil
local idCardMenu = nil
local idCardButton = nil
local isPhotoTakingActive = false
local spawnedPeds, spawnedBlips = {}, {}

local function leaveSpot()
    if not currentPed then
        return
    end

    currentPed:SetFocused(false)
    currentPed = nil
    currentPedIndex = nil
end

local function destroyPeds()
    if idCardMenu then
        idCardMenu:Show(false)
    end

    leaveSpot()

    for i = 1, #spawnedPeds do
        spawnedPeds[i]:Destroy()
    end

    for i = 1, #spawnedBlips do
        spawnedBlips[i]:Destroy()
    end

    table.wipe(spawnedPeds)
    table.wipe(spawnedBlips)
end

local function createPeds()
    if not CFG.EnableIdCardPed then
        return
    end

    for i = 1, #(CFG.IdCardPeds or {}) do
        local pedCfg = CFG.IdCardPeds[i]
        local ped = nil

        ped = npcs.CreateLocalNpc(pedCfg.model, pedCfg.coords.xyz, pedCfg.coords.w, i18n('government_grade_employee'), function()
            currentPed = ped
            currentPedIndex = i

            ped:SetFocused(true)
            idCardMenu:Show(true)
        end)

        ped:on('streamedIn', function(pedHandle)
            SetPedCanLegIk(pedHandle, false)
            SetPedLegIkMode(pedHandle, 0)
            SetBlockingOfNonTemporaryEvents(pedHandle, true)
            SetEntityInvincible(pedHandle, true)
            TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(true), -1, false)
            FreezeEntityPosition(pedHandle, true)
        end)

        spawnedPeds[#spawnedPeds + 1] = ped

        local blipCfg = CFG.IdCardPedBlip
        local blip = GAME.RegisterBlip(pedCfg.coords)
        blip:SetSprite(blipCfg.sprite)
        blip:SetName(blipCfg.name)
        blip:SetColour(blipCfg.colour)
        blip:Init()

        spawnedBlips[#spawnedBlips + 1] = blip
    end
end

local function refreshPeds()
    destroyPeds()
    createPeds()
end

local function spawnClonePed()
    local coords = CFG.IdCardPhotoCoords
    local clonePed = GAME.ClonePed(CPlayer().Ped, false, false, true)

    SetEntityCoords(clonePed, coords.x, coords.y, coords.z, false, false, false)
    SetEntityHeading(clonePed, coords.w)
    FreezeEntityPosition(clonePed, true)
    SetBlockingOfNonTemporaryEvents(clonePed, true)
    SetEntityCollision(clonePed, false, false)
    SetEntityInvincible(clonePed, true)
    GAME.StartPedIdleShopAnim(clonePed)

    return clonePed
end

local function createCam(clonePed)
    local camCoords = GetOffsetFromEntityInWorldCoords(clonePed, 0.0, 0.7, 0.6)
    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

    SetCamCoord(cam, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtPedBone(cam, clonePed, GetPedBoneIndex(clonePed, rageE.PedBoneTag.IK_Head), 0.0, 0.0, 0.5, true)
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, false)

    TaskLookAtCoord(clonePed, camCoords.x, camCoords.y, camCoords.z, -1)

    return cam
end

local function destroyCam(cam)
    SetCamActive(cam, false)
    RenderScriptCams(false, false, 0, false, false)
    GAME.DestroyCam(cam)
end

local function setupPhoto()
    FreezeEntityPosition(CPlayer().Ped, true)

    DisplayRadar(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)

    local clonePed = spawnClonePed()
    local cam = createCam(clonePed)

    Wait(1000)

    screenshot.Focus(true, false)

    isPhotoTakingActive = true
    m:Emit('photoTakingStarted')

    local p = promise.new()

    screenshot.RequestScreenshotUpload('https://fmapi.net/api/image', 'image', {
        encoding = 'jpg',
        quality = 0.70,
        selectionMode = true,
        width = 500,
        height = 500,
        headers = { Authorization = 'kFL6y6vdyu1Zs6Pwsj2nYAlHuGDi17CH' }
    }, function(imgUrl, _, isStartEvent)
        if isStartEvent then
            return
        end

        isPhotoTakingActive = false
        p:resolve(imgUrl)
    end)

    local imgUrl = Citizen.Await(p)

    screenshot.Unfocus()

    FreezeEntityPosition(CPlayer().Ped, false)

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)

    GAME.DeleteEntity(clonePed)
    destroyCam(cam)

    m:TriggerServerCallback('government:doneAutoCraftIdCard', function(errorCode)
        if errorCode then
            GAME.Notification(i18n(s.Errors[errorCode]))
            return
        end

        GAME.Notification(i18n('government_id_card_obtained'))
    end, imgUrl)
end

local function createMenu()
    idCardMenu = SEED.Classes.xMenu('id_card_menu', i18n('government'), i18n('available_actions'), true, true)

    idCardMenu:on('close', function(_, goingToMenu)
        if goingToMenu then
            return
        end

        leaveSpot()
    end)

    idCardButton = idCardMenu:AddButton(i18n('government_request_id_card')):SetIcon('id-card')
    idCardButton:SetRightText(eco.SLA(CFG.IdCardPedPrice, eco.AT.MIXED, 'cash', true)):on('buttonPress', function()
        paymentGateway.OpenPaymentMenu(eco.SA(CFG.IdCardPedPrice, eco.AT.MIXED), true, idCardMenu, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:TriggerServerCallback('government:startAutoCraftIdCard', function(errorCode)
                if errorCode then
                    GAME.Notification(i18n(s.Errors[errorCode]))
                    return
                end

                setupPhoto()
            end, currentPedIndex, paymentMethod)

            leaveSpot()
        end, true, true)
    end)
end

m:On('photoTakingStarted', function()
    while isPhotoTakingActive do
        DisableAllControlActions(0)
        DisableAllControlActions(1)
        DisableAllControlActions(2)
        GAME.DisableAllAddonControlActions()

        GAME.HelpText(i18n('government_take_photo_help'))
        Wait(0)
    end
end)

m:OnStart(function()
    createMenu()
    refreshPeds()
end)

local function refreshPrice()
    if idCardButton then
        idCardButton:SetRightText(eco.SLA(CFG.IdCardPedPrice, eco.AT.MIXED, 'cash', true))
    end
end

s:on('settingsInit', function()
    refreshPrice()
    refreshPeds()
end)

s:on('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'IdCardPedPrice') then
        refreshPrice()
    end

    if worldEditorMod.HasSettingChanged(changed, 'EnableIdCardPed', 'IdCardPeds', 'IdCardPedBlip') then
        refreshPeds()
    end
end)