--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rcore-activities')

m:OnStart(function()
    m.dartsCfgMenu = SEED.Classes.xMenu("darts_cfg_menu", i18n("rcore_darts_title"), i18n("rcore_darts_setup"))
end)

SEED.On('playerSpawned', function()
    TriggerEvent('seed:rcore-activities:playerSpawned')
end)