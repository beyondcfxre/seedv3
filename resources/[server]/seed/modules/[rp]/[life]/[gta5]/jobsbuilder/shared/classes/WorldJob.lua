--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local WorldJob = Class.Define('WorldJob', { extends = worldEditorMod.WorldNode, manual = true })

WorldJob.RetypeFamily = 'job'

function WorldJob.GetEditorFields()
    return {
        {
            name = 'societyId',
            label = 'company',
            type = 'job',
        },
        {
            name = 'blip',
            label = 'blip',
            type = 'node',
            nodeType = 'blips',
            optional = true,
        },
        {
            name = 'description',
            label = 'editor_label_description_blip_info',
            type = 'string',
            optional = true,
        },
        {
            name = 'image',
            label = 'editor_label_image_blip_info',
            type = 'string',
            optional = true,
        },
        {
            name = 'canWash',
            label = 'layouts.words.money_laundering',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'hideFromServices',
            label = 'editor_label_job_hide_from_services',
            help = 'editor_help_job_hide_from_services',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'hideFromJobCenter',
            label = 'editor_label_job_hide_from_job_center',
            help = 'editor_help_job_hide_from_job_center',
            type = 'boolean',
            optional = true,
        },
        {
            name = "stocks",
            label = "editor_label_stocks",
            help = "editor_help_job_stocks",
            type = "node",
            nodeType = "job-access-points",
            isArray = true,
            optional = true,
        },
        {
            name = "cloakrooms",
            label = "editor_label_locker_rooms",
            help = "editor_help_job_locker_rooms",
            type = "node",
            nodeType = "job-access-points",
            isArray = true,
            optional = true,
        },
        {
            name = 'lockerPoints',
            label = 'editor_label_locker_points',
            help = 'editor_help_locker_points',
            type = 'vector3',
            isArray = true,
            optional = true,
        },
        {
            name = 'ratingZone',
            label = 'editor_label_scoring_zone',
            type = 'node',
            nodeType = 'objects',
            optional = true,
        }
    }
end

function WorldJob.GetEditorProperties()
    return {
        label = i18n('company'),
        icon = 'work',
        description = i18n('node_type_basic_description')
    }
end

function WorldJob.MergeFields(fields)
    local merged = {}

    for _, field in ipairs(WorldJob.GetEditorFields()) do
        merged[#merged + 1] = field
    end

    for _, field in ipairs(fields or {}) do
        merged[#merged + 1] = field
    end

    return merged
end

m.WorldJob = WorldJob
