--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('achievements-gta5')

local CFG = m:CFG()

local function nodeOf(nodeId, nodeType)
    local editor = Modules.Get('world-editor')
    local node = editor and editor.GetNode(nodeId)

    if not node or node.nodeDisabled or (node.nodeType and node.nodeType ~= nodeType) then
        return nil
    end

    return node
end

local function coordsOf(value)
    if type(value) == 'vector3' then
        return value
    end

    if type(value) == 'table' and value.x then
        return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
    end

    return nil
end

local function isNear(playerId, coords, radius)
    local ped = GetPlayerPed(playerId)
    return ped ~= 0 and coords ~= nil and #(GetEntityCoords(ped) - coords) <= radius
end

m:OnNet('visitedPoint', function(playerId, nodeId)
    local node = nodeOf(nodeId, 'achievement-points-of-interest')

    if node and isNear(playerId, coordsOf(node.coords), CFG.PointOfInterestRadius + 10.0) then
        m.AddUnique(playerId, 'exp:globetrotter', nodeId)
    end
end)

m:OnNet('landedOnRooftop', function(playerId, nodeId)
    local node = nodeOf(nodeId, 'achievement-rooftop-zones')

    if node and isNear(playerId, coordsOf(node.coords), (tonumber(node.radius) or 25.0) + 10.0) then
        m.Unlock(playerId, 'exp:perfectLanding')
    end
end)

m:OnNet('enteredHiddenSpot', function(playerId, nodeId)
    local node = nodeOf(nodeId, 'achievement-hidden-spots')

    if node and isNear(playerId, coordsOf(node.coords), (tonumber(node.radius) or 3.0) + 10.0) then
        m.Unlock(playerId, 'exp:notSupposedToBeHere')
    end
end)

m:OnNet('foundEasterEgg', function(playerId, nodeId)
    local node = nodeOf(nodeId, 'achievement-easter-eggs')

    if not node then
        return
    end

    local prop = node.prop

    if type(prop) ~= 'table' then
        local editor = Modules.Get('world-editor')
        prop = editor and prop and editor.GetNode(prop) or nil
    end

    local coords = prop and coordsOf(prop.coords)

    if coords and not isNear(playerId, coords, 15.0) then
        return
    end

    m.AddUnique(playerId, 'exp:unitySecret', nodeId)
end)

local pendingAlerts = {}

function m.SendAlert(coords, playerIds)
    coords = coordsOf(coords)

    if not coords then
        return
    end

    for _, playerId in ipairs(playerIds or {}) do
        local id = type(playerId) == 'table' and playerId.source or playerId

        pendingAlerts[id] = { coords = coords, at = os.time() }
        m:EmitClient('alert', id, coords)
    end
end

m:OnNet('answeredAlert', function(playerId)
    local alert = pendingAlerts[playerId]

    if not alert or os.time() - alert.at > 30 * 60 then
        return
    end

    if isNear(playerId, alert.coords, CFG.AlertRadius + 20.0) then
        pendingAlerts[playerId] = nil
        m.Add(playerId, 'srv:robberyAlert', 1)
    end
end)

AddEventHandler('playerDropped', function()
    pendingAlerts[source] = nil
end)