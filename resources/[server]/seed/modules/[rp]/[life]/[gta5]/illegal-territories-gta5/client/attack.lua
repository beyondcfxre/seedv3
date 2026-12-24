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
local CFG = m:CFG()

local ui = Modules.Get("ui")

local zoneBlips = {}

local function removeZoneBlips(territoryId)
    local blips <const> = zoneBlips[territoryId]
    if not blips then
        return
    end

    for i = 1, #blips do
        blips[i]:Remove()
    end

    zoneBlips[territoryId] = nil
end

local ALERTS <const> = {
    contestStarted = { title = "illegal_territories_contest_started", subtitle = "illegal_territories_contest_started_desc" },
    neutralClaimed = { title = "illegal_territories_neutral_claimed", subtitle = "illegal_territories_neutral_claimed_desc" },
    attackStarted = { title = "illegal_territories_attack_started", subtitle = "illegal_territories_attack_started_desc" },
    zoneCapturing = { title = "illegal_territories_zone_capturing", subtitle = "illegal_territories_zone_capturing_desc" },
    zoneCaptured = { title = "illegal_territories_zone_captured", subtitle = "illegal_territories_winner", duration = 4000 },
}

local function showAlert(kind, territoryId, orgId, zoneIndex)
    local alert <const> = ALERTS[kind]
    local subtitle <const> = i18n(alert.subtitle, m.GetOrganizationLabel(orgId), m.GetTerritoryLabel(territoryId))

    ui.ShowSplash(i18n(alert.title, zoneIndex), subtitle, alert.duration or 6000)
end

m:OnNet("alert", showAlert)

local function setZoneBlips(territoryId, zones)
    removeZoneBlips(territoryId)

    local blips = {}

    for i = 1, #zones do
        local zone <const> = zones[i]

        blips[i] = GAME.RegisterBlip(vec3(zone.pos.x, zone.pos.y, zone.pos.z), true)
            :SetRadius(zone.radius + 0.0)
            :SetColour(CFG.AttackZoneBlip.colour)
            :SetAlpha(CFG.AttackZoneBlip.alpha)
            :SetDisplay(CFG.AttackZoneBlip.display)
            :SetAsShortRange(false)
            :SetFlashes(true)
            :Init()
    end

    zoneBlips[territoryId] = blips
end

m:OnNet("attack:started", function(territoryId, zones, attackerOrgId)
    setZoneBlips(territoryId, zones)

    showAlert("attackStarted", territoryId, attackerOrgId)
end)

m:OnNet("attack:sync", function(statuses, zonesByTerritory)
    for territoryId in pairs(zoneBlips) do
        removeZoneBlips(territoryId)
    end

    for territoryId, zones in pairs(zonesByTerritory) do
        setZoneBlips(territoryId, zones)
    end

    m:Emit("zoneStatusesSynced", statuses)
end)

m:OnNet("attack:ended", function(territoryId, winnerOrgId)
    local holding <const> = m.GetHoldings()[territoryId]
    if holding then
        holding.attack = false
    end

    removeZoneBlips(territoryId)

    ui.ShowSplash(i18n("illegal_territories_attack_ended"), i18n("illegal_territories_winner", m.GetOrganizationLabel(winnerOrgId)), 6000)
end)

m:OnNet("attack:stopped", function(territoryId)
    local holding <const> = m.GetHoldings()[territoryId]
    if holding then
        holding.attack = false
    end

    removeZoneBlips(territoryId)

    ui.ShowSplash(i18n("illegal_territories_attack_stopped"), i18n("illegal_territories_attack_stopped_desc", m.GetTerritoryLabel(territoryId)), 6000)
end)
