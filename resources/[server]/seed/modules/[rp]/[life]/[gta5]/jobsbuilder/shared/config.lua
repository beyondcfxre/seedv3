--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

PaycheckInterval = not DEV and 30 * 60 * 1000 or 5 * 60 * 1000
UnemployedSalary = CHECK_SERVER_ID("unity_london_wl") and 500 or 500

if CHECK_SERVER(eServerType.HURRICANE) then
    RanksSalaries = {
        ['vip'] = 1500,
        ['vip+'] = 1750,
        ['mvp'] = 2500,
        ['elite'] = 3000,
        ['prestige'] = 3750
    }
else
    RanksSalaries = {
        ['vip'] = 3000,
        ['vip+'] = 3500,
        ['mvp'] = 5000,
        ['elite'] = 6000,
        ['prestige'] = 7500
    }
end

MinWashAmount = 50000
TimeToWashSeconds = 24 * 60 * 60
if DEV then
    TimeToWashSeconds = 30
end

OpenSocietyRetryDelay = 10 * 1000

Announcements = IS_PROJECT_ATTRIBUTE('wl') and not MATCH_PROJECT('rp:ninja')
AnnouncementsNoPermissionNeeded = CHECK_SERVER_ID("hurricane")
AnnouncementsDelayPerJob = 1 * 60 * 1000
AnnouncementsMaxChars = 80

MarkerInfo = {
    scale = vec3(2.0, 2.0, 1.5),
    colour = {r = 50, g = 50, b = 204, a = 100}
}

JobChestMaxWeight = 1000
JobChestSlots = 100

MaxBillPresets = 20
MaxBillPresetPrice = 999999999
MaxBillPresetLabelLength = 64

InterimSchemas = { 'restaurant', 'delivery', 'basic' }
