--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")
local CFG = m:CFG()

local adminMod = Modules.Get('admin')

local vehicleMod = Modules.Get('vehicle')

local societyMod = Modules.Get('society')

local jobsbuilder = Modules.Get('jobsbuilder')

local keypadMod = Modules.Get('keypad')

function m.isEmergencyService()
    local currentJobs = jobsbuilder.GetCurrentJobs()
    local policeSchema = jobsbuilder.Schema('police')
    local firefighterSchema = jobsbuilder.Schema('firefighter')

    for i = 1, #currentJobs do
        local job = currentJobs[i]

        if policeSchema:IsJobActive(job) or firefighterSchema:IsJobActive(job) then
            return true
        end
    end

    return false
end

local propertyInfoMenu = nil

local plyPedHeadshotBase64 = nil
local plyPedHeadshotBase64At = nil

local function copyPropertyId(propertyId)
    SEED.CopyToClipboard(propertyId)

    GAME.Notification(i18n('property_id_copied'))
end

local function loadPropertyInfos(menu, propertyInfos)
    if not propertyInfoMenu then
        propertyInfoMenu = SEED.Classes.xMenu("property_info", i18n('property_infos'), i18nU('infos'), true, true)
    end

    propertyInfoMenu:Reset()
    propertyInfoMenu:AddButton(i18nU('id')):SetIcon('hash')
        :SetRightText(propertyInfos.id)
        :on('buttonPress', function()
            copyPropertyId(propertyInfos.id)
        end)
    propertyInfoMenu:AddButton(i18nU('owner')):SetIcon('user')
        :SetRightText(propertyInfos.owner)
    propertyInfoMenu:AddButton(i18nU('type')):SetIcon('tag')
        :SetRightText(m.PropertyTypeLabels[propertyInfos.type] or i18nU('unknown'))
    propertyInfoMenu:AddButton(i18nU('address')):SetIcon('map-pin')
        :SetRightText(propertyInfos.rpId)
    propertyInfoMenu:AddButton(i18nU('expiration')):SetIcon('calendar')
        :SetRightText(propertyInfos.readableExpirationDate or i18nU('never'))

    menu:SwitchTo(propertyInfoMenu)
end

local function addStaffDeletePropertyBtn(menu, propertyId)
    menu:AddButton(i18n('staff_delete_property')):SetIcon('trash-2'):on('buttonPress', function()
        local inputBox = SEED.Classes.InputBox(i18n('staff_delete_property'), {
            type = "text",
            placeholder = i18n('staff_delete_property_confirm_placeholder')
        })

        inputBox:on("confirmed", function(result)
            if type(result) ~= 'string' or result:lower() ~= i18n('delete') then
                GAME.Notification(i18n('staff_delete_property_confirm_failed'))
                inputBox:Close()
                return
            end

            inputBox:Close()

            m:TriggerServerCallback('staffDeleteProperty', function(deleteErrorCode)
                if deleteErrorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(deleteErrorCode)))
                    return
                end

                GAME.Notification(i18n('property_deleted'))
                menu:Show(false, true)
            end, propertyId)
        end)
    end)
end

