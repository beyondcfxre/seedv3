local m = Modules.Get('illegal-events-gta5')

if not m or not IS_SERVER then
    return
end

local event = m.GetEventFactory(m.AutoEventType.PACKAGE)

if not event then
    return
end

local CLAIM_DISTANCE <const> = 10.0
local DELIVERY_DISTANCE <const> = 15.0
local POSITION_EVERY_MS <const> = 3000

local function illegal()
    return Modules.Get('illegal-core-gta5')
end

local function hqOf(orgId)
    local core = illegal()
    local node = core and core.GetOrganizationNode(orgId)

    return node and (m.ToVec4(node.recruiter) or m.ToVec4(node.stash)) or nil, node
end

local function rewardsOf()
    return event.extra and event.extra.rewards or {}
end

event:on('starting', function(autoEvent)
    local mission = m.PickMission(m.AutoEventType.PACKAGE)

    if not mission or not m.ToVec3(mission.coords) then
        autoEvent.cannotStart = true
        return
    end

    autoEvent.mission = mission
end)

event:CanOrganizationParticipate(function(autoEvent, organization)
    local hq = hqOf(organization.id)
    local distance = tonumber(autoEvent.mission.distanceToParticipateFromSpawnLocation) or 0

    return hq ~= nil and (distance <= 0 or #(hq.xyz - m.ToVec3(autoEvent.mission.coords)) <= distance)
end)

event:GetClientData(function(autoEvent)
    local coords = m.ToVec4(autoEvent.mission.coords)
    return { coords = coords }
end)

local function giveVehicleTo(autoEvent, player, orgId)
    local hq, node = hqOf(orgId)

    if not hq then
        return
    end

    autoEvent.holderOrgId = orgId
    autoEvent.driver = player.source

    event:EmitClient('vehicleClaimed', player.source, autoEvent.vehicleNetId, hq, {
        colourId = node.colourIndex or 1,
        label = node.orgLabel or 'QG',
    })

    for _, other in ipairs(autoEvent.participants) do
        if other.source ~= player.source then
            local isAlly = autoEvent:GetParticipantState(other, 'orgId') == orgId
            event:EmitClient('vehicleHasBeenTaken', other.source, isAlly, autoEvent.vehicleNetId)
        end
    end
end

event:OnServer('requestVehicle', function(autoEvent, player)
    local orgId = autoEvent:GetParticipantState(player, 'orgId')
    local coords = m.ToVec4(autoEvent.mission.coords)

    if autoEvent.vehicle or autoEvent.spawning or not orgId or #(player:GetCoords() - coords.xyz) > CLAIM_DISTANCE then
        return
    end

    autoEvent.spawning = true

    local entity, netId = m.SpawnVehicle((event.extra and event.extra.transportVehicle) or 'burrito3', coords)
    autoEvent.spawning = false

    if not entity then
        return player:Notify(i18n('generic_error'))
    end

    autoEvent.vehicle, autoEvent.vehicleNetId = entity, netId
    giveVehicleTo(autoEvent, player, orgId)
end)

event:OnServer('vehicleHasBeenRecovered', function(autoEvent, player)
    local entity = autoEvent.vehicle
    local orgId = autoEvent:GetParticipantState(player, 'orgId')

    if not entity or not DoesEntityExist(entity) or not orgId then
        return
    end

    if GetPedInVehicleSeat(entity, -1) ~= GetPlayerPed(player.source) or autoEvent.driver == player.source then
        return
    end

    giveVehicleTo(autoEvent, player, orgId)
end)

event:OnServer('vehicleDelivered', function(autoEvent, player, netId)
    local entity = autoEvent.vehicle
    local orgId = autoEvent:GetParticipantState(player, 'orgId')

    if not entity or not DoesEntityExist(entity) or NetworkGetEntityFromNetworkId(tonumber(netId) or 0) ~= entity then
        return
    end

    if orgId ~= autoEvent.holderOrgId or GetPedInVehicleSeat(entity, -1) ~= GetPlayerPed(player.source) then
        return
    end

    local hq = hqOf(orgId)

    if not hq or #(GetEntityCoords(entity) - hq.xyz) > DELIVERY_DISTANCE then
        return
    end

    autoEvent.winnerOrgId = orgId

    for _, item in ipairs(autoEvent.mission.itemsInVehicleInventory or {}) do
        if item.name and (tonumber(item.amount) or 0) > 0 then
            pcall(player.AddItem, player, item.name, math.floor(item.amount))
        end
    end

    autoEvent:Stop()
end)

event:on('started', function(autoEvent)
    CreateThread(function()
        while autoEvent.isRunning do
            Wait(POSITION_EVERY_MS)

            local entity = autoEvent.vehicle

            if entity and DoesEntityExist(entity) then
                local coords = GetEntityCoords(entity)

                for _, player in ipairs(autoEvent.participants) do
                    if player.source ~= autoEvent.driver then
                        event:EmitClient('vehiclePosition', player.source, coords)
                    end
                end
            end
        end
    end)
end)

event:on('stopped', function(autoEvent)
    local rewards = rewardsOf()
    local winner = autoEvent.winnerOrgId

    for _, organization in ipairs(autoEvent.participantsOrganizations) do
        local isWinner = organization.id == winner
        local hq = hqOf(organization.id)
        local xp = (rewards.crewXpForParticipant or 0) + (isWinner and (rewards.crewXpForWinner or 0) or 0)

        if isWinner or autoEvent.vehicle then
            m.RewardOrganization(organization.id, xp, isWinner and rewards.influenceForWinner or 0, hq and hq.xyz)
        end
    end

    if winner then
        local _, node = hqOf(winner)
        autoEvent:Notify(('~y~Colis~s~ : livré par ~g~%s'):format(node and node.orgLabel or 'une organisation'))
    else
        autoEvent:Notify('~y~Colis~s~ : personne n\'a livré le colis')
    end

    local entity = autoEvent.vehicle

    SetTimeout(30000, function()
        m.DeleteEntitySafe(entity)
    end)
end)
