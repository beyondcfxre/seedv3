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

local TERRITORY_CHECK_INTERVAL <const> = 1000
local NO_ACTIONS <const> = { capture = false, cancelCapture = false, attack = false }

local organizations = {}
local holdings = {}
local playerOrgId = false
local canManage = false
local isStaff = false
local isWatching = false

function m.GetHoldings()
    return holdings
end

function m.GetOrganizationLabel(orgId)
    local organization <const> = organizations[tostring(orgId)]

    return organization and organization.name or i18n("illegal_territories_unknown_org")
end

function m.GetTerritoryLabel(territoryId)
    local territory <const> = m.GetCfgTerritoryById(territoryId)

    return territory and territory.label or territoryId
end

function m.HasOrganization(orgId)
    return organizations[orgId] ~= nil
end

function m.GetOrgHQ(orgId)
    local organization <const> = organizations[orgId]

    return organization and organization.hq or nil
end

function m.HasAttackZones(territoryId)
    local holding <const> = holdings[territoryId]

    return holding ~= nil and holding.hasAttackZones
end

local function indexHoldings()
    local owners, influences, captures, attacks = {}, {}, {}, {}

    for territoryId, holding in pairs(holdings) do
        if holding.ownerOrgId then
            owners[territoryId] = { orgId = holding.ownerOrgId, protectedUntil = holding.protectedUntil or nil }
        end

        if #holding.capturing > 0 then
            captures[territoryId] = {}

            for i = 1, #holding.capturing do
                captures[territoryId][holding.capturing[i]] = true
            end
        end

        influences[territoryId] = holding.influences
        attacks[territoryId] = holding.attack or nil
    end

    m.Owners, m.Influences, m.Captures, m.Attacks = owners, influences, captures, attacks
end

local function buildActions(territoryId)
    if not canManage or not playerOrgId then
        return NO_ACTIONS
    end

    return {
        capture = m.CanStartCapture(territoryId, playerOrgId) == nil,
        cancelCapture = m.CanCancelCapture(territoryId, playerOrgId) == nil,
        attack = m.CanStartAttack(territoryId, playerOrgId) == nil,
    }
end

local function toPercents(influences)
    local percents = {}

    for orgId, points in pairs(influences) do
        percents[orgId] = math.floor(points / CFG.MaxInfluencePerTerritory * 1000) / 10
    end

    return percents
end

local function pushHoldings()
    indexHoldings()

    local view = {}

    for territoryId, holding in pairs(holdings) do
        local entry = table.clone(holding)

        entry.influences = toPercents(holding.influences)
        entry.actions = buildActions(territoryId)
        view[territoryId] = entry
    end

    ui.vueUi:SendMessage({ action = "pauseTerritories_setHoldings", holdings = view })
end

local function pushSnapshot()
    ui.vueUi:SendMessage({ action = "pauseTerritories_setOrgs", orgs = organizations })
    pushHoldings()
    ui.vueUi:SendMessage({ action = "pauseTerritories_setPlayerOrg", orgId = playerOrgId, isStaff = isStaff })
end

local function applySnapshot(payload)
    if not payload then
        return
    end

    organizations = payload.organizations or {}
    holdings = payload.holdings or {}
    playerOrgId = payload.playerOrgId or false
    canManage = payload.canManage or false
    isStaff = payload.isStaff or false

    if not ui.vueUi then
        return
    end

    pushSnapshot()
end

local function setWatching(state)
    if state == isWatching then
        return
    end

    isWatching = state

    m:EmitServerCb("watchTerritories", applySnapshot, state)
end

local function runOrgAction(event, territoryId)
    m:EmitServerCb(event, function(errCode)
        if not errCode then
            return
        end

        GAME.Notification(CFG.Errors[errCode] or CFG.Errors[0x1])
    end, territoryId)
end

