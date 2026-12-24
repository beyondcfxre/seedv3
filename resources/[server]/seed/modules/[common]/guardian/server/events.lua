--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local MAX_STRING <const> = 80

local function safeString(value)
    if type(value) ~= 'string' or #value == 0 then
        return nil
    end

    value = value:gsub('[%c]', '')

    if #value > MAX_STRING then
        value = value:sub(1, MAX_STRING)
    end

    return value
end

m.RawOn('hb', function(playerId)
    if not m.Allow(('hb:%d'):format(playerId), 3, 60000) then
        return
    end

    m.Heartbeats[playerId] = GetGameTimer()
    m.LastSeen[playerId] = os.time()
end)

m.RawOn('st', function(playerId)
    if not m.Allow(('st:%d'):format(playerId), 3, 60000) then
        return
    end

    m.Report(playerId, 'menu.state', 'known menu state key set', 3)
end)

m.RawOn('blev', function(playerId, eventName)
    eventName = safeString(eventName) or 'unknown'

    if not m.Allow(('blev:%d'):format(playerId), 10, 60000) then
        return
    end

    m.Report(playerId, 'event.blacklisted', eventName, 3)
end)

m.RawOn('it', function(playerId, taskName)
    taskName = safeString(taskName) or 'unknown'

    if not m.Allow(('it:%d'):format(playerId), 6, 60000) then
        return
    end

    m.Report(playerId, 'task.impossible', taskName, 2)
end)

m.RawOn('iven', function(playerId, netId)
    netId = tonumber(netId)

    if not netId or netId <= 0 or not m.Allow(('iven:%d'):format(playerId), 10, 60000) then
        return
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        m.Report(playerId, 'vehicle.invalidNetId', tostring(netId), 1)
        return
    end

    if GetEntityType(entity) ~= 2 then
        m.Report(playerId, 'vehicle.notAVehicle', tostring(netId), 2)
        return
    end

    m.Report(playerId, 'vehicle.lockBypass', ('locked vehicle %s entered'):format(tostring(netId)), 2)
end)

m.RawOn('sect', function(playerId, netId, seat, targetServerId)
    netId, seat, targetServerId = tonumber(netId), tonumber(seat), tonumber(targetServerId)

    if not netId or not seat or not targetServerId then
        return
    end

    if seat < -1 or seat > 20 then
        m.Report(playerId, 'vehicle.invalidSeat', tostring(seat), 1)
        return
    end

    if not SEED.GetPlayer(targetServerId) then
        return
    end

    if not m.Allow(('sect:%d'):format(playerId), 6, 60000) then
        return
    end

    m.Report(playerId, 'vehicle.seatSwap', ('net %d seat %d -> player %d'):format(netId, seat, targetServerId), 2)
end)

m.RawOn('sm', function(playerId, apparelType, apparelId, mismatchType, details)
    apparelType, apparelId, mismatchType = tonumber(apparelType), tonumber(apparelId), tonumber(mismatchType)

    if not apparelType or not apparelId or not mismatchType then
        return
    end

    if (apparelType ~= 0 and apparelType ~= 1) or apparelId < 0 or apparelId > 32 or mismatchType < 0 or mismatchType > 3 then
        m.Report(playerId, 'skin.invalidPayload', ('%s/%s/%s'):format(tostring(apparelType), tostring(apparelId), tostring(mismatchType)), 2)
        return
    end

    if not m.Allow(('sm:%d'):format(playerId), 4, 60000) then
        return
    end

    local detail = {
        apparelType = apparelType,
        apparelId = apparelId,
        mismatchType = mismatchType,
    }

    if type(details) == 'table' then
        detail.skinDrawable = tonumber(details.skinDrawable)
        detail.skinTexture = tonumber(details.skinTexture)
        detail.currentDrawable = tonumber(details.currentDrawable)
        detail.currentTexture = tonumber(details.currentTexture)
    end

    m.Report(playerId, 'skin.mismatch', detail, 1)
end)
