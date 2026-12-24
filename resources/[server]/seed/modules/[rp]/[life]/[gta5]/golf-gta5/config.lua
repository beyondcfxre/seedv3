--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.MaxAttempts = 8
CFG.DistanceFromHoleToWin = 2.5
CFG.RotateSpeed = 0.35

CFG.NpcModel = `a_m_y_golfer_01`
CFG.BallModel = `prop_golf_ball`
CFG.FlagModel = `prop_golfflag`
CFG.GolfClubWeapon = `weapon_golfclub`

CFG.MaxSimultaneousGames = 9

CFG.Errors = {
	[0x1] = i18n("generic_error"),
	[0x2] = i18n("already_in_game"),
	[0x3] = i18n("player_already_in_game"),
	[0x4] = "Le golf est fermé pendant la purge."
}

CFG.GolfingZones = {
	npcCoords = vec4(-1345.005, 58.528, 54.246, 275.468),

	circuits = {
		[1] = {
			ballCoords = vec3(-1370.93, 173.98, 57.01),
			holeCoords = vec3(-1114.121, 220.789, 63.78),
		},
		[2] = {
			ballCoords = vec3(-1107.26, 157.15, 62.04),
			holeCoords = vec3(-1322.07, 158.77, 56.69),
		},
		[3] = {
			ballCoords = vec3(-1312.97, 125.64, 56.39),
			holeCoords = vec3(-1237.419, 112.988, 56.086),
		},
		[4] = {
			ballCoords = vec3(-1218.56, 107.48, 57.04),
			holeCoords = vec3(-1096.541, 7.848, 49.63),
		},
		[5] = {
			ballCoords = vec3(-1098.15, 69.50, 53.09),
			holeCoords = vec3(-957.386, -90.412, 39.161),
		},
		[6] = {
			ballCoords = vec3(-987.70, -105.42, 39.59),
			holeCoords = vec3(-1103.516, -115.163, 40.444),
		},
		[7] = {
			ballCoords = vec3(-1117.793, -104.069, 40.8406),
			holeCoords = vec3(-1290.632, 2.754, 49.217),
		},
		[8] = {
			ballCoords = vec3(-1272.63, 38.40, 48.75),
			holeCoords = vec3(-1034.944, -83.144, 42.919),
		},
		[9] = {
			ballCoords = vec3(-1138.38123, 0.60467, 47.98225),
			holeCoords = vec3(-1294.775, 83.51, 53.804),
		},
	}
}

Modules.Get("golf-gta5"):CFG(CFG)