local function notifyStaffResult(errCode)
    if errCode then
        GAME.Notification(CFG.Errors[errCode] or CFG.Errors[0x1])
        return
    end

    GAME.Notification(i18n("illegal_territories_updated"))
end

local UiReceivers <const> = {
    ["pauseTerritories_startCapture"] = function(data, cb)
        cb({})
        runOrgAction("startCapture", data.territoryId)
    end,

    ["pauseTerritories_cancelCapture"] = function(data, cb)
        cb({})
        runOrgAction("cancelCapture", data.territoryId)
    end,

    ["pauseTerritories_startAttack"] = function(data, cb)
        cb({})
        runOrgAction("startAttack", data.territoryId)
    end,

    ["pauseTerritories_staffClaim"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:claimTerritory", notifyStaffResult, data.territoryId, data.orgId)
    end,

    ["pauseTerritories_staffRelease"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:releaseTerritory", notifyStaffResult, data.territoryId)
    end,

    ["pauseTerritories_staffAddInfluence"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:addInfluence", notifyStaffResult, data.territoryId, data.orgId, data.percent)
    end,

    ["pauseTerritories_staffStartAttack"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:startAttack", notifyStaffResult, data.territoryId, data.orgId)
    end,

    ["pauseTerritories_staffAddAttackScore"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:addAttackScore", notifyStaffResult, data.territoryId, data.orgId, data.points)
    end,

    ["pauseTerritories_staffGiveAttackZone"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:giveAttackZone", notifyStaffResult, data.territoryId, data.orgId, data.zoneIndex)
    end,

    ["pauseTerritories_staffStopAttack"] = function(data, cb)
        cb({})
        m:EmitServerCb("admin:stopAttack", notifyStaffResult, data.territoryId)
    end,

    ["pauseTerritories_watch"] = function(data, cb)
        cb({})
        setWatching(data.state == true)
    end,
}

m:OnNet("snapshot", applySnapshot)

m:OnNet("setHoldings", function(payload)
    holdings = payload or {}

    pushHoldings()
end)

m:OnNet("setHolding", function(territoryId, holding)
    holdings[territoryId] = holding

    pushHoldings()
end)

m:OnNet("influenceLost", function(territoryId)
    GAME.Notification(i18n("illegal_territories_influence_lost", m.GetTerritoryLabel(territoryId)))
end)

m:OnNet("rumor", function(rumorKey, territoryId, coords)
    GAME.ChoiceNotification(
        i18n("illegal_territories_rumor_title"),
        i18n("illegal_territories_rumor_subject"),
        i18n(rumorKey, m.GetTerritoryLabel(territoryId)),
        "DIA_SHOP",
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
        end
    )
end)

m:OnNet("attack:tick", function(territoryId, attack)
    local holding = holdings[territoryId]
    if holding then
        holding.attack = attack
    end

    if not isWatching then
        return
    end

    ui.vueUi:SendMessage({
        action = "pauseTerritories_setAttack",
        territoryId = territoryId,
        attack = attack
    })
end)

local function pushZones()
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({
        action = "pauseTerritories_setZones",
        zones = m.GetPauseMapTerritories(),
        timings = {
            neutralClaimDuration = CFG.NeutralClaimDuration,
            attackDuration = CFG.AttackDuration,
            scoreInterval = CFG.AttackZoneScoreInterval,
            incomeInterval = CFG.TerritoryIncomeInterval,
        }
    })
end

m:On("settingsInit", pushZones)
m:On("settingsChanged", pushZones)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver <const> = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)

    pushZones()
    pushSnapshot()
end)

m:OnStart(function()
    m:Thread(function()
        local currentId = nil

        while true do
            local territory <const> = m.GetTerritoryAtCoords(CPlayer().Coords)
            local id <const> = territory and territory.id

            if id ~= currentId then
                currentId = id

                m:Emit("territoryChanged", territory)
            end

            Wait(TERRITORY_CHECK_INTERVAL)
        end
    end)
end)
