--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.UNITY) then
    return
end

local m = iAm('scooters-gta5')

local CFG <const> = m:CFG()

local phone <const> = Modules.Get('phone-gta5')

local IDENTIFIER <const> = 'scooters-gta5'
local iconUrl <const> = 'data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAxMjggMTI4Ij48ZGVmcz48bGluZWFyR3JhZGllbnQgaWQ9ImciIHgxPSIwIiB5MT0iMCIgeDI9IjAiIHkyPSIxIj48c3RvcCBvZmZzZXQ9IjAiIHN0b3AtY29sb3I9IiNmZmQ1NGEiLz48c3RvcCBvZmZzZXQ9IjEiIHN0b3AtY29sb3I9IiNmNWEzMDAiLz48L2xpbmVhckdyYWRpZW50PjwvZGVmcz48cmVjdCB3aWR0aD0iMTI4IiBoZWlnaHQ9IjEyOCIgZmlsbD0idXJsKCNnKSIvPjxnIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzJiMmIyYiIgc3Ryb2tlLXdpZHRoPSI3IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiPjxwYXRoIGQ9Ik04NCAzMGgxMGwtNiA0NCIvPjxwYXRoIGQ9Ik04OCA3NEgzOCIvPjxwYXRoIGQ9Ik0zOCA3NGw2LTE0Ii8+PC9nPjxjaXJjbGUgY3g9IjM2IiBjeT0iOTIiIHI9IjkiIGZpbGw9IiMyYjJiMmIiLz48Y2lyY2xlIGN4PSI5MiIgY3k9IjkyIiByPSI5IiBmaWxsPSIjMmIyYjJiIi8+PHJlY3QgeD0iMzAiIHk9IjcyIiB3aWR0aD0iNjQiIGhlaWdodD0iNyIgcng9IjMuNSIgZmlsbD0iIzJiMmIyYiIvPjwvc3ZnPgo='

local MODELS <const> = { CFG.Model }

for _, model in pairs(CFG.Props) do
    MODELS[#MODELS + 1] = model
end

local function holdModels(wanted)
    for i = 1, #MODELS do
        local model <const> = MODELS[i]

        if wanted then
            if IsModelInCdimage(model) and not HasModelLoaded(model) then
                RequestModel(model)
            end
        else
            SetModelAsNoLongerNeeded(model)
        end
    end
end

local moduleStopped = false

m:Thread(function()
    local holding = false

    while true do
        if moduleStopped then
            if holding then
                holdModels(false)
                holding = false
            end
            Wait(500)
        else
            local coords <const> = CPlayer().Coords
            local near = false

            for spot in pairs(m.spots) do
                if moduleStopped then
                    break
                end

                local distance <const> = #(coords - spot.coords.xyz)

                if distance <= CFG.StreamDistance then
                    near = true
                    spot:Ensure()
                    if moduleStopped then
                        break
                    end
                elseif spot.objects and distance > CFG.StreamDistance + 25.0 and not spot.sequence then
                    spot:DeleteProps()
                end
            end

            if moduleStopped then
                if holding then
                    holdModels(false)
                    holding = false
                end
            else
                if near then
                    holdModels(true)
                elseif holding then
                    holdModels(false)
                end

                holding = near
            end

            Wait(500)
        end
    end
end)

local worldEditorMod = Modules.Get("world-editor")

local spotsManager = worldEditorMod.GetNodeManager("scooter-spots")
local scooterSpotBagHandler = nil

local function triggerScooterSpotSequence(scooterNetId, data)
    if moduleStopped then
        return
    end
    local spot <const> = spotsManager:GetNode(data.spotId)
    if not spot then
        return
    end

    local localServerId = GetPlayerServerId(PlayerId())
    local rawElapsed = data.startedAt and (SEED.GetSvTime() - data.startedAt) or 0.0
    local elapsedS = (data.requester == localServerId or rawElapsed <= 1.5) and 0.0 or rawElapsed
    spot:Play(data.requester, scooterNetId, elapsedS)
end

local function registerScooterSpotHandler()
    if scooterSpotBagHandler then
        RemoveStateBagChangeHandler(scooterSpotBagHandler)
    end

    scooterSpotBagHandler = AddStateBagChangeHandler('scooterSpot', nil, function(bagName, _, data)
        if type(data) ~= 'table' or not data.spotId then
            return
        end

        local scooterNetId = tonumber(bagName:match('^entity:(%d+)$'))
        if not scooterNetId then
            return
        end

        worldEditorMod.RunWorldEvent(triggerScooterSpotSequence, scooterNetId, data)
    end)
end

m:OnStart(function()
    moduleStopped = false
    registerScooterSpotHandler()

    worldEditorMod.RunWorldEvent(function()
        if moduleStopped then
            return
        end
        local vehicles = GetGamePool('CVehicle')
        for i = 1, #vehicles do
            local veh = vehicles[i]
            if DoesEntityExist(veh) and NetworkGetEntityIsNetworked(veh) then
                local data = Entity(veh).state.scooterSpot
                if type(data) == 'table' and data.spotId then
                    triggerScooterSpotSequence(NetworkGetNetworkIdFromEntity(veh), data)
                end
            end
        end
    end)
end)

m:OnStop(function()
    moduleStopped = true
    if scooterSpotBagHandler then
        RemoveStateBagChangeHandler(scooterSpotBagHandler)
        scooterSpotBagHandler = nil
    end

    for spot in pairs(m.spots) do
        spot._seqGen = (spot._seqGen or 0) + 1
        spot.sequence = nil
        spot.scooterNetId = nil
        spot.mine = nil
        spot:DeleteProps()
    end
    holdModels(false)
end)

local function initApp()
    phone.AddCustomApp({
        identifier = IDENTIFIER,
        name = 'Trottinettes',
        description = 'Trouvez une station et récupérez une trottinette électrique',
        defaultApp = true,
        keepOpen = true,
        icon = iconUrl,
        onUse = function()
            phone.SendCustomAppMessage(IDENTIFIER, { type = 'refresh' })
        end
    })
end

if phone then
    m:Thread(initApp)
end

RegisterNuiCallback('scooters-gta5:state', function(_, cb)
    m:EmitServerCb('state', function(state)
        local player <const> = CPlayer().Coords
        local spots <const> = {}

        for id, spot in pairs(spotsManager:GetAllNodes()) do
            local distance <const> = #(player - spot.coords.xyz)

            spots[#spots + 1] = {
                id = id,
                name = spot.name or 'Station de trottinettes',
                x = spot.coords.x,
                y = spot.coords.y,
                distance = distance,
                near = distance <= CFG.PickupDistance,
                busy = state ~= nil and state.busy[id] == true
            }
        end

        cb({
            player = { x = player.x, y = player.y },
            pickupDistance = CFG.PickupDistance,
            mine = { count = state and state.count or 0, max = CFG.MaxPerCharacter },
            spots = spots
        })
    end)
end)

RegisterNuiCallback('scooters-gta5:gps', function(data, cb)
    local spot <const> = spotsManager:GetNode(data.id)

    if spot then
        SetNewWaypoint(spot.coords.x, spot.coords.y)
    end

    cb({ ok = spot ~= nil })
end)

RegisterNuiCallback('scooters-gta5:pickup', function(data, cb)
    m:EmitServerCb('pickup', function(err)
        cb({ ok = err == nil, error = err })

        if not err and phone then
            SEED.SetTimeout(600, function()
                phone.ToggleOpen(false)
            end)
        end
    end, data.id)
end)
