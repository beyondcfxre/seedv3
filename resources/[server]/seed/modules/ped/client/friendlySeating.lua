--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_RDR3 then return end

local m = iAm('ped')
local DEFAULT_PLAYERS_RELATIONSHIP <const> = 5
local SELECT_PROMPT_KEY, CONFIRM_PROMPT_KEY, CANCEL_PROMPT_KEY = `INPUT_DOCUMENT_PAGE_NEXT`, `INPUT_SWITCH_SHOULDER`, `INPUT_INTERACT_LOCKON_ANIMAL`
local PASSENGER_SEATS_DATA = {
    [0] = { label = 'Passager avant droit' },
    [1] = { label = 'Passager arrière gauche' },
    [2] = { label = 'Passager arrière droit' },
    [3] = { label = 'Passager extra gauche (1)' },
    [4] = { label = 'Passager extra droit (1)' },
    [5] = { label = 'Passager extra gauche (2)' },
    [6] = { label = 'Passager extra droit (2)' },
    [7] = { label = 'Passager extra gauche (3)' },
    [8] = { label = 'Passager extra droit (3)' },
    [9] = { label = 'Passager extra gauche (4)' },
    [10] = { label = 'Passager extra droit (4)' }
}

local isChoosingSeat = false
local currentTarget
local friendlyDriver

local function setRelationshipBetweenPlayers(relationship)
    IO.Debug('Set player relationship to', relationship)
    SetRelationshipBetweenGroups(relationship, `PLAYER`, `PLAYER`)
end

local function getTargetPedIsTryingToEnter()
    local VALID_DISTANCE <const> = 3.0
    local playerPed = CPlayer().Ped
    local peds, vehicles = GAME.GetPeds(), GAME.GetVehicles()

    for i = 1, #peds do
        local ped = peds[i]

        if not IsThisModelAHorse(GetEntityModel(ped)) then
            goto skip
        end

        local distance = #(GetEntityCoords(playerPed) - GetEntityCoords(ped))

        if distance <= VALID_DISTANCE then
            local pedOnMount = GetPedInTransportSeat(ped, -1)

            if DoesEntityExist(pedOnMount) and IsPedAPlayer(pedOnMount) then
                return ped, 'MOUNT'
            end
        end

        :: skip ::
    end

    for i = 1, #vehicles do
        local vehicle = vehicles[i]
        local distance = #(GetEntityCoords(playerPed) - GetEntityCoords(vehicle))

        if distance <= VALID_DISTANCE then
            return vehicle, 'VEHICLE'
        end
    end
end

local function getVehicleSeatToEnter(maxPassengers)
    local seatSelected = 0

    if maxPassengers == 1 then
        return seatSelected
    end

    local confirmed = false

    local selectPrompt = SEED.Classes.Prompt('standard', 'Changer de siège', SELECT_PROMPT_KEY)
    local confirmPrompt = SEED.Classes.Prompt('hold', ('Entrer (%s)'):format(PASSENGER_SEATS_DATA[seatSelected].label), CONFIRM_PROMPT_KEY)
    local cancelPrompt = SEED.Classes.Prompt('standard', 'Annuler', CANCEL_PROMPT_KEY)

    local function deletePrompts()
        selectPrompt:Delete()
        confirmPrompt:Delete()
        cancelPrompt:Delete()
    end

    selectPrompt:on('completed', function()
        if seatSelected == (maxPassengers - 1) then
            seatSelected = 0
        else
            seatSelected = seatSelected + 1
        end

        confirmPrompt:SetText(('Entrer (%s)'):format(PASSENGER_SEATS_DATA[seatSelected].label))
    end)

    confirmPrompt:on('completed', function()
        confirmed = true
        deletePrompts()
    end)

    cancelPrompt:on('completed', function()
        confirmed = true
        seatSelected = nil
        deletePrompts()
    end)

    while not confirmed and seatSelected do
        Wait(100)
    end

    return seatSelected
end

