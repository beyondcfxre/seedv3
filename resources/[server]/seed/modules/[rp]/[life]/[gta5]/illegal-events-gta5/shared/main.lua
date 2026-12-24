--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

m:LoadConfigs({
    AutoEventType = m.AutoEventType,
    AutoEventTarget = m.AutoEventTarget
})

local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')
local contracts = Modules.Get("contracts-gta5")

local autoEventsFactories = {}

function m.GetEventFactory(autoEventType)
    return autoEventsFactories[autoEventType]
end

function m.ContractId(autoEventType)
    return "event_" .. autoEventType
end

m.Contracts = {
    [m.AutoEventType.THREATS] = {
        rating = 2,
        description = "illegal_events_contract_threats",
        items = { { category = "weapon", look = "weapon_pistol", label = i18nU("weapon"), darkMarket = false } },
        coords = function(mission) return mission.criminal.position.xyz end
    },
    [m.AutoEventType.GO_FAST] = {
        rating = 2,
        description = "illegal_events_contract_go_fast",
        coords = function(mission) return mission.from.xyz end
    },
    [m.AutoEventType.KOTH] = {
        rating = 3,
        minPlayers = 3,
        description = "illegal_events_contract_koth",
        coords = function(mission) return mission.center end
    },
    [m.AutoEventType.PACKAGE] = {
        rating = 3,
        minPlayers = 2,
        description = "illegal_events_contract_package",
        coords = function(mission) return mission.coords.xyz end
    },
    [m.AutoEventType.STEAL_VEHICLE] = {
        rating = 1,
        description = "illegal_events_contract_steal_vehicle",
        coords = function(mission) return mission.coords.xyz end,
        reward = function(mission) return m.GetStolenVehicleReward(mission.vehicleModel) end
    }
}

local function getMissions(autoEventType)
    local nodeType = m.MissionNodeTypes[autoEventType]
    local manager = nodeType and worldEditorMod.WorldRoot:GetNodeManager(nodeType)
    return manager and manager:GetAllNodes() or {}
end

local function getMissionsPayout(contract, autoEventType)
    local payout

    for _, mission in pairs(getMissions(autoEventType)) do
        local reward <const> = contract.reward and contract.reward(mission) or mission.reward

        if reward and reward > 0 then
            payout = payout or { min = reward, max = reward }
            payout.min, payout.max = math.min(payout.min, reward), math.max(payout.max, reward)
        end
    end

    return payout
end

function m.DefaultContractItems(eventCfg)
    local contract = m.Contracts[eventCfg.type]
    return contract.items or eventCfg.extra.requiredItem and { { eventCfg.extra.requiredItem, 1 } } or nil
end

