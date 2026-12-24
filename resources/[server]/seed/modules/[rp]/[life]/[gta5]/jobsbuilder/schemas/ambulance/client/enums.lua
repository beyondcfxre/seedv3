--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('ambulance')

s.ONE_SECOND_IN_MS = 1000

s.CALL_OPTIONS = { i18nU("accept_call"), i18nU("decline") }
s.INDEX_TO_EVENT = { 'ambulance:takeCall', 'ambulance:rejectCall' }

s.TERRITORY_OPTIONS = { "Los Santos County", "Blaine County", "Cayo Perico", i18nU("no_territory") }

s.ALL_TERRITORIES = 4
