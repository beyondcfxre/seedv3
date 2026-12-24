--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.NorthYankton = {
	ipl = {
		"prologue01",
		"prologue01c",
		"prologue01d",
		"prologue01e",
		"prologue01f",
		"prologue01g",
		"prologue01h",
		"prologue01i",
		"prologue01j",
		"prologue01k",
		"prologue01z",
		"prologue02",
		"prologue03",
		"prologue03b",
		"prologue04",
		"prologue04b",
		"prologue05",
		"prologue05b",
		"prologue06",
		"prologue06b",
		"prologue06_int",
		"prologuerd",
		"prologuerdb",
		"prologue_DistantLights",
		"prologue_LODLights",
		"prologue_m2_door"
	},
	Enable = function(state) m.EnableIpl(m.NorthYankton.ipl, state) end
}
