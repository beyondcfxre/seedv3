--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('heists-handler-gta5')
local entityStreamer = Modules.Get('entity-streamer')

local target = Modules.Get('target')

local jobsbuilder = Modules.Get('jobsbuilder')

local CANCEL_HEIST_LABEL <const> = 'Arrêter le braquage'
local RADIO_ALERTS <const> = {
    ["pacific-bank"] = "pacific",
    ["vangelico"] = "jewelry"
}
local activeHeists = {}

local function startHoldUpAnim(ped)
    local freeAnimDict = GAME.RequestAnimDict('mp_am_hold_up')
    ClearPedTasksImmediately(ped)
    TaskPlayAnim(ped, 'mp_am_hold_up', 'handsup_base', 8.0, -8.0, -1, 1, 0.0)
    freeAnimDict()
end

local function registerHeistInteractions(heist)
    for name, data in pairs(heist.interactions) do
        if name == 'start' then
            data.streamablePed = entityStreamer.StreamableEntity(rageE.EntityType.Ped, data.ped.model, data.ped.coords)

            data.streamablePed:on('streamedIn', function(pedHandle)
                SetBlockingOfNonTemporaryEvents(pedHandle, true)
                SetEntityInvincible(pedHandle, true)

                if not activeHeists[heist.name] then
                    if data.ped.scenario then
                        TaskStartScenarioInPlace(pedHandle, data.ped.scenario, 0, false)
                    end
                else
                    startHoldUpAnim(pedHandle)
                end

                FreezeEntityPosition(pedHandle, true)
                data.ped.handle = pedHandle
            end)

            data.streamablePed:on('streamedOut', function()
                data.ped.handle = nil
            end)
        end
    end
end

local function createHeistBlip(blipData)
    local blip = GAME.RegisterBlip(blipData.coords.xyz)

    blip:SetSprite(blipData.sprite)
    blip:SetName(blipData.name)
    blip:Init()

    return blip
end

local function syncActiveHeists(heists)
    heists = heists or {}

    for heistName in pairs(heists) do
        if not activeHeists[heistName] then
            local heistData = m.heists[heistName]

            if heistData then
                heistData:emit('heistStarted')
            end
        end
    end

    for heistName in pairs(activeHeists) do
        if not heists[heistName] then
            local heistData = m.heists[heistName]

            if heistData then
                heistData:emit('shouldRegenerate')
            end
        end
    end

    activeHeists = heists
end

function m.IsHeistActive(heistName)
    return activeHeists[heistName] ~= nil
end

local function unregisterHeistInteractions(heist)
    for name, data in pairs(heist.interactions) do
        if name == 'start' and data.streamablePed then
            data.streamablePed:Delete()
            data.streamablePed = nil
            data.ped.handle = nil
        end
    end
end

m:On('heistAdded', function(heist)
    if heist.blip then createHeistBlip(heist.blip) end
    registerHeistInteractions(heist)

    heist:on('interactionsChanged', function()
        unregisterHeistInteractions(heist)
        registerHeistInteractions(heist)
    end)

    heist:on('destroyed', function()
        unregisterHeistInteractions(heist)
    end)

    heist:on('heistStarted', function()
        local startPed = heist.interactions['start'].ped.handle

        if startPed then
            startHoldUpAnim(startPed)
        end
    end)

    heist:on('shouldRegenerate', function()
        local startPed = heist.interactions['start'].ped.handle

        if startPed then
            ClearPedTasks(startPed)
        end
    end)
end)

SEED.Thread(function()
    local allowedWeaponGroups = {
        [`GROUP_PISTOL`] = true,
        [`GROUP_HEAVY`] = true,
        [`GROUP_MG`] = true,
        [`GROUP_SMG`] = true,
        [`GROUP_RIFLE`] = true,
        [`GROUP_SHOTGUN`] = true,
        [`GROUP_SNIPER`] = true
    }

    while true do
        Wait(250)

        local player = CPlayer()
        local playerCoords = player.Coords

        for name, heist in pairs(m.heists) do
            local startPed = heist.interactions['start'].ped

            if startPed.handle then
                local startDistance = #(playerCoords - startPed.coords.xyz)

                if startDistance <= 10.0 and not activeHeists[name] then
                    if IsPlayerFreeAimingAtEntity(player.ID, startPed.handle) and allowedWeaponGroups[GetWeapontypeGroup(player.Weapon)] then
                        local p = promise.new()
                        m:TriggerServerCallback('startHeist', function(canStart, message)
                            if message then GAME.Notification(message) end
                            if not canStart then
                                p:resolve()
                                return
                            end

                            heist:emit('heistLocallyStarted')
                            p:resolve()
                        end, name)

                        Citizen.Await(p)
                        Wait(2000)
                    end
                end
            end
        end
    end
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then return end
    syncActiveHeists(GlobalState.ActiveHeists)
end)

AddStateBagChangeHandler('ActiveHeists', 'global', function(bagName, key, value)
    syncActiveHeists(value)
end)

local heistsCancelTargets = {}

local function registerHeistCancelTarget(heistName)
    local heist = m.heists[heistName]
    local streamablePed = heist.interactions['start'].streamablePed

    local cancelTarget = target.Entity(streamablePed, { mode = 'prompt' })

    cancelTarget:AddOption(CANCEL_HEIST_LABEL)
        :on('select', function()
            m:EmitServer('cancelHeist', heistName)
            cancelTarget:Destroy()
        end)

    heistsCancelTargets[heistName] = cancelTarget
end

local function addHeistNotify(heistName, skipNotification)
    local heist = m.heists[heistName]
    if not heist or heist.notified then return end

    local policeSchema = jobsbuilder.Schema('police')
    if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.HEISTS) then
        return
    end

    heist.notified = true

    local pulseBlip = GAME.RegisterBlip(heist.interactions['start'].ped.coords.xyz)
    pulseBlip:SetSprite(161)
    pulseBlip:SetColour(2)
    pulseBlip:Pulse()
    pulseBlip:Init()
    heist.pulseBlip = pulseBlip

    registerHeistCancelTarget(heistName)

    if not skipNotification then
        local targetCoords = heist.interactions['start'].ped.coords.xyz
        GAME.ChoiceNotification(
            'Braquage en cours', 
            heist.label, 
            'L\'intervention des forces de l\'ordre est requise ~r~immédiatement.', 
            'DIA_BRAD',
            nil, 
            function()
                SetNewWaypoint(targetCoords.x, targetCoords.y)
                m:EmitServer('acceptHeistNotify', heistName)
            end
        )
        PlaySoundFrontend(-1, 'Start_Squelch', 'CB_RADIO_SFX')

        local radioAlert = RADIO_ALERTS[heistName] or (heistName:find("^bank_heist_") and "bank")
        if radioAlert and policeSchema then
            policeSchema.PlayRadioAlert(radioAlert)
        end
    end
end

m:OnNet('startHeistNotify', function(heistName)
    addHeistNotify(heistName)
end)

m:OnNet('addHeistsNotifications', function(heistNames)
    for i = 1, #heistNames do
        addHeistNotify(heistNames[i], true)
    end
end)

m:OnNet('stopHeistNotify', function(heistName)
    local heist = m.heists[heistName]
    if not heist or not heist.notified then return end

    heist.notified = nil

    heist.pulseBlip:Remove()
    heist.pulseBlip = nil

    local cancelTarget = heistsCancelTargets[heistName]
    if cancelTarget then
        cancelTarget:Destroy()
        heistsCancelTargets[heistName] = nil
    end
end)