--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('ped')
if not m then
    return
end

local MAX_TACKLE_DISTANCE <const> = 3.5
local COOLDOWN_MS <const> = 1500

m:OnNet('ped:tackle', function(playerId, targetId)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId))

    if not player or not target or playerId == target.source then
        return
    end

    if not player:GetCharacter() or not target:GetCharacter() then
        return
    end

    if m.IsKnockedOut(playerId) or m.IsKnockedOut(target.source) then
        return
    end

    if not m.CanAttack(player) then
        return m:EmitClient('ped:playTackle', playerId, 0x2)
    end

    if #(player:GetCoords() - target:GetCoords()) > MAX_TACKLE_DISTANCE then
        return m:EmitClient('ped:playTackle', playerId, 0x1)
    end

    local last = player:GetSession('lastTackleAt') or 0

    if GetGameTimer() - last < COOLDOWN_MS then
        return m:EmitClient('ped:playTackle', playerId, 0x1)
    end

    player:SetSession('lastTackleAt', GetGameTimer())

    m:EmitClient('ped:playTackle', playerId, nil)
    m:EmitClient('ped:takeTackle', target.source, playerId)
end)

exports('canTackle', function(playerId)
    local player = SEED.GetPlayer(playerId)
    return player ~= nil and not m.IsKnockedOut(playerId) and m.CanAttack(player)
end)
