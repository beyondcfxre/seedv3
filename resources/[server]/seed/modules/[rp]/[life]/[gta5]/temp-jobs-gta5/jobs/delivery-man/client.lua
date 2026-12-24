--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')

local TAKE_PARCEL_LABEL <const> = 'Prendre/Déposer colis'

local currentParcel = nil
local alreadyDelivered = {}

local function removeSpecificDeliveryPoint(index)
    local point = CFG.DeliveryPoints[index]

    if point.blip then
        point.blip:Remove()
        point.blip = nil
    end

    if point.zone then
        point.zone:Destroy()
        point.zone = nil
    end
end 

local function removeDeliveryPoints()
    for i = 1, #CFG.DeliveryPoints do
        removeSpecificDeliveryPoint(i)
    end
end

local function takeParcel()
    if not currentParcel then
        if IsPedInAnyVehicle(CPlayer().Ped, true) then
            GAME.Notification(i18n('deliveryman_vehicle'))
            return
        end

        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

        local dict <const> = 'anim@heists@box_carry@'
        local anim <const> = 'idle'
        local function startAnim()
            TaskPlayAnim(CPlayer().Ped, dict, anim, 8.0, 8.0, -1, rageE.AF.UPPERBODY | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.LOOPING | rageE.AF.SECONDARY, 0.0, false, false, false)
        end

        local freeAnimDict = GAME.RequestAnimDict(dict)
        startAnim()

        m:EmitServer('deliveryman:takeParcel')
        currentParcel = true

        m:Thread(function()
            while currentParcel do
                m.EnsureCarryControlsMode()

                if not IsEntityPlayingAnim(CPlayer().Ped, dict, anim, 3) then
                    startAnim()
                end

                Wait(0)
            end

            freeAnimDict()
            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
        end)
    else
        GAME.Notification(i18n('deliveryman_put_in_veh'))
        m:EmitServer('deliveryman:cancelParcel')
        ClearPedTasks(CPlayer().Ped)
        currentParcel = nil
    end
end

local function giveParcel(index)
    if not currentParcel then
        GAME.Notification(i18n('deliveryman_no_parcel'))
        return
    end

    currentParcel = nil 

    local player = CPlayer()
    
    TaskStartScenarioInPlace(player.Ped, 'CODE_HUMAN_MEDIC_TEND_TO_DEAD', 0, true)
    Wait(2500)
    ClearPedTasks(player.Ped)

    removeSpecificDeliveryPoint(index)
    m:EmitServer('deliveryman:deliver', index)
end

local function addSpecificDeliveryPoint(i)
    local blipData = CFG.DeliveryPointBlip

    local point = CFG.DeliveryPoints[i]
    local blip = GAME.RegisterBlip(point.coords)

    blip:SetSprite(blipData.sprite)
    blip:SetColour(blipData.colour)
    blip:SetName(blipData.name)
    blip:Init()

    local zone = target.Circle({ coords = point.coords, radius = 1.0 }, { mode = 'prompt' })

    zone:AddOption(i18n('deliveryman_deliver')):on('select', function()
        giveParcel(i)
    end)

    point.zone = zone
    point.blip = blip
end

local function createDeliveryPoints()
    for i = 1, #CFG.DeliveryPoints do
        if alreadyDelivered[i] then
            goto skip
        end

        addSpecificDeliveryPoint(i)

        ::skip::
    end
end

m:On('tempJobStarted', function(jobId)
    if jobId ~= 'deliveryman' then return end

    m:TriggerServerCallback('delivery-man:getState', function(_alreadyDelivered)
        alreadyDelivered = _alreadyDelivered

        GAME.HelpText('Vous pouvez ~b~prendre un colis dans votre véhicule~s~ de service.')
        createDeliveryPoints()
    end)
end)

m:On('tempJobStopped', function(jobId)
    if jobId ~= 'deliveryman' then return end
    removeDeliveryPoints()
    table.wipe(alreadyDelivered)
end)

m:On('vehicleSpawned', function(jobId, vehicle)
    if jobId ~= 'deliveryman' then return end

    local vehicleTarget = target.Entity(vehicle, { distance = 2.0, mode = 'prompt' })

    vehicleTarget:AddOption(TAKE_PARCEL_LABEL, 'box'):on('select', takeParcel)
end)

m:OnNet('delivery-man:updatePointState', function(index, state)
    local previousState = alreadyDelivered[index] or false
    if previousState == state then return end

    if state then
        removeSpecificDeliveryPoint(index)
    else
        addSpecificDeliveryPoint(index)
    end

    alreadyDelivered[index] = state
end)