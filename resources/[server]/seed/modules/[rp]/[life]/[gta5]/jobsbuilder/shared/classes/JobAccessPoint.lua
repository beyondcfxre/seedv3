--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")

local worldEditorMod = Modules.Get("world-editor")

local JobAccessPoint = Class.Define("JobAccessPoint", { extends = worldEditorMod.WorldNode, manual = true })

function JobAccessPoint.GetEditorFields()
    return {
        {
            name = "coords",
            label = "editor_label_position",
            type = "vector3",
            spawnPosition = true,
        },
        {
            name = "societies",
            label = "editor_label_allowed_companies",
            help = "editor_help_job_access_point_companies",
            type = "society",
            isArray = true,
            optional = true,
        },
    }
end

function JobAccessPoint.GetEditorProperties()
    return {
        label = i18n("node_type_job_access_point_label"),
        icon = "meeting_room",
        description = i18n("node_type_job_access_point_description"),
        settingsLink = false
    }
end

m.JobAccessPoint = JobAccessPoint
worldEditorMod.RegisterNodeType("job-access-points", JobAccessPoint)
