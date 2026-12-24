--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local ERR = m.ErrorCodes or {}
local COLLECTION <const> = 'admin_stop_perm'

local MIN_RADIUS <const> = 5
local MAX_RADIUS <const> = 200

m.StopPermZones = m.StopPermZones or {}

function m.IsInStopPermZone(player)
    if not player then
        return false
    end

    local coords = player:GetCoords()

    for _, zone in pairs(m.StopPermZones) do
        if #(coords - zone.coords) <= zone.radius then
            return true
        end
    end

    return false
end

function m.BroadcastStopPermZones()
    local zones = {}

    for _, zone in pairs(m.StopPermZones) do
        zones[#zones + 1] = {
            id = zone.id,
            coords = { x = zone.coords.x, y = zone.coords.y, z = zone.coords.z },
            radius = zone.radius,
            author = zone.author,
        }
    end

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'manage_stop_perm') then
            m:EmitClient('stopPermZones', player.source, zones)
        end
    end
end

function m.LoadStopPermZones()
    table.wipe(m.StopPermZones)

    for id, document in pairs(DB.All(COLLECTION)) do
        local numericId = tonumber(document.id) or tonumber(id) or 0

        if numericId > 0 then
            local coords = document.coords or {}

            m.StopPermZones[numericId] = {
                id = numericId,
                coords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0),
                radius = tonumber(document.radius) or MIN_RADIUS,
                author = document.author or 'Unknown',
            }
        end
    end
end

m:OnNetCb('createStopPermZone', function(playerId, reply, radius)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_stop_perm') then
        return reply(false)
    end

    radius = math.floor(tonumber(radius) or 0)

    if radius ~= radius or radius < MIN_RADIUS or radius > MAX_RADIUS then
        return reply(false)
    end

    local id = 1
    for zoneId in pairs(m.StopPermZones) do
        if zoneId >= id then
            id = zoneId + 1
        end
    end

    local coords = caller:GetCoords()

    m.StopPermZones[id] = {
        id = id,
        coords = vector3(coords.x, coords.y, coords.z),
        radius = radius,
        author = caller:GetName(),
    }

    DB.Set(COLLECTION, tostring(id), {
        id = id,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        radius = radius,
        author = caller:GetName(),
    })

    m.BroadcastStopPermZones()
    reply(true)
end)

m:OnNetCb('removeStopPermZone', function(playerId, reply, zoneId)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.HasPermission(caller, 'manage_stop_perm') then
        return reply(false)
    end

    local numericId = math.tointeger(tonumber(zoneId))

    if not numericId or not m.StopPermZones[numericId] then
        return reply(false)
    end

    m.StopPermZones[numericId] = nil
    DB.Delete(COLLECTION, tostring(numericId))
    m.BroadcastStopPermZones()

    reply(true)
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(250)
    end

    Wait(1500)
    m.LoadStopPermZones()
end)
