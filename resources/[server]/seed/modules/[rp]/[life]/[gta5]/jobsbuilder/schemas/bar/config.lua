--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}
SetSchemaCFG('bar', CFG)

if CHECK_SERVER(eServerType.HURRICANE) then
	CFG.RecipesCategories = {
		['ct_na'] = {
			label = i18n('cocktails_no_alcohol'),
			consumables = {
			}
		},
		['ct'] = {
			label = i18n('cocktails'),
			consumables = {
				cs_metreshooter = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_mojito = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_shooter = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_rhumcoca = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_rhumfruit = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_sex_and_the_beach = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_teqpaf = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_tequila = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_vodkafruit = {
					ingredients = {
						food_crate = 1
					}
				},
				cs_vodkaredbull = {
					ingredients = {
						food_crate = 1
					}
				}
			}
		},
		['nrg'] = {
			label = i18n('energy_drinks'),
			consumables = {

			}
		},
	}
else
	CFG.RecipesCategories = {
		['ct_na'] = {
			label = i18n('cocktails_no_alcohol'),
			consumables = {
			}
		},
		['ct'] = {
			label = i18n('cocktails'),
			consumables = {
				cs_metreshooter = {
					ingredients = {
						cs_vodka = 5,
						cs_jusfruit = 5,
						cs_liqueur = 5,
						recipe_ice = 1
					}
				},
				cs_mojito = {
					ingredients = {
						cs_rhum = 1,
						recipe_mint = 1,
						recipe_citron = 1,
						recipe_sugar = 1,
						recipe_ice = 1
					}
				},
				cs_shooter = {
					ingredients = {
						cs_vodka = 1,
						recipe_mint = 1
					}
				},
				cs_rhumcoca = {
					ingredients = {
						cs_rhum = 1,
						cs_ecola = 1,
						recipe_ice = 1
					}
				},
				cs_rhumfruit = {
					ingredients = {
						cs_rhum = 1,
						cs_jusfruit = 1,
						recipe_ice = 1
					}
				},
				cs_sex_and_the_beach = {
					ingredients = {
						cs_vodka = 1,
						cs_peach_schnapps = 1,
						cs_cranberry_juice = 1,
						cs_jusfruit = 1,
						recipe_ice = 1
					}
				},
				cs_teqpaf = {
					ingredients = {
						cs_tequila = 1,
						recipe_citron = 1,
						recipe_salt = 1
					}
				},
				cs_tequila = {
					ingredients = {
						recipe_agave = 1,
						recipe_citron = 1,
						recipe_ice = 1
					}
				},
				cs_vodkafruit = {
					ingredients = {
						cs_vodka = 1,
						cs_jusfruit = 1,
						recipe_ice = 1
					}
				},
				cs_vodkaredbull = {
					ingredients = {
						cs_vodka = 1,
						cs_redbull = 1,
						recipe_ice = 1
					}
				}
			}
		},
		['nrg'] = {
			label = i18n('energy_drinks'),
			consumables = {

			}
		},
	}
end

CFG.FRIDGE_MAX_WEIGHT = 200.0

CFG.triggerRadius = 1.0

CFG.dancerPromptDistance = 2.5

CFG.poles = {}

local addPole = function(pole)
    table.insert(CFG.poles, pole)
end

if HAS_ASSET('fiv3devs_vunicorn') then
    addPole(vec3(121.77, -1289.25, 29.26))
    addPole(vec3(116.66, -1292.19, 29.26))
    addPole(vec3(111.50, -1295.17, 29.26))
    addPole(vec3(127.195, -1294.079, 21.69))
    addPole(vec3(116.336, -1300.352, 21.69))
    addPole(vec3(109.549, -1288.595, 21.69))
    addPole(vec3(120.391, -1282.339, 21.69))
    addPole(vec3(114.499, -1277.792, 21.387))
    addPole(vec3(108.674, -1281.162, 21.387))
    addPole(vec3(128.152, -1301.439, 21.387))
    addPole(vec3(122.327, -1304.808, 21.387))
    addPole(vec3(106.7449, -1313.185, 29.84712))
    addPole(vec3(109.5838, -1311.546, 29.84712))
    addPole(vec3(112.2671, -1309.997, 29.84712))
end

