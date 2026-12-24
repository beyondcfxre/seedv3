--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.HeistCarrier = {
	ipl = {
		"hei_carrier",
		"hei_carrier_int1",
		"hei_carrier_int2",
		"hei_carrier_int3",
		"hei_carrier_int4",
		"hei_carrier_int5",
		"hei_carrier_int6",
		"hei_carrier_lodlights"
	},
	Enable = function(state) m.EnableIpl(m.HeistCarrier.ipl, state) end
}
