--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local adminMod = Modules.Get('admin')

m.Schema 'laboratory'
:Label(i18nU('laboratory'))
:Description ''
:Set('LockersPermissionsGroup', 'COMPANY')
:Set('managementMenuOptions', { wash = false })
:Set('Errors', {
    [0x1] = "generic_error",
    [0x2] = "laboratory_item_not_owned",
    [0x3] = "laboratory_sequencer_in_use",
 })
:AddonField { type = 'zone', name = 'dnaSequencer', label = 'editor_label_dna_sequencer', markerType = -1, zoneScale = 5.0 }
:Settings {
    label = 'layouts.words.laboratory',
    icon = 'science',
    description = 'editor_description_synthesis_durations_and_dna_sequencer_models',
    page = 'jobs.laboratory',
    fields = {
        { name = 'SynthesisTime', label = 'editor_label_synthesis_duration_seconds', type = 'number', min = 1, section = 'editor_section_synthesis' },
        { name = 'SequencerReserveTime', label = 'editor_label_sequencer_reservation_duration_seconds', type = 'number', min = 5, section = 'editor_section_synthesis', serverOnly = true },
        { name = 'SeedsPerSynthesis', label = 'editor_label_seeds_per_synthesis', type = 'number', min = 1, max = 100, default = 1, section = 'editor_section_synthesis', serverOnly = true },
        { name = 'DnaSequencerModels', label = 'editor_label_dna_sequencer_models', type = 'objectModel', isArray = true, section = 'editor_section_sequencers' },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local models = {}

        for i, model in ipairs(cfg.DnaSequencerModels or {}) do
            models[i] = adminMod.GetObjectNameFromHash(model) or model
        end

        return {
            SynthesisTime = cfg.SynthesisTime,
            SequencerReserveTime = cfg.SequencerReserveTime,
            DnaSequencerModels = models,
        }
    end,
}
