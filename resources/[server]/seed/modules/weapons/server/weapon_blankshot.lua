--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

if not m then
    return
end

local S = m.Server

m:OnNet('setBlankshot', function(playerId, state)
    local player = SEED.GetPlayer(playerId)

    if not player or type(state) ~= 'boolean' then
        return
    end

    local character = player:GetCharacter()

    if not character then
        return
    end

    local current = character.currentWeapon

    if state and (not current or not S.FindItem(player, current.uid, current.name)) then
        return
    end

    player:SetSession('blankshot', state)

    if not state then
        player:ClearSession('blankshot')
    end
end)

function m.IsBlankshot(player)
    return player ~= nil and player:GetSession('blankshot') == true
end

SEED.On('player:characterDropped', function(player)
    player:ClearSession('blankshot')
end)
