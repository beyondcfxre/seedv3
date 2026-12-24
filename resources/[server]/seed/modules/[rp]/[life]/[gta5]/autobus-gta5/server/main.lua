--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('autobus-gta5')
local CFG = m:CFG()

local ERR_GENERIC <const> = 0x1
local ERR_MONEY <const> = 0x2

local STATION_REACH <const> = 10.0
local COOLDOWN_MS <const> = 3000

local lastTrip = {}

local function stationOf(id)
    local editor = Modules.Get('world-editor')

    for nodeId, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == 'bus-stations' and not record.disabled and tostring(record.id or nodeId) == tostring(id) then
            local c = record.values and record.values.coords
            return c and vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0) or nil
        end
    end

    return nil
end

m:OnNetCb('teleport', function(playerId, reply, fromId, toId, paymentMethod)
    local player = SEED.GetPlayer(playerId)
    local from, to = stationOf(fromId), stationOf(toId)

    if not player or not from or not to or fromId == toId then
        return reply(ERR_GENERIC)
    end

    local now = GetGameTimer()

    if lastTrip[playerId] and now - lastTrip[playerId] < COOLDOWN_MS then
        return reply(ERR_GENERIC)
    end

    local at = player:GetCoords()

    if not at or #(at - from) > STATION_REACH then
        return reply(ERR_GENERIC)
    end

    local eco = Modules.Get('economy')
    local price = eco and eco.SA and eco.SA(CFG.TicketPrice or 200, eco.AT.LIFE_COSTS) or (CFG.TicketPrice or 200)
    local payment = Modules.Get('payment-gateway-gta5')

    if price > 0 then
        local paid = payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'bus_ticket' })

        if not paid then
            return reply(ERR_MONEY)
        end
    end

    lastTrip[playerId] = now
    reply(nil)
end)

AddEventHandler('playerDropped', function()
    lastTrip[source] = nil
end)
