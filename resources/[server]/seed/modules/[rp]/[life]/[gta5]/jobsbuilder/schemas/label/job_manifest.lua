--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

m.Schema 'label'
:Label(i18n('record_label'))
:Description 'Maison de disques : publie des musiques sur le téléphone'
:Set('LockersPermissionsGroup', 'LABEL')
:Settings {
    icon = 'library_music',
    description = 'editor_description_cost_charged_to_a_label_to_publish_a_song_on_the_phone',
    page = 'jobs.label',
    fields = {
        {
            name = 'PublishCost',
            label = 'editor_label_cost_of_a_publication',
            type = 'number',
            min = 0,
            section = 'editor_section_publication',
            help = 'editor_help_amount_taken_from_the_company_account_for_each',
            serverOnly = true,
        },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        return { PublishCost = cfg.PublishCost }
    end,
}