function m.GetPassengers(veh)
    local passengers = {}
    for i = 0, GetVehicleMaxNumberOfPassengers(veh) do
        local passengerPed = GetPedInVehicleSeat(veh, i)
        if passengerPed > 0 and IsPedAPlayer(passengerPed) then
            local passengerId = NetworkGetPlayerIndexFromPed(passengerPed)
            local passengerServerId = GetPlayerServerId(passengerId)
            passengers[#passengers + 1] = passengerServerId
        end
    end

    return passengers
end

local function setEntryInfos(property, entryInfos)
    m.RememberDriverVehicle(nil)

    if CPlayer().InVehicle and property.type == m.PropertyType.GARAGE then
        local veh = CPlayer().Vehicle

        if NetworkGetEntityIsNetworked(veh) then
            entryInfos.withVehicle = NetworkGetNetworkIdFromEntity(veh)
            m.RememberDriverVehicle(entryInfos.withVehicle)
            m.BeginVehicleTransition()
            entryInfos.withVehicleDamageSyncedProps = vehicleMod.GetVehicleDamagesSyncedProps(veh)

            if entryInfos.withVehicle and GetVehicleNumberOfPassengers(veh) == 0 then
                return
            end

            entryInfos.passengers = m.GetPassengers(veh)
        end
    end
end

local doorBellAnimDict <const> = "anim@apt_trans@buzzer"
local doorBellAnimName <const> = "buzz_reg"
local doorBellSoundDelay <const> = 1200
local function playDoorBellAnimation()
    local freeAnimDict = GAME.RequestAnimDict(doorBellAnimDict)
    TaskPlayAnim(CPlayer().Ped, doorBellAnimDict, doorBellAnimName, 8.0, 1.0, -1, 0, 0.0, false, false, false)
    freeAnimDict()
    Wait(doorBellSoundDelay)
    SEED.PlaySoundFile("properties_bell.ogg", E.SoundTypes.EFFECT, 0.1)
    GAME.Notification(i18n('rang_door'))
end

function m.GeneratePropertyAccessMenu(propertyId, property, invitationState, permission, emergencyServiceEntry)
    local entryInfos = {}

    if CPlayer().InVehicle and property.type ~= m.PropertyType.GARAGE then
        return nil
    end

    local menu = SEED.Classes.xMenu("property_public", i18nU('property'), i18n('available_actions'), true, true)

    if emergencyServiceEntry then
        menu:AddButton(i18n('enter_property')):SetIcon('door-open'):on('buttonPress', function()
            m:TriggerServerCallback('enterProperty', function(enterErrorCode, propertyData, insidePermission)
                if enterErrorCode then
                    if type(enterErrorCode) == 'number' then
                        GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
                    end

                    return
                end

                menu:Show(false, true)

                m.EnterProperty(propertyData, insidePermission, 1, true)
            end, propertyId, entryInfos)
        end)
    elseif property.linked and permission < m.PropertyPlayerPermission.MEMBER then
        menu:AddButton(i18n('linked_garage_private')):SetIcon('lock')
    elseif permission < m.PropertyPlayerPermission.MEMBER then
        menu:AddButton(i18n('enter_property_pin'), i18n('enter_property_pin_desc')):SetIcon('key-round'):on("buttonPress", function()
            keypadMod.Open({
                minDigits = 4,
                maxDigits = 6,
                verify = function(code, reply)
                    entryInfos.pinCode = code
                    setEntryInfos(property, entryInfos)

                    m:TriggerServerCallback('enterProperty', function(enterErrorCode, propertyData)
                        if enterErrorCode then
                            m.AbortVehicleTransition()

                            if type(enterErrorCode) == 'number' then
                                GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
                            end

                            reply(false, enterErrorCode == 0x9 or type(enterErrorCode) ~= 'number')
                            return
                        end

                        reply(true)
                        menu:Show(false, true)
                        GAME.Notification(i18n('door_unlocked'))
                        Wait(1000)

                        if keypadMod.IsOpen() then
                            keypadMod.Close()
                        end

                        m.EnterProperty(propertyData, m.PropertyPlayerPermission.GUEST, 1, true)
                    end, propertyId, entryInfos)
                end,
            })
        end)

        if invitationState == m.PropertyInvitationState.GRANTED then
            menu:AddButton(i18n('enter_property_guest'), i18n('enter_property_guest_desc')):SetIcon('door-open'):on("buttonPress", function()
                entryInfos.invited = true
                setEntryInfos(property, entryInfos)

                m:TriggerServerCallback('enterProperty', function(enterErrorCode, propertyData)
                    if enterErrorCode then
                        m.AbortVehicleTransition()

                        if type(enterErrorCode) == 'number' then
                            GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
                        end

                        return
                    end

                    menu:Show(false, true)
                    m.EnterProperty(propertyData, m.PropertyPlayerPermission.GUEST, 1, true)
                end, propertyId, entryInfos)
            end)
        elseif not property.shared then
            menu:AddButton(i18n('ring_door')):SetIcon('bell'):on("buttonPress", function()
                if plyPedHeadshotBase64At == nil or GetGameTimer() > (plyPedHeadshotBase64At + 15000) then
                    local p = promise.new()

                    GAME.GetPedHeadshotBase64(CPlayer().Ped, false, function(err, base64)
                        if err then
                            IO.Warn(err)
                            p:resolve(nil)
                            return
                        end

                        p:resolve(base64)
                    end)

                    local base64 = Citizen.Await(p)
                    if base64 then
                        plyPedHeadshotBase64 = base64
                        plyPedHeadshotBase64At = GetGameTimer()
                    end
                end

                m:TriggerServerCallback("playerRang", function(rangErrorCode)
                    if rangErrorCode then
                        GAME.Notification(i18n(m.GetErrorLocale(rangErrorCode)))
                        return
                    end

                    menu:Show(false, true)

                    playDoorBellAnimation()
                end, propertyId, plyPedHeadshotBase64)
            end)
        end

    else
        menu:AddButton(i18n('enter_your_property')):SetIcon('house'):on('buttonPress', function()
            setEntryInfos(property, entryInfos)

            m:TriggerServerCallback('enterProperty', function(enterErrorCode, propertyData)
                if enterErrorCode then
                    m.AbortVehicleTransition()

                    if type(enterErrorCode) == 'number' then
                        GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
                    end

                    return
                end

                menu:Show(false, true)
                m.EnterProperty(propertyData, permission, 1, true)
            end, propertyId, entryInfos)
        end)
    end

    if adminMod.staffMode or CPlayer.HasPermission('bypass_staff_mode') then
        menu:AddSeparator('STAFF')

        menu:AddButton(i18n('enter_property')):SetIcon('door-open'):on('buttonPress', function()
            entryInfos.asStaff = true
            setEntryInfos(property, entryInfos)

            m:TriggerServerCallback('enterProperty', function(enterErrorCode, propertyData)
                if enterErrorCode then
                    m.AbortVehicleTransition()

                    if type(enterErrorCode) == 'number' then
                        GAME.Notification(i18n(m.GetErrorLocale(enterErrorCode)))
                    end

                    return
                end

                menu:Show(false, true)
                m.EnterProperty(propertyData, m.PropertyPlayerPermission.STAFF, 1, true)
            end, propertyId, entryInfos)
        end)

        menu:AddButton(i18n('property_infos')):SetIcon('info'):on('buttonPress', function()
            m:TriggerServerCallback('staffGetPropertyInfos', function(data)
                if data.err then
                    GAME.Notification(i18n(m.GetErrorLocale(data.err)))
                    return
                end

                loadPropertyInfos(menu, data.propertyInfos)
            end, propertyId)
        end)

        menu:AddButton(i18n('copy_property_id')):SetIcon('copy'):on('buttonPress', function()
            copyPropertyId(propertyId)
        end)

        local assignPlayerInput = menu:AddInput(i18n('assign_to_player'), nil, i18n('player_id')):SetIcon('user-plus')
        assignPlayerInput:on('inputChange', function(value)
            local playerId = tonumber(value)
            if not playerId then
                GAME.Notification(i18n('invalid_input'))
                assignPlayerInput:SetValue(nil)
                return
            end

            m:EmitServerCb('staffAssignPropertyToPlayer', function(assignErrorCode)
                if assignErrorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(assignErrorCode)))
                    return
                end

                GAME.Notification(i18n('property_assigned'))
                menu:Show(false, true)
            end, playerId, propertyId)
        end)

        menu:AddButton(i18n('assign_to_society')):SetIcon('building-2'):on('buttonPress', function()
            societyMod.OpenSocietyPickerMenu(false, nil, nil, menu, function(chosenSociety, cancelled)
                if cancelled then
                    return
                end

                m:EmitServerCb('staffAssignPropertyToSociety', function(assignErrorCode)
                    if assignErrorCode then
                        GAME.Notification(i18n(m.GetErrorLocale(assignErrorCode)))
                        return
                    end

                    GAME.Notification(i18n('property_assigned'))
                    menu:Show(false, true)
                end, chosenSociety, propertyId)
            end)
        end)

        menu:AddButton(i18n('property_kick_all')):SetIcon('users'):on('buttonPress', function()
            m:TriggerServerCallback('staffKickAllProperty', function(kickErrorCode)
                if kickErrorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(kickErrorCode)))
                    return
                end

                GAME.Notification(i18n('property_kicked_all'))
                menu:Show(false, true)
            end, propertyId)
        end)

        menu:AddButton(i18n('kick_holder')):SetIcon('user-x'):on('buttonPress', function()
            m:TriggerServerCallback('staffKickHolder', function(kickErrorCode)
                if kickErrorCode then
                    GAME.Notification(i18n(m.GetErrorLocale(kickErrorCode)))
                    return
                end

                GAME.Notification(i18n('holder_kicked'))
                menu:Show(false, true)
            end, propertyId)
        end)

        addStaffDeletePropertyBtn(menu, propertyId)
    end

    return menu
