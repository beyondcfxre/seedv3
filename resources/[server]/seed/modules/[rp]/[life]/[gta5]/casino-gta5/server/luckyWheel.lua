--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

local SPINS <const> = 'casino_wheel_spins'
local WHEEL_REACH <const> = 5.0
local DEFAULT_COOLDOWN <const> = 24 * 60 * 60

local spinning = {}

local function wheelOf(wheelId)
    local values = m.GetEditorRecords('lucky-wheels')[tostring(wheelId)]

    if not values then
        return nil
    end

    return values, m.ToVec3(values.coords)
end

local function drawSegment(segments)
    local total = 0

    for _, segment in ipairs(segments) do
        total = total + math.max(0, tonumber(segment.dropRate) or 0)
    end

    if total <= 0 then
        return math.random(1, #segments)
    end

    local roll = math.random() * total

    for i, segment in ipairs(segments) do
        roll = roll - math.max(0, tonumber(segment.dropRate) or 0)

        if roll <= 0 then
            return i
        end
    end

    return #segments
end

local function itemName(segment)
    local item = segment.itemId

    if type(item) == 'table' then
        item = item.name or item.id
    end

    return item
end

local function prizeOf(segment)
    local amount = math.max(1, math.tointeger(tonumber(segment.amount)) or 1)

    if segment.vehicleModel and segment.vehicleModel ~= '' then
        return segment.vehicleLabel or segment.vehicleModel, 1, function(player)
            local vehicles = Modules.Get('vehicle')

            if vehicles and vehicles.GiveOwnedVehicle then
                vehicles.GiveOwnedVehicle(player, segment.vehicleModel, nil, { name = segment.vehicleLabel, purchaseOrigin = 'lucky_wheel' })
                player:Notify(('Votre %s vous attend au garage.'):format(segment.vehicleLabel or segment.vehicleModel))
            end
        end
    end

    local name = itemName(segment)
    local item = name and SEED.GetItem(name)

    if item then
        return item.label or name, amount, function(player)
            local currency = SEED.GetCurrency and SEED.GetCurrency(name)

            if currency then
                player:AddCurrency(name, amount, 'lucky_wheel')
            else
                player:AddItem(name, amount)
            end
        end
    end

    if tonumber(segment.shopTokens) and tonumber(segment.shopTokens) > 0 then
        return ('%d jetons boutique'):format(segment.shopTokens), 1, function(player)
            player:Notify('Les jetons boutique ne sont pas disponibles sur ce serveur.')
        end
    end

    return nil, 0, nil
end

m:OnNetCb('spinLuckyWheel', function(playerId, reply, wheelId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local wheel, coords = wheelOf(wheelId)

    if not character or not wheel or not coords or type(wheel.segments) ~= 'table' or #wheel.segments == 0 then
        return reply(m.ERR.UNAVAILABLE)
    end

    if not m.IsNear(player, coords, WHEEL_REACH) then
        return reply(m.ERR.GENERIC)
    end

    wheelId = tostring(wheelId)

    if spinning[wheelId] then
        return reply(m.ERR.WHEEL_SPINNING)
    end

    local key = ('%s:%s'):format(character.id, wheelId)
    local last = DB.Get(SPINS, key)
    local cooldown = tonumber(wheel.cooldownSeconds) or DEFAULT_COOLDOWN
    local now = os.time()

    if last and last.at and now - last.at < cooldown then
        return reply(m.ERR.WHEEL_COOLDOWN, cooldown - (now - last.at))
    end

    DB.Set(SPINS, key, { at = now })

    local segmentIndex = drawSegment(wheel.segments)
    local segment = wheel.segments[segmentIndex]
    local label, quantity, give = prizeOf(segment)

    local rotMin = math.max(1, math.floor(tonumber(wheel.rotationsMin) or 3))
    local rotMax = math.max(rotMin, math.floor(tonumber(wheel.rotationsMax) or 6))
    local duration = math.max(1000, math.floor(tonumber(wheel.spinDurationMs) or 8000))

    local event = m.GetTableEvent(('lucky_wheel:%s'):format(wheelId), coords, m.LuckyWheelStates.IDLE)

    spinning[wheelId] = true

    if event then
        event:SetState(m.LuckyWheelStates.SPINNING, {
            playerId = playerId,
            segmentIndex = segmentIndex,
            fullRotations = math.random(rotMin, rotMax),
            spinDurationMs = duration,
            rolledItemLabel = label,
            rolledQuantity = quantity
        })
    end

    reply(nil)

    SetTimeout(duration + 500, function()
        spinning[wheelId] = nil

        local winner = SEED.GetPlayer(playerId)

        if give and winner and winner:GetCharacterId() == character.id then
            local ok, err = pcall(give, winner)

            if not ok then
                IO.Warn(('casino: lucky wheel prize: %s'):format(tostring(err)))
            end
        end

        if event then
            event:SetState(m.LuckyWheelStates.IDLE, {})
        end
    end)
end)
