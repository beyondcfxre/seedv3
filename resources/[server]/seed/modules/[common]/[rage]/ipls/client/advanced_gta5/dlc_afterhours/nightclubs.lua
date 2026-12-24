--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.AfterHoursNightclubs = {
	interiorId = 271617,

	Ipl = {
		Interior = {
			ipl = "ba_int_placement_ba_interior_0_dlc_int_01_ba_milo_",
			Load = function() m.EnableIpl(m.AfterHoursNightclubs.Ipl.Interior.ipl, true) end,
			Remove = function() m.EnableIpl(m.AfterHoursNightclubs.Ipl.Interior.ipl, false) end
		},
	},

	Interior = {
		Name = {
			galaxy = "Int01_ba_clubname_01", studio = "Int01_ba_clubname_02", omega = "Int01_ba_clubname_03",
			technologie = "Int01_ba_clubname_04", gefangnis = "Int01_ba_clubname_05", maisonette = "Int01_ba_clubname_06",
			tony = "Int01_ba_clubname_07", palace = "Int01_ba_clubname_08", paradise = "Int01_ba_clubname_09",
			Set = function(name, refresh)
				m.AfterHoursNightclubs.Interior.Name.Clear(false)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, name, true, refresh)
			end,
			Clear = function(refresh)
				for key, value in pairs(m.AfterHoursNightclubs.Interior.Name) do
					if type(value) == "string" then
						m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
					end
				end
			end
		},
		Style = {
			trad = "Int01_ba_Style01", edgy = "Int01_ba_Style02", glam = "Int01_ba_Style03",
			Set = function(style, refresh)
				m.AfterHoursNightclubs.Interior.Style.Clear(false)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, style, true, refresh)
			end,
			Clear = function(refresh)
				for key, value in pairs(m.AfterHoursNightclubs.Interior.Style) do
					if type(value) == "string" then
						m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
					end
				end
			end
		},
		Podium = {
			none = "", trad = "Int01_ba_style01_podium", edgy = "Int01_ba_style02_podium", glam = "Int01_ba_style03_podium",
			Set = function(podium, refresh)
				m.AfterHoursNightclubs.Interior.Podium.Clear(false)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, podium, true, refresh)
			end,
			Clear = function(refresh)
				for key, value in pairs(m.AfterHoursNightclubs.Interior.Podium) do
					if type(value) == "string" then
						m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
					end
				end
			end
		},
		Speakers = {
			none = "", basic = "Int01_ba_equipment_setup", upgrade = {"Int01_ba_equipment_setup", "Int01_ba_equipment_upgrade"},
			Set = function(speakers, refresh)
				m.AfterHoursNightclubs.Interior.Speakers.Clear(false)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, speakers, true, refresh)
			end,
			Clear = function(refresh)
				for key, value in pairs(m.AfterHoursNightclubs.Interior.Speakers) do
					if type(value) == "string" then
						m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
					end
				end
			end
		},
		Security = {
			off = "", on = "Int01_ba_security_upgrade",
			Set = function(security, refresh)
				m.AfterHoursNightclubs.Interior.Security.Clear(false)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, security, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, m.AfterHoursNightclubs.Interior.Security.on, false, refresh)
			end
		},
		Turntables = {
			none = "", style01 = "Int01_ba_dj01", style02 = "Int01_ba_dj02", style03 = "Int01_ba_dj03", style04 = "Int01_ba_dj04",
			Set = function(turntables, refresh)
				m.AfterHoursNightclubs.Interior.Turntables.Clear(false)
				if turntables ~= "" then
					m.SetIplPropState(m.AfterHoursNightclubs.interiorId, turntables, true, refresh)
				else
					if refresh then RefreshInterior(m.AfterHoursNightclubs.interiorId) end
				end
			end,
			Clear = function(refresh)
				for key, value in pairs(m.AfterHoursNightclubs.Interior.Turntables) do
					if type(value) == "string" then
						m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
					end
				end
			end
		},
		Lights = {
			Droplets = {
				yellow = "DJ_01_Lights_01", green = "DJ_02_Lights_01", white = "DJ_03_Lights_01", purple = "DJ_04_Lights_01",
				Set = function(light, refresh)
					m.AfterHoursNightclubs.Interior.Lights.Droplets.Clear(false)
					m.SetIplPropState(m.AfterHoursNightclubs.interiorId, light, true, refresh)
				end,
				Clear = function(refresh)
					for key, value in pairs(m.AfterHoursNightclubs.Interior.Lights.Droplets) do
						if type(value) == "string" then
							m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
						end
					end
				end
			},
			Neons = {
				yellow = "DJ_01_Lights_02", white = "DJ_02_Lights_02", purple = "DJ_03_Lights_02", cyan = "DJ_04_Lights_02",
				Set = function(light, refresh)
					m.AfterHoursNightclubs.Interior.Lights.Neons.Clear(false)
					m.SetIplPropState(m.AfterHoursNightclubs.interiorId, light, true, refresh)
				end,
				Clear = function(refresh)
					for key, value in pairs(m.AfterHoursNightclubs.Interior.Lights.Neons) do
						if type(value) == "string" then
							m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
						end
					end
				end
			},
			Bands = {
				yellow = "DJ_01_Lights_03", green = "DJ_02_Lights_03", white = "DJ_03_Lights_03", cyan = "DJ_04_Lights_03",
				Set = function(light, refresh)
					m.AfterHoursNightclubs.Interior.Lights.Bands.Clear(false)
					m.SetIplPropState(m.AfterHoursNightclubs.interiorId, light, true, refresh)
				end,
				Clear = function(refresh)
					for key, value in pairs(m.AfterHoursNightclubs.Interior.Lights.Bands) do
						if type(value) == "string" then
							m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
						end
					end
				end
			},
			Lasers = {
				yellow = "DJ_01_Lights_04", green = "DJ_02_Lights_04", white = "DJ_03_Lights_04", purple = "DJ_04_Lights_04",
				Set = function(light, refresh)
					m.AfterHoursNightclubs.Interior.Lights.Lasers.Clear(false)
					m.SetIplPropState(m.AfterHoursNightclubs.interiorId, light, true, refresh)
				end,
				Clear = function(refresh)
					for key, value in pairs(m.AfterHoursNightclubs.Interior.Lights.Lasers) do
						if type(value) == "string" then
							m.SetIplPropState(m.AfterHoursNightclubs.interiorId, value, false, refresh)
						end
					end
				end
			},
			Clear = function()
				m.AfterHoursNightclubs.Interior.Lights.Droplets.Clear()
				m.AfterHoursNightclubs.Interior.Lights.Neons.Clear()
				m.AfterHoursNightclubs.Interior.Lights.Bands.Clear()
				m.AfterHoursNightclubs.Interior.Lights.Lasers.Clear()
			end
		},
		Bar = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, "Int01_ba_bar_content", state, refresh)
			end
		},
		Booze = {
			A = "Int01_ba_booze_01", B = "Int01_ba_booze_02", C = "Int01_ba_booze_03",
			Enable = function(booze, state, refresh)
				if type(booze) == 'table' then
					for key, value in pairs(booze) do
						if type(value) == "string" then
							m.SetIplPropState(m.AfterHoursNightclubs.interiorId, booze, state, refresh)
						end
					end
				else
					m.SetIplPropState(m.AfterHoursNightclubs.interiorId, booze, state, refresh)
				end
			end
		},
		Trophy = {
			Color = {bronze = 0, silver = 1, gold = 2},
			number1 = "Int01_ba_trophy01",
			battler = "Int01_ba_trophy02",
			dancer = "Int01_ba_trophy03",
			Enable = function(trophy, state, color, refresh)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, trophy, state, refresh)
				SetInteriorPropColor(m.AfterHoursNightclubs.interiorId, trophy, color)
			end
		},
		DryIce = {
			scale = 5.0,
			Emitters = {
				{pos = {x = -1602.932, y = -3019.1, z = -79.99}, rot = {x = 0.0, y = -10.0, z = 66.0}},
				{pos = {x = -1593.238, y = -3017.05, z = -79.99}, rot = {x = 0.0, y = -10.0, z = 110.0}},
				{pos = {x = -1597.134, y = -3008.2, z = -79.99}, rot = {x = 0.0, y = -10.0, z = -122.53}},
				{pos = {x = -1589.966, y = -3008.518, z = -79.99}, rot = {x = 0.0, y = -10.0, z = -166.97}}
			},
			Enable = function(state)
				if state then
					RequestNamedPtfxAsset("scr_ba_club")
					while not HasNamedPtfxAssetLoaded("scr_ba_club") do
						Wait(0)
					end
					for key, emitter in pairs(m.AfterHoursNightclubs.Interior.DryIce.Emitters) do
						UseParticleFxAsset("scr_ba_club")
						StartParticleFxLoopedAtCoord("scr_ba_club_smoke_machine", emitter.pos.x, emitter.pos.y, emitter.pos.z, emitter.rot.x, emitter.rot.y, emitter.rot.z, m.AfterHoursNightclubs.Interior.DryIce.scale, false, false, false, true)
					end
				else
					local radius = 1.0
					for key, emitter in pairs(m.AfterHoursNightclubs.Interior.DryIce.Emitters) do
						RemoveParticleFxInRange(emitter.pos.x, emitter.pos.y, emitter.pos.z, radius)
					end
				end
			end,
		},
		Details = {
			clutter = "Int01_ba_Clutter",
			worklamps = "Int01_ba_Worklamps",
			truck = "Int01_ba_deliverytruck",
			dryIce = "Int01_ba_dry_ice",
			lightRigsOff = "light_rigs_off",
			roofLightsOff = "Int01_ba_lightgrid_01",
			floorTradLights = "Int01_ba_trad_lights",
			chest = "Int01_ba_trophy04",
			vaultAmmunations = "Int01_ba_trophy05",
			vaultMeth = "Int01_ba_trophy07",
			vaultFakeID = "Int01_ba_trophy08",
			vaultWeed = "Int01_ba_trophy09",
			vaultCoke = "Int01_ba_trophy10",
			vaultCash = "Int01_ba_trophy11",
			Enable = function(details, state, refresh)
				m.SetIplPropState(m.AfterHoursNightclubs.interiorId, details, state, refresh)
			end
		}
	},

	Mesa = {
		id = 0,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Mesa.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Mesa.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Mesa.id)
			end
		}
	},

	MissionRow = {
		id = 1,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.MissionRow.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.MissionRow.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.MissionRow.id)
			end
		}
	},

	Strawberry = {
		id = 2,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Strawberry.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Strawberry.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Strawberry.id)
			end
		}
	},

	VinewoodWest = {
		id = 3,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.VinewoodWest.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.VinewoodWest.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.VinewoodWest.id)
			end
		}
	},

	Cypress = {
		id = 4,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Cypress.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Cypress.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Cypress.id)
			end
		}
	},

	DelPerro = {
		id = 5,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.DelPerro.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.DelPerro.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.DelPerro.id)
			end
		}
	},

	Airport = {
		id = 6,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Airport.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Airport.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Airport.id)
			end
		}
	},

	Elysian = {
		id = 7,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Elysian.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Elysian.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Elysian.id)
			end
		}
	},

	Vinewood = {
		id = 8,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Vinewood.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Vinewood.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Vinewood.id)
			end
		}
	},

	Vespucci = {
		id = 9,
		Barrier = {
			Enable = function(state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Barrier.Enable(m.AfterHoursNightclubs.Vespucci.id, state)
			end
		},
		Posters = {
			Enable = function(poster, state)
				if state == nil then state = true end
				m.AfterHoursNightclubs.Posters.Enable(m.AfterHoursNightclubs.Vespucci.id, poster, state)
			end,
			Clear = function()
				m.AfterHoursNightclubs.Posters.Clear(m.AfterHoursNightclubs.Vespucci.id)
			end
		}
	},

	Barrier = {
		barrier = "ba_barriers_caseX",
		Enable = function(clubId, state)
			local value = m.AfterHoursNightclubs.Barrier.barrier:gsub("caseX", "case" .. tostring(clubId))
			m.EnableIpl(value, state)
		end
	},
	Posters = {
		forSale = "ba_caseX_forsale",
		dixon = "ba_caseX_dixon",
		madonna = "ba_caseX_madonna",
		solomun = "ba_caseX_solomun",
		taleOfUs = "ba_caseX_taleofus",

		Enable = function(clubId, poster, state)
			if type(poster) == 'table' then
				for key, value in pairs(poster) do
					if type(value) == "string" then
						value = value:gsub("caseX", "case" .. tostring(clubId))
						m.EnableIpl(value, state)
					end
				end
			else
				poster = poster:gsub("caseX", "case" .. tostring(clubId))
				m.EnableIpl(poster, state)
			end
		end,
		Clear = function(clubId)
			for key, value in pairs(m.AfterHoursNightclubs.Posters) do
				if type(value) == "string" then
					value = value:gsub("caseX", "case" .. tostring(clubId))
					m.EnableIpl(value, false)
				end
			end
		end
	},

	LoadDefault = function()
		m.AfterHoursNightclubs.Ipl.Interior.Load()

		m.AfterHoursNightclubs.Interior.Name.Set(m.AfterHoursNightclubs.Interior.Name.galaxy)
		m.AfterHoursNightclubs.Interior.Style.Set(m.AfterHoursNightclubs.Interior.Style.edgy)

		m.AfterHoursNightclubs.Interior.Podium.Set(m.AfterHoursNightclubs.Interior.Podium.edgy)
		m.AfterHoursNightclubs.Interior.Speakers.Set(m.AfterHoursNightclubs.Interior.Speakers.upgrade)

		m.AfterHoursNightclubs.Interior.Security.Set(m.AfterHoursNightclubs.Interior.Security.on)

		m.AfterHoursNightclubs.Interior.Turntables.Set(m.AfterHoursNightclubs.Interior.Turntables.style01)
		m.AfterHoursNightclubs.Interior.Lights.Bands.Set(m.AfterHoursNightclubs.Interior.Lights.Bands.cyan)

		m.AfterHoursNightclubs.Interior.Bar.Enable(true)

		m.AfterHoursNightclubs.Interior.Booze.Enable(m.AfterHoursNightclubs.Interior.Booze, true)

		m.AfterHoursNightclubs.Interior.Trophy.Enable(m.AfterHoursNightclubs.Interior.Trophy.number1, true, m.AfterHoursNightclubs.Interior.Trophy.Color.gold)

		RefreshInterior(m.AfterHoursNightclubs.interiorId)


		m.AfterHoursNightclubs.Mesa.Barrier.Enable(true)
		m.AfterHoursNightclubs.Mesa.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Mesa.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.MissionRow.Barrier.Enable(true)
		m.AfterHoursNightclubs.MissionRow.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.MissionRow.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.Strawberry.Barrier.Enable(true)
		m.AfterHoursNightclubs.Strawberry.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Strawberry.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.VinewoodWest.Barrier.Enable(true)
		m.AfterHoursNightclubs.VinewoodWest.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.VinewoodWest.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.Cypress.Barrier.Enable(true)
		m.AfterHoursNightclubs.Cypress.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Cypress.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.DelPerro.Barrier.Enable(true)
		m.AfterHoursNightclubs.DelPerro.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.DelPerro.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.Airport.Barrier.Enable(true)
		m.AfterHoursNightclubs.Airport.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Airport.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.Elysian.Barrier.Enable(true)
		m.AfterHoursNightclubs.Elysian.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Elysian.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.Vinewood.Barrier.Enable(true)
		m.AfterHoursNightclubs.Vinewood.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Vinewood.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)

		m.AfterHoursNightclubs.Vespucci.Barrier.Enable(true)
		m.AfterHoursNightclubs.Vespucci.Posters.Enable(m.AfterHoursNightclubs.Posters, true)
		m.AfterHoursNightclubs.Vespucci.Posters.Enable(m.AfterHoursNightclubs.Posters.forSale, false)
	end
}
