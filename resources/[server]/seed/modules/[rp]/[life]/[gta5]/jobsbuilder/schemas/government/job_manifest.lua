--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local govTerritories = Modules.Get('gov-territories')

local adminMod = Modules.Get('admin')

local function territoryOptions()
    local options = {}

    for i = 1, #govTerritories.GovTerritoryList do
        options[i] = { label = govTerritories.GovTerritoryLabels[i], value = govTerritories.GovTerritoryList[i] }
    end

    return options
end

m.Schema 'government'
:Label(i18n('government'))
:Description 'Gouvernement'
:AddonField { type = 'zone', name = 'DocumentCrafting', label = 'editor_label_document_forging', helpPrompt = { textLabel = 'craft_doc' } }
:AddonField { type = 'zone', name = 'DocumentCrafting2', label = 'editor_label_document_forging_2', helpPrompt = { textLabel = 'craft_doc' } }
:AddonField {
    type = 'list',
    name = 'Territory',
    label = 'territory',
    list = govTerritories.GovTerritoryLabels,
    listValues = govTerritories.GovTerritoryList
}
:Set('canConfiscate', true)
:Set('managementMenuOptions', { wash = false })
:Set('LockersPermissionsGroup', 'GOVERNMENT')
:Set('grades', {
    { label = i18n('secretary'), flags = E.SGFlags.NONE },
    { type = 'employee', label = i18n('government_grade_employee'), flags = E.SGFlags.NONE },
    { type = 'executive', label = i18n('government_grade_executive'), flags = E.SGFlags.NONE },
    { type = 'accountant', label = i18n('accountant'), flags = E.SGFlags.NONE },
    { type = 'minister', label = i18n('minister'), flags = E.SGFlags.NONE },
    { type = 'vicegovernor', label = i18n('government_grade_vice_governor'), flags = E.SGFlags.NONE },
    { label = i18n('governor'), flags = E.SGFlags.NONE }
})
:Set('Errors', {
    [0x1] = 'generic_error',
    [0x2] = 'not_enough_money',
    [0x3] = 'not_enough_space',
    [0x4] = 'wait_before_doing_action_again',
    [0x8] = 'no_access_functionality',
    [0x13] = 'img_link',
    [0x14] = 'police_alert_cooldown'
})
:Settings {
    icon = 'account_balance',
    description = 'editor_description_territory_email_addresses_and_id_card_dispensers',
    page = 'jobs.government',
    fields = {
        {
            name = 'GovTerritoriesMails',
            label = 'editor_label_territory_email_addresses',
            type = 'group',
            isArray = true,
            section = 'layouts.words.territories',
            fields = {
                { name = 'id', label = 'territory', type = 'number', options = territoryOptions() },
                { name = 'mail', label = 'email_address', type = 'string' },
            },
        },
        { name = 'EmergencyAlertDuration', label = 'editor_label_announcement_display_duration_ms', type = 'number', min = 0, section = 'editor_section_emergency_alert' },
        { name = 'EmergencyAlertTitleMaxChars', label = 'editor_label_maximum_announcement_title_length', type = 'number', min = 1, section = 'editor_section_emergency_alert' },
        { name = 'EmergencyAlertTextMaxChars', label = 'editor_label_maximum_announcement_length', type = 'number', min = 1, section = 'editor_section_emergency_alert' },
        { name = 'EmergencyAlertCooldown', label = 'editor_label_police_alert_cooldown_s', type = 'number', min = 0, section = 'editor_section_emergency_alert' },
        { name = 'EnableIdCardPed', label = 'editor_label_id_card_dispensers_enabled', type = 'boolean', section = 'layouts.words.id_card' },
        { name = 'IdCardPedPrice', label = 'editor_label_id_card_price', type = 'number', min = 0, section = 'layouts.words.id_card' },
        { name = 'NextIdCardCooldown', label = 'editor_label_delay_between_two_id_cards_ms', type = 'number', min = 0, section = 'layouts.words.id_card', serverOnly = true },
        { name = 'IdCardPhotoCoords', label = 'editor_label_photo_position', type = 'vector4', section = 'layouts.words.id_card' },
        {
            name = 'IdCardPeds',
            label = 'editor_label_dispenser_npcs',
            type = 'group',
            isArray = true,
            section = 'layouts.words.id_card',
            fields = {
                { name = 'coords', label = 'editor_label_position', type = 'vector4' },
                { name = 'model', label = 'editor_label_npc_model_2', type = 'pedModel' },
                { name = 'territory', label = 'territory', type = 'number', options = territoryOptions() },
            },
        },
        {
            name = 'IdCardPedBlip',
            label = 'editor_label_dispenser_blip',
            type = 'group',
            section = 'layouts.words.id_card',
            fields = {
                { name = 'sprite', label = 'icon', type = 'number', min = 0 },
                { name = 'name', label = 'editor_label_display_name', type = 'string' },
                { name = 'colour', label = 'layouts.words.color', type = 'number', min = 0 },
            },
        },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local mails = {}

        for i = 1, #(cfg.GovTerritoriesMails or {}) do
            local territory = cfg.GovTerritoriesMails[i]
            mails[i] = { id = territory.id, mail = territory.mail }
        end

        local peds = {}

        for i = 1, #(cfg.IdCardPeds or {}) do
            local pedCfg = cfg.IdCardPeds[i]
            local model = type(pedCfg.model) == 'string' and pedCfg.model or adminMod.GetPedNameFromHash(pedCfg.model)

            if not model then
                IO.Warn(('Government settings migration: unknown ped model %s in IdCardPeds, entry skipped'):format(tostring(pedCfg.model)))
            else
                peds[#peds + 1] = {
                    coords = pedCfg.coords,
                    model = model,
                    territory = pedCfg.territory,
                }
            end
        end

        return {
            GovTerritoriesMails = mails,
            EmergencyAlertDuration = cfg.EmergencyAlertDuration,
            EmergencyAlertTitleMaxChars = cfg.EmergencyAlertTitleMaxChars,
            EmergencyAlertTextMaxChars = cfg.EmergencyAlertTextMaxChars,
            EmergencyAlertCooldown = cfg.EmergencyAlertCooldown,
            EnableIdCardPed = cfg.EnableIdCardPed,
            IdCardPedPrice = cfg.IdCardPedPrice,
            NextIdCardCooldown = cfg.NextIdCardCooldown,
            IdCardPhotoCoords = cfg.IdCardPhotoCoords,
            IdCardPeds = peds,
            IdCardPedBlip = cfg.IdCardPedBlip,
            LockerMaxWeight = cfg.LockerMaxWeight or 300,
            LockerSlots = cfg.LockerSlots or 60,
        }
    end,
}