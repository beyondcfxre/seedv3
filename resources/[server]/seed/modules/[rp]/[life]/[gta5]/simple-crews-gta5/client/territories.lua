--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'simple-crews' then
    return
end

local m = iAm('simple-crews-gta5')
local CFG = m:CFG()

local lastSpentTimeReward = 0
local currentTerritoryId = nil
local enteredTerritoryTimer = nil

local function checkTerritories()
    m:Thread(function()
        while m.GetActiveCrew() do
            local playerCoords = CPlayer().Coords

            for i = 1, #CFG.Territories do
                local territory = CFG.Territories[i]

                if Utils.Math.IsPointInPolygon(playerCoords, territory.polygon) then
                    local started = GetGameTimer()

                    currentTerritoryId = territory.id
                    enteredTerritoryTimer = started
                    m:Emit('enteredTerritory', i)

                    while Utils.Math.IsPointInPolygon(playerCoords, territory.polygon) and m.GetActiveCrew() do
                        playerCoords = CPlayer().Coords
                        m:Emit('inTerritoryTick', enteredTerritoryTimer)
                        Wait(0)
                    end

                    enteredTerritoryTimer = nil
                    currentTerritoryId = nil
                end
            end

            Wait(500)
        end
    end)
end

m:On('activeCrewReady', checkTerritories)

m:On('inTerritoryTick', function(enteredTimer)
    local extra = m.GetActiveCrew().extra
    local rankId = extra and extra.rankId or 0
    if rankId < CFG.MinCrewRankToInfluence then
        return
    end

    local currentTimer = GetGameTimer()
    if (currentTimer - enteredTimer) < CFG.SpentTimeRewardInterval or
        (currentTimer - lastSpentTimeReward) < CFG.SpentTimeRewardInterval
    then
        return
    end

    local reward = CFG.InfluencePointsActionsRewards[m.InfluencePointsActions.SPENT_TIME]
    if reward == 0 then
        return
    end

    lastSpentTimeReward = currentTimer
    m:EmitServer('claimSpentTimeReward', currentTerritoryId)
end)

m:On('enteredTerritory', function(territoryIndex)
    local territoryCfg = CFG.Territories[territoryIndex]
    local territoryCache = m.GetTerritoryCache(territoryCfg.id)
    if not territoryCache or not territoryCache.ownerCrewName then
        GAME.Notification(i18n('crews_enter_free_territory'))
        return
    end

    GAME.Notification(i18n('crews_enter_owned_territory', territoryCache.ownerCrewName))
end)

m:OnNet('territoryAcquired', function(territoryId)
    local territoryIndex = m.GetTerritoryIndexFromId(territoryId)
    local territory = CFG.Territories[territoryIndex]
    if not territory then return end

    GAME.Notification(i18n('crews_territory_won', territory.label))
end)

m:OnNet('initTerritoriesCache', function(cache)
    m.territoriesCache = cache
end)

m:OnNet('cacheTerritoryOwner', function(territoryId, crewDbId, crewName, influencePoints)
    m.territoriesCache[territoryId] = { ownerCrewId = crewDbId, ownerCrewName = crewName, ownerInfluencePoints = influencePoints }
end)

m:OnNet('cacheTerritoryOwnerInfluencePoints', function(territoryId, influencePoints)
    m.GetTerritoryCache(territoryId).ownerInfluencePoints = influencePoints
end)

m:OnNet('territoryPointsWon', function(territoryId, actionId)
    local territoryIndex = m.GetTerritoryIndexFromId(territoryId)
    local territoryLabel = CFG.Territories[territoryIndex].label
    local points = CFG.InfluencePointsActionsRewards[actionId]
    local reason = CFG.InfluencePointsActionsNames[actionId]

    GAME.Notification(i18n('crews_influence_gained', points, territoryLabel, reason))
end)

m:OnNet('clearTerritoriesCache', function()
    table.wipe(m.territoriesCache)
end)

m:OnNet('alert', function(actionId)
    GAME.Notification(CFG.InfluencePointsActionsAlerts[actionId])
end)

SEED.On('gm:data:updated', function(target, data)
    if target == 'society:added' then
        if data.type ~= 'crew' or m.GetActiveCrew() then
            return
        end

        m.activeCrew = data
        m:Emit('activeCrewReady')
    elseif target == 'society:removed' then
        local societyId = data
        local activeCrew = m.GetActiveCrew()
        if not activeCrew or activeCrew.id ~= societyId then
            return
        end

        m.activeCrew = nil
    end
end)

m:OnStart(function()
    m.LoadTerritories()

    RegisterCommand('territoire', function()
        if currentTerritoryId == nil then
            GAME.Notification(i18n('crews_not_on_territory'))
            return
        end

        if m.GetActiveCrew() == nil then
            GAME.Notification(i18n('crews_must_be_in_crew'))
            return
        end

        local territoryCfg = CFG.Territories[m.GetTerritoryIndexFromId(currentTerritoryId)]
        local territoryCache = m.GetTerritoryCache(currentTerritoryId)
        if not territoryCache then
            GAME.Notification(i18n('crews_territory_info_free', territoryCfg.label))
            return
        end

        GAME.Notification(i18n('crews_territory_info_owned', territoryCfg.label, territoryCache.ownerCrewName, Utils.Math.GroupDigits(territoryCache.ownerInfluencePoints)))
    end)

    TriggerEvent('chat:addSuggestion', '/territoire', 'Obtenir des informations sur le territoire sur lequel vous vous trouvez.')

    if DEV then
        local showTerritories = false

        RegisterCommand('show_territories', function()
            showTerritories = not showTerritories

            if showTerritories then
                while showTerritories do
                    for i = 1, #CFG.Territories do
                        local territoryCfg = CFG.Territories[i]
                        local vectors = territoryCfg.polygon

                        for j = 1, #vectors do
                            local currentVec = vectors[j]
                            local nextVec = vectors[j % #vectors + 1]

                            DrawLine(
                                currentVec.x, currentVec.y, currentVec.z,
                                nextVec.x, nextVec.y, nextVec.z,
                                255, 0, 0, 255
                            )

                            DrawLine(
                                currentVec.x, currentVec.y, currentVec.z + 20.0,
                                nextVec.x, nextVec.y, nextVec.z + 20.0,
                                255, 0, 0, 255
                            )
                        end
                    end

                    Wait(0)
                end
            end
        end)
    end
end)