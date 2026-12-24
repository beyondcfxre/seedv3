local m = Modules.Get('moneywashing-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

local ERR_TOO_FAR <const> = 0x1
local ERR_NOT_ENOUGH <const> = 0x2

local SLICE_INTERVAL_MS <const> = 10 * 1000
local SPOT_RADIUS <const> = 3.0

local washing = {}

local function slice()
    local amount = tonumber(CFG.Slice) or 1000
    local economy = Modules.Get('economy')

    if economy and economy.SA and economy.AT then
        local ok, scaled = pcall(economy.SA, amount, economy.AT.MIXED)
        if ok and tonumber(scaled) then
            amount = scaled
        end
    end

    return math.max(1, math.floor(amount))
end

local function spots()
    local list = {}
    local worldEditor = Modules.Get('world-editor')

    if worldEditor and worldEditor.GetNodesOfType then
        for _, node in ipairs(worldEditor.GetNodesOfType('moneywashing-spots')) do
            if node.coords and not node.nodeDisabled then
                list[#list + 1] = vector3(node.coords.x, node.coords.y, node.coords.z)
            end
        end
    end

    for _, spot in ipairs(CFG.Spots or {}) do
        list[#list + 1] = vector3(spot.x, spot.y, spot.z)
    end

    return list
end

local function closestSpot(coords)
    for _, spot in ipairs(spots()) do
        if #(coords - spot) <= SPOT_RADIUS then
            return spot
        end
    end

    return nil
end

local function coordsOf(playerId)
    local ped = GetPlayerPed(playerId)
    return ped and ped ~= 0 and GetEntityCoords(ped) or nil
end

local function stop(playerId, errCode)
    if not washing[playerId] then
        return
    end

    washing[playerId] = nil
    m:EmitClient('stoppedWashing', playerId, errCode)
end

m:OnNet('startWashing', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() or washing[playerId] then
        return
    end

    local coords = coordsOf(playerId)
    local spot = coords and closestSpot(coords)
    if not spot then
        return
    end

    if player:GetCurrency('black_cash') < slice() then
        washing[playerId] = { spot = spot }
        stop(playerId, ERR_NOT_ENOUGH)
        return
    end

    washing[playerId] = { spot = spot }
    m:EmitClient('startedWashing', playerId)
end)

m:OnNet('stopWashing', function(playerId)
    washing[playerId] = nil
end)

CreateThread(function()
    while true do
        Wait(SLICE_INTERVAL_MS)

        local amount = slice()
        local ratio = math.max(0.0, math.min(1.0, tonumber(CFG.RemainingPercentage) or 0.7))

        for playerId, session in pairs(washing) do
            local player = SEED.GetPlayer(playerId)
            local coords = coordsOf(playerId)

            if not player or not player:GetCharacter() then
                washing[playerId] = nil
            elseif not coords or #(coords - session.spot) > SPOT_RADIUS * 2 then
                stop(playerId, ERR_TOO_FAR)
            elseif not player:RemoveCurrency('black_cash', amount, 'moneywashing') then
                stop(playerId, ERR_NOT_ENOUGH)
            else
                player:AddCurrency('cash', math.floor(amount * ratio), 'moneywashing')

                if player:GetCurrency('black_cash') < amount then
                    stop(playerId, ERR_NOT_ENOUGH)
                end
            end
        end
    end
end)

SEED.On('player:dropped', function(player)
    washing[player.source] = nil
end)

m:OnStart(function()
    IO.Debug('moneywashing-gta5: server ready')
end)
