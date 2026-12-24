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

local subscribers = {}

local REFRESH_INTERVAL <const> = 15000

function m.BuildGhost(player, viewer)
    local character = player:GetCharacter()

    if not character then
        return nil
    end

    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return nil
    end

    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    return {
        playerServerId = player.source,
        name = player:GetFullName() or player:GetName(),
        position = vector3(coords.x, coords.y, coords.z),
        heading = heading,
        skin = character.skin,
        dropLabel = os.date('%H:%M:%S'),
        timeStr = os.date('%H:%M'),
    }
end

function m.GetGhostsFor(viewer)
    local ghosts = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if player.source ~= viewer.source then
            if not player:GetSession('vanish') or m.HasPermission(viewer, 'see_vanish_players') then
                local ghost = m.BuildGhost(player, viewer)

                if ghost then
                    ghosts[#ghosts + 1] = ghost
                end
            end
        end
    end

    return ghosts
end

function m.SendShadowSnapshot(viewer)
    m:EmitClient('toggleShadowTrace', viewer.source, true, m.GetGhostsFor(viewer))
end

m:OnNet('toggleShadowTrace', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.HasPermission(player, 'manage_players') then
        return
    end

    if subscribers[playerId] then
        subscribers[playerId] = nil
        m:EmitClient('toggleShadowTrace', playerId, false, {})
        return
    end

    subscribers[playerId] = true
    m.SendShadowSnapshot(player)
end)

CreateThread(function()
    while true do
        Wait(REFRESH_INTERVAL)

        for playerId in pairs(subscribers) do
            local viewer = SEED.GetPlayer(playerId)

            if viewer then
                m:EmitClient('toggleShadowTrace', playerId, true, m.GetGhostsFor(viewer))
            else
                subscribers[playerId] = nil
            end
        end
    end
end)

SEED.On('player:characterSelected', function(player)
    for viewerId in pairs(subscribers) do
        local viewer = SEED.GetPlayer(viewerId)

        if viewer and viewer.source ~= player.source then
            local ghost = m.BuildGhost(player, viewer)

            if ghost then
                m:EmitClient('addGhost', viewerId, ghost)
            end
        end
    end
end)

SEED.On('player:dropped', function(player)
    subscribers[player.source] = nil

    for viewerId in pairs(subscribers) do
        m:EmitClient('removeGhosts', viewerId, { player.source })
    end
end)

SEED.AddCommand('shadow_trace', function(playerId, _, player)
    if not player then
        return
    end

    if subscribers[playerId] then
        subscribers[playerId] = nil
        m:EmitClient('toggleShadowTrace', playerId, false, {})
        return
    end

    subscribers[playerId] = true
    m.SendShadowSnapshot(player)
end, { help = 'Afficher les joueurs récemment déconnectés' }, { permission = 'manage_players' })