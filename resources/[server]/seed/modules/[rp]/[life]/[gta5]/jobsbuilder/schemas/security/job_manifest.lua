--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local schema = m.Schema "security"
schema:Label(i18n("security"))
schema:Description "Société de sécurité"
schema:Set("LockersPermissionsGroup", "SECURITY")
schema:Set("cfg", {})
schema:Settings {
    icon = "security",
    page = "jobs.security",
    fields = {
        { name = "LockerMaxWeight", label = "editor_label_locker_max_weight", type = "number", min = 0, default = 300, section = "editor_section_lockers", serverOnly = true },
        { name = "LockerSlots", label = "editor_label_locker_slots", type = "number", min = 0, default = 60, section = "editor_section_lockers", serverOnly = true },
    },
}
schema:Set("grades", {
    { label = i18n("guard") },
    { label = i18n("security_grade_senior_agent") },
    { type = "chef", label = i18n("editor_label_supervisor") },
    { label = i18n("director") }
})
