--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local MAX_KW <const> = 500.0

S.Register('vehicle_battery', 'Batterie de véhicule', {
    category = 'device',
    icon = 'vehicle_battery',
    weight = 8.0,
    isUnique = true,
    getDefaultExtra = function()
        return { kw = 100.0 }
    end
})

local function findBattery(player, uid)
    local item = S.FindItem(player, uid, 'vehicle_battery')

    if not item then
        return nil, 0.0
    end

    local kw = tonumber(S.GetExtra(item, 'kw')) or 0.0

    return item, math.max(0.0, math.min(MAX_KW, kw))
end

m:OnNet('vehicleBatteryConsummed', function(playerId, uid, rechargedKw)
    local player = SEED.GetPlayer(playerId)

    if not player or type(uid) ~= 'string' then
        return
    end

    rechargedKw = tonumber(rechargedKw)

    if not rechargedKw or rechargedKw <= 0 then
        return
    end

    local item, kw = findBattery(player, uid)

    if not item or kw <= 0 then
        return
    end

    rechargedKw = math.min(rechargedKw, kw)

    local left = math.max(0.0, kw - rechargedKw)

    S.SetExtra(item, 'kw', left)
    player:SaveCharacter()

    SEED.Emit('vehicle:batteryUsed', player, item, rechargedKw, left)
end)

m:OnNet('removeVehicleBatteryNetEntity', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('vehicleBatteryEntity')
    end
end)

local battery = SEED.GetItem('vehicle_battery')

if battery then
    battery:Action('use', i18n('use'), nil, function(player, invItem)
        local uid = invItem and (invItem.uid or invItem.uniqueId or invItem.id)

        if not uid then
            return
        end

        m:EmitClient('useVehicleBattery', player.source, uid, S.GetExtra(invItem, 'kw') or 0.0)
    end)
end
