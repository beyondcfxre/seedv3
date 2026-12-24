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

S.Register('radar', i18n('mobile_radar'), {
    category = 'device',
    icon = 'radar',
    weight = 4.0,
    isUnique = true,
    objectModelKey = 'prop_radar'
})

m.Radars = m.Radars or {}

function m.PlaceRadar(player, coords, heading, societyId)
    if not player or type(coords) ~= 'vector3' then
        return nil
    end

    if not S.HasItem(player, 'radar', 1) then
        return nil
    end

    local id = DB.GenerateId()

    local radar = {
        id = id,
        ownerCharacterId = player:GetCharacterId(),
        societyId = societyId,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        heading = heading or 0.0,
        createdAt = os.time(),
    }

    m.Radars[id] = radar
    DB.Set('radars', id, radar)

    S.Log(player, 'items.radar.placed', '${actor} a posé un radar', { id = id })
    SEED.Emit('radar:placed', radar, player)

    return radar
end

function m.RemoveRadar(id)
    local radar = m.Radars[id]

    if not radar then
        return false
    end

    m.Radars[id] = nil
    DB.Delete('radars', id)
    SEED.Emit('radar:removed', radar)

    return true
end

function m.GetRadarsNear(coords, radius)
    local found = {}

    for _, radar in pairs(m.Radars) do
        local radarCoords = vector3(radar.coords.x, radar.coords.y, radar.coords.z)

        if #(radarCoords - coords) <= radius then
            found[#found + 1] = radar
        end
    end

    return found
end

CreateThread(function()
    while not DB.IsReady() do
        Wait(100)
    end

    m.Radars = DB.All('radars')

    for id, radar in pairs(m.Radars) do
        if type(radar.coords) ~= 'table' then
            m.Radars[id] = nil
        end
    end
end)
