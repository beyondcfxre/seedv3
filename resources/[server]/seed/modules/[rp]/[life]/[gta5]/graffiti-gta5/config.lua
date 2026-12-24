--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('graffiti-gta5')

local CFG = {}

CFG.MaxCrewTags = 80
CFG.PublishCooldown = 30 * 1000
CFG.MaxLiveGraffitisPerCrew = 30
CFG.MaxInfluencingGraffitisPerTerritory = 10
CFG.TagInfluencePoints = 10

CFG.GraffitiPlacementDelay = 30 * 1000
CFG.GraffitiTTL = 60 * 60 * 24 * 3

CFG.MaxDistancePlacement = 5.0
CFG.MaxDistanceRemoval = 4.0

CFG.ZoneLimit = {
    enabled = true,
    radius = 50.0,
    maxGraffitis = 10
}

CFG.Overlap = {
    enabled = true,
    margin = 0.1,
}

m:CFG(CFG)
