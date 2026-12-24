--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('printer-gta5')

local CFG = {}

CFG.MaxPrintsAtOnce = 10

local IS_NINJA = MATCH_PROJECT('rp:ninja')

local ninjaProps = {
	"table_imprimante",
}

local defaultProps = {
	"prop_printer_01",
	"prop_printer_02",
	"v_res_printer"
}

CFG.PrinterModels = IS_NINJA and ninjaProps or defaultProps

CFG.ItemLabels = {
	["printer_paper"] = IS_NINJA and "Papier vide" or "Papier à imprimer",
	["printed_paper"] = "Papier imprimé",
}

CFG.RequiredItem = "printer_paper"
CFG.PrintedItem = "printed_paper"

m:CFG(CFG)