end

function m.OpenSinglePropertyMenu(propertyId, property, fromMenu)
    m:TriggerServerCallback("openPropertyPublicMenu", function(errorCode, invitationState, permission, emergencyServiceEntry)
        if errorCode then
            GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
            return
        end

        local propertyMenu <const> = m.GeneratePropertyAccessMenu(propertyId, property, invitationState, permission, emergencyServiceEntry)
        if fromMenu then
            fromMenu:SwitchTo(propertyMenu)
            return
        end

        propertyMenu:Show(true)
    end, propertyId)
end

function m.OpenBuildingPropertyMenu(propertyId, property, showOwnedOnly)
    m:TriggerServerCallback("requestChildProperties", function(errorCode, childProperties)
        if errorCode then
            GAME.Notification(i18n(m.GetErrorLocale(errorCode)))
            return
        end

        table.sort(childProperties, function(a, b)
            local aPerm = a.permission or m.PropertyPlayerPermission.GUEST
            local bPerm = b.permission or m.PropertyPlayerPermission.GUEST

            if aPerm == bPerm then
                return a.rpId < b.rpId
            end

            return aPerm > bPerm
        end)

        local menu = SEED.Classes.xMenu("property_building", i18nU('building'), i18nU('apartments'), true, true)
        menu:SetSearchable(true, i18n('search_property'))

        if #childProperties > 0 then
            for i = 1, #childProperties do
                local childProperty <const> = childProperties[i]
                if showOwnedOnly and childProperty.permission ~= m.PropertyPlayerPermission.OWNER then
                    goto continue
                end

                local childPropertyBtn = menu:AddButton(childProperty.rpId):SetIcon('house')
                if childProperty.permission == m.PropertyPlayerPermission.OWNER then
                    childPropertyBtn:SetRightText(i18nU('owner'))
                elseif childProperty.permission == m.PropertyPlayerPermission.ROOMMATE then
                    childPropertyBtn:SetRightText(i18nU('roommate'))
                end

                childPropertyBtn:on("buttonPress", function()
                    m.OpenSinglePropertyMenu(childProperty.id, childProperty, menu)
                end)

                :: continue ::
            end
        else
            menu:AddButton(i18n('property_no_apartment')):SetIcon('house')
        end

        if adminMod.staffMode or CPlayer.HasPermission('bypass_staff_mode') then
            menu:AddSeparator('STAFF')

            menu:AddButton(i18n('copy_property_id')):SetIcon('copy'):on('buttonPress', function()
                copyPropertyId(propertyId)
            end)

            addStaffDeletePropertyBtn(menu, propertyId)
        end

        menu:Show(true)
    end, propertyId)
end

function m.OpenPropertyMenu(propertyId, property)
    if property.type == m.PropertyType.BUILDING then
        local scriptedProperty = m.GetScriptedProperty(propertyId)
        return m.OpenBuildingPropertyMenu(propertyId, property, scriptedProperty and scriptedProperty.extra.showOwnedOnly)
    end

    m.OpenSinglePropertyMenu(propertyId, property)
end

m:OnStart(function()
    local doorsMod = Modules.Get('doors-gta5')
    if not doorsMod then
        return
    end

    doorsMod.RegisterBreachTargets('property', function(coords, reach)
        local targets = {}

        for propertyId, target in pairs(m.GetPropertyEntrancesNear(coords, reach)) do
            targets[#targets + 1] = { id = propertyId, coords = target.coords }
        end

        return targets
    end)
end)
