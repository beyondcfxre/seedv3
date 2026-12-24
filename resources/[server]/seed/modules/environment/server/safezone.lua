--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('environment')
if not m then
    return
end

local safezones = {}

function m.RegisterSafezone(id, coords, radius, label)
    if type(id) ~= 'string' or type(coords) ~= 'table' or type(radius) ~= 'number' or radius <= 0 then
        return false
    end

    safezones[id] = {
        id = id,
        coords = vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0),
        radius = radius,
        label = label,
    }

    return true
end

function m.UnregisterSafezone(id)
    safezones[id] = nil
end

function m.GetSafezones()
    return safezones
end

function m.GetSafezoneAt(coords)
    if not coords then
        return nil
    end

    for _, zone in pairs(safezones) do
        if #(coords - zone.coords) <= zone.radius then
            return zone
        end
    end

    return nil
end

function m.GetPlayerSafezone(player)
    if not player or not player:GetCharacter() then
        return nil
    end

    return m.GetSafezoneAt(player:GetCoords())
end

function m.IsPlayerSafe(player)
    return m.GetPlayerSafezone(player) ~= nil
end

AddEventHandler('playerDropped', function()
end)

local EDITOR_PREFIX <const> = 'editor:'
local SYNC_INTERVAL_MS <const> = 15000

local function syncEditorSafezones()
    local editor = Modules.Get('world-editor')

    if not editor or not editor.GetNodesOfType then
        return
    end

    local seen = {}

    for _, node in ipairs(editor.GetNodesOfType('safezones') or {}) do
        local id = node.nodeId or node.id
        local coords = node.coords
        local range = tonumber(node.range)

        if id and coords and coords.x and range and range > 0 and node.active ~= false and not node.nodeDisabled then
            local key = EDITOR_PREFIX .. id
            seen[key] = true
            m.RegisterSafezone(key, coords, range + 0.0, node.label or node.nodeLabel)
        end
    end

    for id in pairs(safezones) do
        if id:sub(1, #EDITOR_PREFIX) == EDITOR_PREFIX and not seen[id] then
            safezones[id] = nil
        end
    end
end

local DEFAULT_SAFEZONES <const> = {
    { label = 'Hôpital Pillbox', coords = vector3(298.60, -584.50, 43.26), range = 45.0 },
    { label = 'Commissariat Mission Row', coords = vector3(441.00, -982.00, 30.69), range = 45.0 },
    { label = 'Hôpital Sandy Shores', coords = vector3(1839.60, 3672.90, 34.28), range = 30.0 },
    { label = 'Shérif Sandy Shores', coords = vector3(1853.20, 3686.50, 34.27), range = 25.0 },
    { label = 'Hôpital Paleto Bay', coords = vector3(-247.80, 6331.50, 32.43), range = 30.0 },
    { label = 'Shérif Paleto Bay', coords = vector3(-446.00, 6013.00, 31.72), range = 30.0 },
}

local function buildDefaultSafezones()
    local list = {}

    for _, zone in ipairs(DEFAULT_SAFEZONES) do
        list[#list + 1] = {
            label = zone.label,
            values = {
                coords = { x = zone.coords.x, y = zone.coords.y, z = zone.coords.z },
                range = zone.range,
                active = true,
            },
        }
    end

    return list
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000
    local heists = Modules.Get('heists-handler-gta5')

    while (not heists or not heists.SeedEditorNodes) and GetGameTimer() < deadline do
        Wait(500)
        heists = Modules.Get('heists-handler-gta5')
    end

    if heists and heists.SeedEditorNodes then
        heists.SeedEditorNodes('safezones_default_v1', 'Zones safe', 'safezones', buildDefaultSafezones)
    end

    while true do
        local ok, err = pcall(syncEditorSafezones)

        if not ok then
            IO.Warn(('environment: safezones sync failed: %s'):format(tostring(err)))
        end

        Wait(SYNC_INTERVAL_MS)
    end
end)

SEED.AddCommand('safezone', function(playerId, args, player, reply)
    local zone = m.GetPlayerSafezone(player)
    local count = 0

    for _ in pairs(safezones) do
        count = count + 1
    end

    if zone then
        reply(('Vous êtes dans la zone safe « %s » (%d zone(s) au total).'):format(zone.label or zone.id, count))
    else
        reply(('Vous n\'êtes dans aucune zone safe (%d zone(s) au total).'):format(count))
    end
end, { help = 'Indique si vous êtes dans une zone safe' }, { permission = 'access_admin_menu' })