local function registerContract(eventCfg)
    local contract = m.Contracts[eventCfg.type]
    if not contract then
        return
    end

    local crewXp, influence

    for _, mission in pairs(getMissions(eventCfg.type)) do
        local rewards = mission.rewards or eventCfg.extra
        if rewards.crewXpForParticipant then
            crewXp = math.max(crewXp or 0, rewards.crewXpForParticipant + rewards.crewXpForWinner)
            influence = math.max(influence or 0, rewards.influenceForWinner)
        end
    end

    contracts.Register(contracts.WithConfig({
        id = m.ContractId(eventCfg.type),
        name = eventCfg.label,
        kind = "mission",
        rating = contract.rating,
        description = contract.description,
        settings = { id = "illegal-events-gta5", list = "Events", key = "type", value = eventCfg.type, nameField = "label" },
        minPlayers = contract.minPlayers,
        minCops = function() return not DEV and eventCfg.minCops or 0 end,
        entryFee = (eventCfg.price or 0) > 0 and eventCfg.price or nil,
        items = m.DefaultContractItems(eventCfg),
        payout = function() return getMissionsPayout(contract, eventCfg.type) end,
        crewXp = crewXp,
        influence = influence,
        coords = function()
            local spots = {}

            for _, autoEvent in pairs(m.runningAutoEvents) do
                if autoEvent.parent.type == eventCfg.type and autoEvent.mission then
                    local ok <const>, spot <const> = pcall(contract.coords, autoEvent.mission)

                    if ok and spot then
                        return { spot }
                    end
                end
            end

            for _, mission in pairs(getMissions(eventCfg.type)) do
                local ok, spot = pcall(contract.coords, mission)
                if ok and spot then
                    spots[#spots + 1] = spot
                end
            end

            return spots
        end,
        offer = function(player)
            return m.InviteTimeLeft(player, eventCfg.type), CFG.InvitationTimeout
        end,
        onAccept = function(player)
            return m.AcceptInvite(player, eventCfg.type)
        end,
        onCancel = function(player)
            m.CancelInvite(player, eventCfg.type)
        end
    }, eventCfg))
end

for i = 1, #CFG.Events do
    local eventCfg <const> = CFG.Events[i]
    local autoEvent = m.AutoEventFactory(eventCfg.type, eventCfg.target, eventCfg.label, eventCfg.duration, eventCfg.invitationDetails, eventCfg.maxPlayers, eventCfg.maxOrgs, eventCfg.extra)
    autoEventsFactories[eventCfg.type] = autoEvent
end

local function refreshFactories()
    for _, eventCfg in ipairs(CFG.Events or {}) do
        local factory = autoEventsFactories[eventCfg.type]

        if factory then
            factory.target = eventCfg.target
            factory.label = eventCfg.label
            factory.duration = eventCfg.duration
            factory.invitationDetails = eventCfg.invitationDetails
            factory.maxPlayers = eventCfg.maxPlayers
            factory.maxOrgs = eventCfg.maxOrgs
            factory.minCops = eventCfg.minCops or 0
            factory.extra = eventCfg.extra

            if IS_SERVER and not CFG.EventsDisabled then
                registerContract(eventCfg)
            end
        end
    end
end

m:On('settingsInit', refreshFactories)
m:On('settingsChanged', refreshFactories)

function m.GetEvents()
    return CFG.Events or {}
end

function m.GetChemistOutfitExtra(player, index)
    if index == 1 then
        if player.character.skin.model == `mp_m_freemode_01` then
            return {
                ['_v'] = 1,
                ['p'] = `mp_m_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_M_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_M_LEGS_7_0`,
                ['c:6:h'] = `DLC_MP_HEIST_M_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_M_JBIB_14_0`,
                ['c:3:h'] = `DLC_MP_HEIST_M_TORSO_69_1`,
                ['c:7:h'] = `DLC_MP_HEIST_M_SPECIAL_7_0`,
                ['isChemist'] = true
            }
        else
            return {
                ['_v'] = 1,
                ['p'] = `mp_f_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_F_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_F_LEGS_8_0`,
                ['c:6:h'] = `DLC_MP_HEIST_F_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_F_JBIB_15_0`,
                ['c:3:h'] = `DLC_MP_HEIST_F_TORSO_81_1`,
                ['c:7:h'] = `DLC_MP_HEIST_F_SPECIAL_11_0`,
                ['isChemist'] = true
            }
        end
    elseif index == 2 then
        if player.character.skin.model == `mp_m_freemode_01` then
            return {
                ['_v'] = 1,
                ['p'] = `mp_m_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_M_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_M_LEGS_7_1`,
                ['c:6:h'] = `DLC_MP_HEIST_M_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_M_JBIB_14_1`,
                ['c:3:h'] = `DLC_MP_HEIST_M_TORSO_19_0`,
                ['c:7:h'] = `DLC_MP_HEIST_M_SPECIAL_7_1`,
                ['isChemist'] = true
            }
        else
            return {
                ['_v'] = 1,
                ['p'] = `mp_f_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_F_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_F_LEGS_8_1`,
                ['c:6:h'] = `DLC_MP_HEIST_F_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_F_JBIB_15_1`,
                ['c:3:h'] = `DLC_MP_HEIST_F_TORSO_16_0`,
                ['c:7:h'] = `DLC_MP_HEIST_F_SPECIAL_11_1`,
                ['isChemist'] = true
            }
        end
    elseif index == 3 then
        if player.character.skin.model == `mp_m_freemode_01` then
            return {
                ['_v'] = 1,
                ['p'] = `mp_m_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_M_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_M_LEGS_7_2`,
                ['c:6:h'] = `DLC_MP_HEIST_M_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_M_JBIB_14_2`,
                ['c:3:h'] = `DLC_MP_HEIST_M_TORSO_69_0`,
                ['c:7:h'] = `DLC_MP_HEIST_M_SPECIAL_7_2`,
                ['isChemist'] = true
            }
        else
            return {
                ['_v'] = 1,
                ['p'] = `mp_f_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_F_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_F_LEGS_8_2`,
                ['c:6:h'] = `DLC_MP_HEIST_F_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_F_JBIB_15_2`,
                ['c:3:h'] = `DLC_MP_HEIST_F_TORSO_81_0`,
                ['c:7:h'] = `DLC_MP_HEIST_F_SPECIAL_11_2`,
                ['isChemist'] = true
            }
        end
    elseif index == 4 then
        if player.character.skin.model == `mp_m_freemode_01` then
            return {
                ['_v'] = 1,
                ['p'] = `mp_m_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_M_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_M_LEGS_7_3`,
                ['c:6:h'] = `DLC_MP_HEIST_M_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_M_JBIB_14_3`,
                ['c:3:h'] = `DLC_MP_HEIST_M_TORSO_69_0`,
                ['c:7:h'] = `DLC_MP_HEIST_M_SPECIAL_7_3`,
                ['isChemist'] = true
            }
        else
            return {
                ['_v'] = 1,
                ['p'] = `mp_f_freemode_01`,
                ['c:1:h'] = `DLC_MP_HEIST_F_BERD_11_0`,
                ['c:4:h'] = `DLC_MP_HEIST_F_LEGS_8_3`,
                ['c:6:h'] = `DLC_MP_HEIST_F_FEET_0_0`,
                ['c:11:h'] = `DLC_MP_HEIST_F_JBIB_15_3`,
                ['c:3:h'] = `DLC_MP_HEIST_F_TORSO_81_0`,
                ['c:7:h'] = `DLC_MP_HEIST_F_SPECIAL_11_3`,
                ['isChemist'] = true
            }
        end
    end
end

function m.GetChemistOutfitName(index)
    if index == 1 then
        return i18n('illegal_events_chemist_outfit_white')
    elseif index == 2 then
        return i18n('illegal_events_chemist_outfit_black')
    elseif index == 3 then
        return i18n('illegal_events_chemist_outfit_yellow')
    elseif index == 4 then
        return i18n('illegal_events_chemist_outfit_blue')
    end

    return nil
end