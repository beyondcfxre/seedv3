--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-territories-gta5")

local function now()
    return IS_SERVER and os.time() or SEED.GetSvTime()
end

function m.GetInfluence(territoryId, orgId)
    local entries = m.Influences[territoryId]
    if not entries then
        return 0
    end

    return entries[orgId] or 0
end

function m.HasEqualInfluenceWithOwner(territoryId, orgId)
    local owner = m.Owners[territoryId]
    if not owner then
        return false
    end
    return m.GetInfluence(territoryId, orgId) >= m.GetInfluence(territoryId, owner.orgId)
end

function m.IsTerritoryAdjacentToOrgOwned(territoryId, orgId)
    for neighbourId in pairs(m.AdjacencyById[territoryId] or {}) do
        local owner = m.Owners[neighbourId]
        if owner and owner.orgId == orgId then
            return true
        end
    end

    return false
end

function m.IsHQInTerritory(orgId, territory)
    local hq <const> = m.GetOrgHQ(orgId)
    if not hq then
        return false
    end

    return Utils.Math.IsPointInPolygon(hq, territory.polygon)
end

function m.CanOrgInteractWithTerritory(territory, orgId)
    local owner = m.Owners[territory.id]
    if owner and owner.orgId == orgId then
        return 0x5
    end

    if not m.IsHQInTerritory(orgId, territory) and not m.IsTerritoryAdjacentToOrgOwned(territory.id, orgId) then
        return 0x6
    end

    return nil
end

function m.IsTerritoryProtected(territoryId)
    local owner = m.Owners[territoryId]
    if not owner or not owner.protectedUntil then
        return false
    end

    return owner.protectedUntil > now()
end

function m.IsOrgCapturingTerritory(territoryId, orgId)
    local captures = m.Captures[territoryId]

    return captures ~= nil and captures[orgId] ~= nil
end

function m.IsOrgAlreadyCapturing(orgId)
    for _, captures in pairs(m.Captures) do
        if captures[orgId] then
            return true
        end
    end

    return false
end

function m.IsOrgAlreadyAttacking(orgId)
    for _, attack in pairs(m.Attacks) do
        if attack.attackerOrgId == orgId then
            return true
        end
    end

    return false
end

function m.CanStartCapture(territoryId, orgId)
    local territory = m.GetCfgTerritoryById(territoryId)
    if not territory then
        return 0xE
    end

    if not m.HasOrganization(orgId) then
        return 0x2
    end

    local interactErr = m.CanOrgInteractWithTerritory(territory, orgId)
    if interactErr then
        return interactErr
    end

    if m.IsOrgAlreadyCapturing(orgId) then
        return 0x8
    end

    if m.Attacks[territoryId] then
        return 0x9
    end

    return nil
end

function m.CanCancelCapture(territoryId, orgId)
    local captures = m.Captures[territoryId]
    if not captures or not captures[orgId] then
        return 0x5
    end

    if m.Attacks[territoryId] then
        return 0x9
    end

    return nil
end

function m.CanStartAttack(territoryId, attackerOrgId)
    local territory = m.GetCfgTerritoryById(territoryId)
    if not territory then
        return 0xE
    end

    if not m.HasOrganization(attackerOrgId) then
        return 0x2
    end

    if not m.HasAttackZones(territoryId) then
        return 0xD
    end

    local owner = m.Owners[territoryId]
    if not owner then
        return 0x5
    end

    if owner.orgId == attackerOrgId then
        return 0x5
    end

    local interactErr = m.CanOrgInteractWithTerritory(territory, attackerOrgId)
    if interactErr then
        return interactErr
    end

    if m.IsTerritoryProtected(territoryId) then
        return 0xA
    end

    if m.Attacks[territoryId] then
        return 0x9
    end

    if m.IsOrgAlreadyAttacking(attackerOrgId) then
        return 0xC
    end

    local captures = m.Captures[territoryId]
    if not captures or not captures[attackerOrgId] then
        return 0xF
    end

    if not m.HasEqualInfluenceWithOwner(territoryId, attackerOrgId) then
        return 0xB
    end

    return nil
end