local function disableMoveControls()
    m:Thread(function()
        while isChoosingSeat do
            Wait(0)

            DisableAllControlActions(0)

            EnableControlAction(0, SELECT_PROMPT_KEY, false)
            EnableControlAction(0, CANCEL_PROMPT_KEY, false)
            EnableControlAction(0, CONFIRM_PROMPT_KEY, false)

            EnableControlAction(0, `INPUT_LOOK_UD`, false)
            EnableControlAction(0, `INPUT_LOOK_LR`, false)
        end
    end)
end

m:OnStart(function()
    setRelationshipBetweenPlayers(DEFAULT_PLAYERS_RELATIONSHIP)

    m:Thread(function()
        local waitingForRelationShipReset = false

        while true do
            Wait(0)

            local Player = CPlayer()

            if not Player.Dead then
                local isShiftPressed = IsControlPressed(0, `INPUT_SPRINT`)
                local isInMountOrVehicle = (toboolean(IsPedOnMount(Player.Ped)) or toboolean(IsPedInAnyVehicle(Player.Ped, true)))

                if not isInMountOrVehicle and isShiftPressed and IsControlJustPressed(0, `INPUT_INSPECT_ZOOM`) then
                    local target, targetType = getTargetPedIsTryingToEnter()

                    if target then
                        local driver = (targetType == 'VEHICLE') and GetDriverOfVehicle(target) or GetRiderOfMount(target, false)

                        if DoesEntityExist(driver) then
                            local seatIndex = 0

                            if targetType == 'VEHICLE' then
                                local maxPassengers = GetVehicleMaxNumberOfPassengers(target)

                                if maxPassengers > 0 then
                                    local seatHelpText = GAME.HelpText('Veuillez séléctionner le siège où vous souhaitez vous asseoir.')

                                    isChoosingSeat = true
                                    disableMoveControls()
                                    seatIndex = getVehicleSeatToEnter(maxPassengers)
                                    isChoosingSeat = false

                                    UiFeedClearHelpTextFeed(seatHelpText, 0)
                                else
                                    GAME.HelpText('Ce véhicule ne peut pas accueillir de passagers.', 1000)
                                    seatIndex = nil
                                end
                            end

                            if seatIndex ~= nil then
                                SetPedConfigFlag(Player.Ped, 65 , true)
                                setRelationshipBetweenPlayers(1)
                                m:EmitServer('requestFriendlyDriver', GetPlayerServerId(NetworkGetPlayerIndexFromPed(driver)), NetworkGetNetworkIdFromEntity(target))

                                if targetType == 'MOUNT' then
                                    TaskMountAnimal(Player.Ped, target, -1, seatIndex, 1.0, 1, 0, 0)
                                elseif targetType == 'VEHICLE' then
                                    TaskEnterVehicle(Player.Ped, target, -1, seatIndex, 2.0, 1, 0)
                                end

                                local started = GetGameTimer()
                                while not toboolean(IsPedOnTransportEntity(Player.Ped, target)) do
                                    if (GetGameTimer() - started) >= 20000 then
                                        setRelationshipBetweenPlayers(DEFAULT_PLAYERS_RELATIONSHIP)
                                        ClearPedTasksImmediately(Player.Ped)
                                        IO.Debug('Enter timeout')
                                        goto abort
                                    end

                                    IO.Debug('Wait for ped to be on the target', target)
                                    Wait(100)
                                end

                                currentTarget = target
                                waitingForRelationShipReset = true
                                ::abort::
                            end
                        end
                    end
                end

                if currentTarget and waitingForRelationShipReset and not toboolean(IsPedOnTransportEntity(Player.Ped, currentTarget)) then
                    setRelationshipBetweenPlayers(DEFAULT_PLAYERS_RELATIONSHIP)
                    SetPedConfigFlag(Player.Ped, 65 , false)

                    waitingForRelationShipReset = false
                    currentTarget = nil
                end
            end
        end
    end)
end)

m:OnNet('setFriendlyDriver', function(vehicleNet)
    local vehicle = NetworkGetEntityFromNetworkId(vehicleNet)

    if not DoesEntityExist(vehicle) or (GetDriverOfVehicle(vehicle) ~= CPlayer().Ped) then
        return
    end

    setRelationshipBetweenPlayers(1)
    friendlyDriver = true
end)

SEED.On('playerExitedVehicle', function()
    if not friendlyDriver then
        return
    end

    setRelationshipBetweenPlayers(5)
end)