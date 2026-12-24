--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}
SetSchemaCFG('journalist', CFG)

CFG.CamObjectModel = `prop_tv_cam_02`
CFG.MaxCamsPerJob = 9
CFG.MinCamFov = 30.0

CFG.NewsDuration = IS_PROJECT_ATTRIBUTE('wl') and 20 * 1000 or 15 * 1000
CFG.UiNewsDelay = 10 * 1000
CFG.NewsDelayPerJob = 10 * 1000
CFG.BigNewsDelayPerJob = 5 * 60 * 1000

CFG.AnnounceMaxChars = 150
CFG.AnnounceTitleMaxChars = 50

CFG.AnnounceMinGapSeconds = 10
CFG.ScheduleMaxPassages = 24
CFG.ScheduleMinIntervalSeconds = 60
CFG.ScheduleMissedToleranceSeconds = 2 * 60
CFG.ScheduleMaxDays = 7
CFG.ScheduleMinGapSeconds = 1 * 60
