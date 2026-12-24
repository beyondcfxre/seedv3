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

m.ERRORS = m.ERRORS or {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_perms',
}

function m.GetPlayTime(player)
    if not player or not player:GetCharacter() then
        return 0
    end

    local character = player:GetCharacter()
    local seconds = tonumber(character.playTime) or tonumber(character.playtime) or 0

    if seconds <= 0 and character.createdAt then
        seconds = math.max(0, os.time() - character.createdAt)
    end

    return seconds * 1000
end

function m.CanUseWeapon(player)
    if player and player.isOwner then
        return true
    end

    local required = GlobalCFG.MinPlayTimeToUseWeapon or 0
    return m.GetPlayTime(player) >= required
end

function m.CanAttack(player)
    if player and player.isOwner then
        return true
    end

    local required = GlobalCFG.MinPlayTimeToAttack or 0
    return m.GetPlayTime(player) >= required
end

m.knockedOut = {}

function m.KnockOut(player, duration)
    if not player then
        return
    end

    m.knockedOut[player.source] = {
        untilAt = GetGameTimer() + math.max(1000, duration or 10000),
    }

    player:SetSession('knockedOut', true)
    m:EmitClient('ped:knockedOut', player.source, true)
end

function m.KnockIn(player)
    if not player then
        return
    end

    m.knockedOut[player.source] = nil
    player:ClearSession('knockedOut')
    m:EmitClient('ped:knockedOut', player.source, false)
end

function m.IsKnockedOut(playerId)
    local entry = m.knockedOut[playerId]

    if not entry then
        return false
    end

    if entry.untilAt <= GetGameTimer() then
        m.knockedOut[playerId] = nil
        return false
    end

    return true
end

AddEventHandler('playerDropped', function()
    m.knockedOut[source] = nil
end)
