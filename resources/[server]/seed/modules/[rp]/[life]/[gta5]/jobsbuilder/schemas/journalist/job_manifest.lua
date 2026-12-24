--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local adminMod = Modules.Get('admin')

m.Schema 'journalist'
:Label(i18n('newspaper'))
:Description 'Métier de journaliste'
:Set('LockersPermissionsGroup', 'COMPANY')
:Set('managementMenuOptions', { announcements = true })
:Set('Errors', {
    [0x1] = 'generic_error',
    [0x2] = 'wait_before_sending_announcement',
    [0x3] = 'img_link',
    [0x4] = 'invalid_hour_format',
    [0x6] = 'journalist_schedule_start_in_past',
    [0x7] = 'journalist_schedule_invalid_window',
    [0x8] = 'journalist_schedule_not_found',
    [0x9] = 'journalist_schedule_big_interval'
})
:AddonField { type = 'zone', name = 'HelicopterSpawner', label = 'editor_label_helicopter_spawn_activation', markerType = -1 }
:AddonField { type = 'entity_spawn', name = 'HelicopterSpawn', label = 'editor_label_helicopter_spawn_2' }
:AddonField { type = 'zone', name = 'HelicopterDeleter', label = 'editor_label_helicopter_storage', helpText = 'store_vehicle_with_control', markerType = 1, markerScale = vec3(4.0, 4.0, 1.5), markerOnlyInVehicle = true }
:AddonField { type = 'list', name = 'HelicopterLivery', label = 'editor_label_helicopter_stickers', list = { 'Weazel News', 'CNT 6', 'SKY9 LQ', 'San News', 'Perico News' }, listValues = { 0, 1, 2, 3, 4} }
:Settings {
    icon = 'newspaper',
    description = 'editor_description_deployable_cameras_and_breaking_news_broadcasts',
    page = 'jobs.journalist',
    fields = {
        { name = 'CamObjectModel', label = 'editor_label_camera_model', help = 'editor_help_camera_model', type = 'objectModel', section = 'editor_section_cameras' },
        { name = 'MaxCamsPerJob', label = 'editor_label_maximum_cameras_per_business', help = 'editor_help_maximum_cameras_per_business', type = 'number', min = 1, section = 'editor_section_cameras' },
        { name = 'MinCamFov', label = 'editor_label_minimum_camera_fov', help = 'editor_help_minimum_camera_fov', type = 'number', min = 1, section = 'editor_section_cameras' },
        { name = 'AnnounceTitleMaxChars', label = 'editor_label_maximum_announcement_title_length', help = 'editor_help_maximum_announcement_title_length', type = 'number', min = 1, section = 'editor_section_breaking_news' },
        { name = 'AnnounceMaxChars', label = 'editor_label_maximum_announcement_length', help = 'editor_help_maximum_announcement_length', type = 'number', min = 1, section = 'editor_section_breaking_news' },
        { name = 'NewsDuration', label = 'editor_label_announcement_display_duration_ms', help = 'editor_help_announcement_display_duration_ms', type = 'number', min = 0, section = 'editor_section_breaking_news' },
        { name = 'UiNewsDelay', label = 'editor_label_delay_between_two_displayed_announcements_ms', help = 'editor_help_delay_between_two_displayed_announcements_ms', type = 'number', min = 0, section = 'editor_section_breaking_news' },
        { name = 'NewsDelayPerJob', label = 'editor_label_delay_between_two_announcements_of_a_business_ms', help = 'editor_help_delay_between_two_announcements_of_a_business_ms', type = 'number', min = 0, section = 'editor_section_breaking_news', serverOnly = true },
        { name = 'BigNewsDelayPerJob', label = 'editor_label_delay_between_two_big_announcements_of_a_business_ms', help = 'editor_help_delay_between_two_big_announcements_of_a_business_ms', type = 'number', min = 0, section = 'editor_section_breaking_news', serverOnly = true },
        { name = 'AnnounceMinGapSeconds', label = 'editor_label_minimum_delay_between_two_broadcast_announcements_s', help = 'editor_help_minimum_delay_between_two_broadcast_announcements_s', type = 'number', min = 0, section = 'editor_section_scheduled_announcements', serverOnly = true },
        { name = 'ScheduleMaxPassages', label = 'editor_label_maximum_passages_per_scheduled_announcement', help = 'editor_help_maximum_passages_per_scheduled_announcement', type = 'number', min = 1, section = 'editor_section_scheduled_announcements', serverOnly = true },
        { name = 'ScheduleMinIntervalSeconds', label = 'editor_label_minimum_interval_between_two_passages_s', help = 'editor_help_minimum_interval_between_two_passages_s', type = 'number', min = 1, section = 'editor_section_scheduled_announcements', serverOnly = true },
        { name = 'ScheduleMissedToleranceSeconds', label = 'editor_label_tolerance_for_passages_missed_during_a_restart_s', help = 'editor_help_tolerance_for_passages_missed_during_a_restart_s', type = 'number', min = 0, section = 'editor_section_scheduled_announcements', serverOnly = true },
        { name = 'ScheduleMaxDays', label = 'editor_label_scheduling_window_days', help = 'editor_help_scheduling_window_days', type = 'number', min = 1, default = 7, section = 'editor_section_scheduled_announcements', serverOnly = true },
        { name = 'ScheduleMinGapSeconds', label = 'editor_label_minimum_gap_between_two_scheduled_announcements_s', help = 'editor_help_minimum_gap_between_two_scheduled_announcements_s', type = 'number', min = 0, default = 60, section = 'editor_section_scheduled_announcements', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        return {
            CamObjectModel = adminMod.GetObjectNameFromHash(cfg.CamObjectModel) or cfg.CamObjectModel,
            MaxCamsPerJob = cfg.MaxCamsPerJob,
            MinCamFov = cfg.MinCamFov,
            AnnounceMaxChars = cfg.AnnounceMaxChars,
            AnnounceTitleMaxChars = cfg.AnnounceTitleMaxChars,
            NewsDuration = cfg.NewsDuration,
            UiNewsDelay = cfg.UiNewsDelay,
            NewsDelayPerJob = cfg.NewsDelayPerJob,
            BigNewsDelayPerJob = cfg.BigNewsDelayPerJob,
        }
    end,
}
