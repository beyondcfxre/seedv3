--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('banners-gta5')

local CFG = {}

CFG.PrintedPaperItem = "printed_paper"
CFG.BannerPlacementDelay = 30 * 1000

CFG.DuiSize = {
    min = 0.001,
    max = 0.003,
    default = 0.002
}

CFG.MaxDistancePlacement = 5.0

CFG.DuiDisplayDistance = 100.0

CFG.BannerTTL = 60 * 60 * 24 * 3

CFG.ZoneLimit = {
    enabled = true,
    radius = 50.0,
    maxBanners = 10
}

m:CFG(CFG)
