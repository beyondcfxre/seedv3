--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')
local CFG = m:CFG()

local paymentGateway = Modules.Get('payment-gateway-gta5')

local eco = Modules.Get('economy')

local worldEditorMod = Modules.Get('world-editor')

local currentSchool = nil

function m.GetNearestSchool()
    local manager = worldEditorMod.GetNodeManager('driving-schools')
    if not manager then
        return nil
    end

    local coords = CPlayer().Coords
    local nearestSchool = nil
    local nearestDistance = math.huge

    for _, school in pairs(manager:GetAllNodes()) do
        local distance = #(school.npc.coords - coords)
        if distance < nearestDistance and distance <= 30.0 then
            nearestDistance = distance
            nearestSchool = school
        end
    end

    return nearestSchool
end

function m.GetLicenseCatalog()
    local manager = worldEditorMod.GetNodeManager('driving-school-licenses')
    if not manager then
        return {}
    end

    local seen = {}
    local catalog = {}
    for _, license in pairs(manager:GetAllNodes()) do
        if not seen[license.licenseType] then
            seen[license.licenseType] = true
            catalog[#catalog + 1] = { name = license.licenseType, label = license.label }
        end
    end

    return catalog
end

function m.OpenDrivingMenu(school)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    school.npc:SetFocused(true)
    currentSchool = school

    m.drivingMenu:Reset()

    for i = 1, #school.licenses do
        local license = school.licenses[i]
        local price = eco.SA(license.price, eco.AT.LIFE_COSTS)

        local licenseBtn = m.drivingMenu:AddButton(('%s %s'):format(i18nU('license'), license.label)):SetIcon('id-card')
        licenseBtn:SetRightText(SEED.LocalizeCurrency(price, 'cash', true))

        licenseBtn:on('buttonPress', function()
            paymentGateway.OpenPaymentMenu(price, true, m.drivingMenu, function(paymentMethod)
                if not paymentMethod then
                    return
                end

                m:TriggerServerCallback('payDrivingTest', function(errorLocale)
                    if errorLocale then
                        GAME.Notification(i18n(errorLocale))
                        return
                    end

                    m.drivingMenu:Show(false)
                end, paymentMethod, license.licenseType)
            end, true)
        end)
    end

    m.drivingMenu:Show(true)
end

function m.CreateDrivingMenu()
    m.drivingMenu = SEED.Classes.xMenu('driving_menu', i18n('driving_school'), i18n('available_licenses'), true, true)

    m.drivingMenu:on('close', function(_, goingToMenu)
        if goingToMenu or not currentSchool then return end

        currentSchool.npc:SetFocused(false)
        currentSchool = nil
    end)
end

function m.PushInstructorNotification(text, customSubject)
    if not m.drivingSession then return end

    if not m.drivingSession.headshot then
        local headshot, headshotTxd = GAME.GetPedHeadshot(m.drivingSession.instructor, true)
        if not headshot then
            IO.Warn('Cannot get instructor headshot')
            return
        end

        if not m.drivingSession then
            UnregisterPedheadshot(headshot)
            return
        end

        m.drivingSession.headshot = { handle = headshot, txd = headshotTxd }
    end

    GAME.AdvancedNotification(i18nU('instructor'), customSubject or i18n('new_instruction'), text, m.drivingSession.headshot.txd)
end

function m.SetupDrivingVehicle(vehicle)
    local playerPed = CPlayer().Ped
    local playerId = CPlayer().ID

    SetPedIntoVehicle(playerPed, vehicle, -1)
    SetPedCanBeDraggedOut(playerPed, false)

    SetVehicleUndriveable(vehicle, true)
    SetVehicleFuelLevel(vehicle, 100.0)
end

function m.SetupLocalInstructor(instructor)
    local blipCFG = CFG.InstructorBlip

    if blipCFG then
        local blip = GAME.RegisterBlip(instructor)

        blip:SetSprite(blipCFG.sprite)
        blip:SetScale(blipCFG.scale)
        blip:SetName(blipCFG.name)
        blip:Init()

        m.drivingSession.instructorBlip = blip
    end
end

function m.SetGps(coords)
    GAME.SetGpsMultiRoute({ coords }, 9)
end

function m.CreateNextCheckpoint(checkpointIndex)
    if not m.drivingSession then return end

    local path = m.drivingSession.license.path
    if m.drivingSession.checkpoint == #path then return end

    if m.drivingSession.checkpointHandle then
        DeleteCheckpoint(m.drivingSession.checkpointHandle)
    end

    m.drivingSession.checkpoint = checkpointIndex or (m.drivingSession.checkpoint + 1)
    local checkpointNumber = m.drivingSession.checkpoint

    local checkpointData = path[m.drivingSession.checkpoint]
    local isLastCheckpoint = m.drivingSession.checkpoint == #path
    local checkpoint = CreateCheckpoint(not isLastCheckpoint and 15 or 21, checkpointData.coords.x, checkpointData.coords.y, checkpointData.coords.z + 1.5, 0.0, 0.0, 0.0, 1.5, 255, 255, 255, 255, 0)
    m.drivingSession.checkpointHandle = checkpoint

    m.SetGps(checkpointData.coords)
    m.PushInstructorNotification(i18n('new_max_speed', checkpointData.maxSpeed), i18n('new_info'))

    SEED.Thread(function()
        while m.drivingSession and m.drivingSession.checkpoint == checkpointNumber do
            local playerVehicle = CPlayer().Vehicle
            local vehicleCoords = GetEntityCoords(playerVehicle)
            local distance = #(vehicleCoords - checkpointData.coords)

            if distance <= 2.5 then
                DeleteCheckpoint(checkpoint)
                m.drivingSession.checkpointHandle = nil

                if not isLastCheckpoint then
                    m.CreateNextCheckpoint()
                    m:Emit('checkpointUsed')
                else
                    GAME.ClearGpsMultiRoute()
                    m:Emit('testDone')
                end

                return
            end

            Wait(100)
        end
    end)
end

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Blip') then
        worldEditorMod.RebuildNodes('driving-schools')
    end
end)

if not DEV then return end

m:OnStop(function()
    if m.drivingSession and m.drivingSession.headshot then
        IO.Debug('Unregister ped headshot', m.drivingSession.headshot.handle)
        UnregisterPedheadshot(m.drivingSession.headshot.handle)
    end
end)