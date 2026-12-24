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

local ui = Modules.Get("ui")

local STATUS_LABELS <const> = {
    claim = "illegal_territories_status_claim",
    war = "illegal_territories_status_war",
}

local zoneStatuses = {}
local currentTerritoryId = nil
local shownStatus = nil

local function refreshStatus()
    local status <const> = currentTerritoryId and zoneStatuses[currentTerritoryId] or nil

    if status == shownStatus then
        return
    end

    shownStatus = status

    ui.SetTerritoryBadge(status and { label = i18n(STATUS_LABELS[status]), status = status } or nil)
end

local function setStatuses(statuses)
    zoneStatuses = statuses

    refreshStatus()
end

m:OnNet("zoneStatuses", setStatuses)
m:On("zoneStatusesSynced", setStatuses)

m:On("territoryChanged", function(territory)
    currentTerritoryId = territory and territory.id

    refreshStatus()
end)
