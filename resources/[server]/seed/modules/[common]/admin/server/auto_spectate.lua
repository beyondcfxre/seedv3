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

local CFG = m:CFG() or {}

local ignoredUntil = {}
local validatedUntil = {}

local function isEligible(player)
    local characterId = player:GetCharacterId()

    if not characterId then
        return false
    end

    local now = GetGameTimer()

    if ignoredUntil[characterId] and ignoredUntil[characterId] > now then
        return false
    end

    if validatedUntil[characterId] and validatedUntil[characterId] > now then
        return false
    end

    return true
end

local function pickCandidate(staff)
    for _, report in pairs(DB.All('admin_reports')) do
        if report.status == 'pending' and report.reported and report.reported.serverId then
            local target = SEED.GetPlayer(report.reported.serverId)

            if target and target.source ~= staff.source and isEligible(target) then
                return target
            end
        end
    end

    local candidates = {}

    for _, player in pairs(SEED.GetPlayers()) do
        if player.source ~= staff.source and player:GetCharacter() and isEligible(player) then
            candidates[#candidates + 1] = player
        end
    end

    if #candidates == 0 then
        return nil
    end

    return candidates[math.random(1, #candidates)]
end

local function playerCoords(player)
    local ped = player:GetPed()

    if ped == 0 or not DoesEntityExist(ped) then
        return vector3(0.0, 0.0, 0.0)
    end

    return GetEntityCoords(ped)
end

m:OnNetCb('getAutoSpectatePlayer', function(playerId, reply)
    local staff = SEED.GetPlayer(playerId)

    if not staff or not m.HasPermission(staff, 'manage_players') then
        return reply(0x3)
    end

    local target = pickCandidate(staff)

    if not target then
        return reply(0x2)
    end

    staff:SetSession('autoSpectateTarget', target.source)
    reply(nil, target.source, playerCoords(target))
end)

m:OnNetCb('autoSpectateAction', function(playerId, reply, action)
    local staff = SEED.GetPlayer(playerId)

    if not staff or not m.HasPermission(staff, 'manage_players') then
        return reply(0x3)
    end

    local actionType = tonumber(action)
    local currentId = staff:GetSession('autoSpectateTarget')
    local current = currentId and SEED.GetPlayer(currentId)

    if current and current:GetCharacterId() then
        local characterId = current:GetCharacterId()

        if actionType == m.AutoSpectateActions.IGNORE then
            ignoredUntil[characterId] = GetGameTimer() + (CFG.IgnoredDuration or 120000)
        elseif actionType == m.AutoSpectateActions.VALIDATE then
            validatedUntil[characterId] = GetGameTimer() + (CFG.ValidatedDuration or 4 * 60 * 60 * 1000)
        end
    end

    local nextTarget = pickCandidate(staff)

    if not nextTarget then
        return reply(0x2)
    end

    staff:SetSession('autoSpectateTarget', nextTarget.source)
    reply(nil, nextTarget.source, playerCoords(nextTarget))
end)