if CHECK_SERVER(eServerType.HURRICANE) then
    addPole(vec3(121.78, -1289.24, 29.22))
    addPole(vec3(116.67, -1292.22, 29.22))
    addPole(vec3(111.49, -1295.16, 29.22))
    addPole(vec3(109.53, -1288.58, 21.68))
    addPole(vec3(120.37, -1282.33, 21.67))
    addPole(vec3(114.50, -1277.78, 21.39))
    addPole(vec3(108.64, -1281.15, 21.39))
    addPole(vec3(116.30, -1300.34, 21.70))
    addPole(vec3(122.28, -1304.77, 21.41))
    addPole(vec3(128.12, -1301.41, 21.39))
    addPole(vec3(127.16, -1294.06, 21.71))

    addPole(vec3(126.798, -652.169, 29.055))
    addPole(vec3(130.982, -641.037, 29.067))
end

if CHECK_SERVER_ID("hurricane") then
    addPole(vec3(-1366.70, -619.43, 30.58))

    addPole(vec3(781.30, -1649.29, 31.84))
    addPole(vec3(782.41, -1637.10, 31.82))

elseif CHECK_SERVER_ID("hurricane") then
    addPole(vec3(-254.303, 6273.244, 25.182))
    addPole(vec3(-271.341, 6283.197, 24.198))
    addPole(vec3(-262.405, 6288.056, 24.173))
    addPole(vec3(-266.392, 6292.035, 24.191))
end

