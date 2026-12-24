--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('simple-crews-gta5')
local CFG = {}

local InfluencePointsActions = InfluencePointsActions

CFG.Errors = {
    [0x1] = i18n('generic_error'),
    [0x2] = i18n('crews_player_already_in_crew'),
    [0x3] = i18n('crews_cannot_kick'),
    [0x4] = i18n('crews_full'),
    [0x5] = i18n('crews_invite_pending'),
    [0x6] = i18n('crews_already_in_crew'),
    [0x7] = i18n('crews_leave_cooldown'),
    [0x8] = i18n('crews_set_boss_before_leaving')
}

CFG.CrewRanks = {
    [1] = { name = i18n('crews_rank_simple'), baseSlots = 4 },
    [2] = { name = i18n('crews_rank_gang'), baseSlots = 10 },
    [3] = { name = i18n('crews_rank_org'), baseSlots = 15 },
}

CFG.CrewGrades = {
    { type = 'default', label = i18n('member'), perms = E.SGPermissions.DEFAULT | E.SGPermissions.MANAGE_PROPERTIES | E.SGPermissions.MANAGE_VEHICLES },
    { type = 'boss',    label = i18n('leader') }
}

CFG.SlotsVipBonuses = {
    ['vip'] = 1,
    ['vip+'] = 2,
    ['mvp'] = 3,
    ['elite'] = 3,
    ['prestige'] = 3
}

CFG.Territories = {}

CFG.SpentTimeRewardInterval = 30 * 60 * 1000

CFG.InfluencePointsActionsRewards = {
    [InfluencePointsActions.SPENT_TIME] = 0,
    [InfluencePointsActions.KNIVES_KILL] = 80,
    [InfluencePointsActions.SHOT] = 40,
    [InfluencePointsActions.KILL] = 200,
    [InfluencePointsActions.DRUG_SOLD] = 10,
    [InfluencePointsActions.GRAFFITI_TAG] = 10
}

CFG.InfluencePointsActionsCooldowns = {
    [InfluencePointsActions.KNIVES_KILL] = 10 * 60 * 1000,
    [InfluencePointsActions.SHOT] = 10 * 60 * 1000,
    [InfluencePointsActions.KILL] = 10 * 60 * 1000,
    [InfluencePointsActions.DRUG_SOLD] = 0,
    [InfluencePointsActions.GRAFFITI_TAG] = 0
}

CFG.InfluencePointsActionsNames = {
    [InfluencePointsActions.SPENT_TIME] = i18n('crews_influence_time_spent'),
    [InfluencePointsActions.KNIVES_KILL] = i18n('crews_influence_knife_kill'),
    [InfluencePointsActions.SHOT] = i18n('crews_influence_shot'),
    [InfluencePointsActions.KILL] = i18n('crews_influence_kill'),
    [InfluencePointsActions.DRUG_SOLD] = i18n('drug_sale'),
    [InfluencePointsActions.GRAFFITI_TAG] = i18n('graffiti')
}

CFG.InfluencePointsActionsAlerts = {
    [InfluencePointsActions.KNIVES_KILL] = i18n('crews_alert_knife_kill'),
    [InfluencePointsActions.SHOT] = i18n('crews_alert_shot'),
    [InfluencePointsActions.KILL] = i18n('crews_alert_kill'),
    [InfluencePointsActions.DRUG_SOLD] = i18n('crews_alert_drug_sold'),
    [InfluencePointsActions.GRAFFITI_TAG] = i18n('crews_alert_graffiti'),
}

CFG.MinCrewRankToInfluence = 2
CFG.CrewAlertsCooldown = 5 * 60 * 1000

CFG.DrugSaleTerritoryOwnerBonusesPerIP = {
    [100] = 10,
    [500] = 20,
    [1000] = 25
}

CFG.CrewNextLeaveCooldown = DEV and 1000 or 5 * 60 * 1000

m:CFG(CFG)