CFG.dancers = {
    orderRange = 6.0,
    stageDanceMs = 60 * 1000,
    stageDancePrice = 2500,
    maxPrice = 1000000,
    danceDicts = {
        { dict = 'mini@strip_club@pole_dance@pole_dance1', clip = 'pd_dance_01' },
        { dict = 'mini@strip_club@pole_dance@pole_dance2', clip = 'pd_dance_02' },
        { dict = 'mini@strip_club@pole_dance@pole_dance3', clip = 'pd_dance_03' },
    },
    idleDict = 'mini@strip_club@idles@stripper',
    idleClips = { 'stripper_idle_01', 'stripper_idle_02', 'stripper_idle_03', 'stripper_idle_04', 'stripper_idle_06' },
    tipAmounts = { 500, 5000, 10000 },
    devTipAmounts = { 100000, 500000 },
    tipCooldownMs = 5000,
    tipsPerLevel = 10000,
    tipExtraSeconds = { [500] = 10, [5000] = 10, [10000] = true, [100000] = true, [500000] = true },
    maxRemainingMs = 60 * 1000,
    throwEmote = 'makeitrain',
    throwMs = 2800,
    throwRate = 0.7,
    throwBursts = 2,
    throwBurstMs = 700,
    levelUps = {
        {
            gesture = { dict = 'anim@mp_player_intcelebrationfemale@blow_kiss', clip = 'blow_kiss', ms = 5000 },
            halos = { ms = 2500 },
            confetti = 2,
            lights = { ms = 3000, spots = 1, colours = false, orbs = 0, strobe = false },
            sounds = {
                { name = 'Whoosh_1s_L_to_R', set = 'MP_LOBBY_SOUNDS', atMs = 0 },
                { name = 'Slow_Clap_Cel', set = 'MP_SNACKS_SOUNDSET', atMs = 600 },
            },
        },
        {
            gesture = { dict = 'anim@mp_player_intcelebrationfemale@raise_the_roof', clip = 'raise_the_roof', ms = 6700 },
            halos = { ms = 3000 },
            confetti = 4,
            co2 = 'start',
            lights = { ms = 4000, spots = 2, colours = true, orbs = 2, strobe = false },
            sounds = {
                { name = 'Whoosh_1s_L_to_R', set = 'MP_LOBBY_SOUNDS', atMs = 0 },
                { name = 'CROWD_CHEER_MASTER', bank = 'CROWD_CHEER', atMs = 300 },
                { name = 'shard', set = 'dlc_vw_hidden_collectible_sounds', bank = 'DLC_VINEWOOD/DLC_VW_HIDDEN_COLLECTIBLES', atMs = 500 },
            },
        },
        {
            gesture = { dict = 'anim@mp_player_intcelebrationfemale@blow_kiss', clip = 'blow_kiss', rate = 0.75, ms = 6700 },
            halos = { ms = 4000 },
            confetti = 6,
            djConfetti = true,
            co2 = 'end',
            lights = { ms = 5000, spots = 4, colours = true, orbs = 4, strobe = true },
            sounds = {
                { name = 'Whoosh_1s_L_to_R', set = 'MP_LOBBY_SOUNDS', atMs = 0 },
                { name = 'SHUTTER_FLASH', set = 'CAMERA_FLASH_SOUNDSET', bank = 'Distant_Camera_Flash', atMs = 300 },
                { name = 'SHUTTER_FLASH', set = 'CAMERA_FLASH_SOUNDSET', bank = 'Distant_Camera_Flash', atMs = 480 },
                { name = 'SHUTTER_FLASH', set = 'CAMERA_FLASH_SOUNDSET', bank = 'Distant_Camera_Flash', atMs = 620 },
                { name = 'SHUTTER_FLASH', set = 'CAMERA_FLASH_SOUNDSET', bank = 'Distant_Camera_Flash', atMs = 850 },
                { name = 'SHUTTER_FLASH', set = 'CAMERA_FLASH_SOUNDSET', bank = 'Distant_Camera_Flash', atMs = 1100 },
                { name = 'DLC_VW_WIN_CHIPS', set = 'dlc_vw_table_games_frontend_sounds', bank = 'DLC_VINEWOOD/CASINO_GENERAL', atMs = 400 },
                { name = 'CROWD_CHEER_MASTER', bank = 'CROWD_CHEER', atMs = 600 },
                { name = 'BOATS_PLANES_HELIS_BOOM', set = 'MP_LOBBY_SOUNDS', atEnd = true },
            },
        },
    },
    haloRig = {
        height = 4.0, side = 2.0, sweep = 3.0, passes = 1,
        distance = 9.0, brightness = 15.0, hardness = 0.0, angle = 9.0, falloff = 2.0,
    },
    confettiFx = { asset = 'scr_xs_celebration', name = 'scr_xs_confetti_burst', scale = 1.0, radius = 1.2, lifeMs = 6000 },
    soundRange = 30.0,
    soundBankMs = 10000,
    toplessLights = { spots = 3, colours = true, orbs = 3, orbHeight = 1.3, orbRadius = 0.8, orbIntensity = 8.0, strobe = false },
    lightRig = {
        fadeMs = 400,
        turnsPerSecond = 0.3,
        spotHeight = 3.5, spotRadius = 2.0, spotAimHeight = 1.2,
        spotDistance = 8.0, spotBrightness = 12.0, spotHardness = 0.0, spotAngle = 14.0, spotFalloff = 2.0,
        orbHeight = 1.0, orbRadius = 1.2, orbRange = 2.5, orbIntensity = 6.0,
        strobeHeight = 2.5, strobeRange = 6.0, strobeIntensity = 12.0, strobeHz = 10, strobeMs = 1500,
    },
    tops = {
        s_f_y_stripper_01 = { component = 3, dressed = 0, topless = 2 },
        s_f_y_stripper_02 = { component = 8, dressed = 0, topless = 1 },
    },
    privateTips = {
        amounts = { 500, 5000, 10000 },
        devAmounts = { 50000, 100000 },
        cooldownMs = 5000,
        extraSeconds = 10,
        changeEvery = 75000,
        gesture = { dict = 'anim@mp_player_intcelebrationfemale@blow_kiss', clip = 'blow_kiss', ms = 5000 },
        changeLights = { ms = 5000, spots = 2, colours = true, orbs = 2, strobe = false },
        toplessAt = 500000,
        toplessMs = 10 * 1000,
        afterToplessMs = 20 * 1000,
    },
}

CFG.privateDance = {
    price = 5000,
    seconds = 60,
    minSeconds = 10,
    maxSeconds = 600,
    dancerModel = 's_f_y_stripper_01',
    promptRadius = 2.0,
    orderRange = 6.0,
    floorProbeAbove = 1.0,
    floorProbeBelow = 2.0,
    landingMs = 2000,
    seatTurn = 90.0,
    dance = {
        { dict = 'mini@strip_club@private_dance@part1', clip = 'priv_dance_p1' },
        { dict = 'mini@strip_club@private_dance@part2', clip = 'priv_dance_p2' },
        { dict = 'mini@strip_club@private_dance@part3', clip = 'priv_dance_p3' },
    },
}

CFG.playerDancerTips = {
    bill = 100,
    rain = 1000,
    toss = {
        dict = 'anim@heists@narcotics@trash',
        clip = 'throw_b',
        prop = 'prop_anim_cash_note_b',
        releasePhase = 0.5,
    },
    range = 3.0,
    cooldownMs = 3000,
}
