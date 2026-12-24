--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.BikerWeedFarm = {
	interiorId = 247297,
	Ipl = {
		Interior = {
			ipl = "bkr_biker_interior_placement_interior_3_biker_dlc_int_ware02_milo",
			Load = function() m.EnableIpl(m.BikerWeedFarm.Ipl.Interior.ipl, true) end,
			Remove = function() m.EnableIpl(m.BikerWeedFarm.Ipl.Interior.ipl, false) end
		},
	},
	Style = {
		basic = "weed_standard_equip", upgrade = "weed_upgrade_equip",
		Set = function(style, refresh)
			m.BikerWeedFarm.Style.Clear(false)
			m.SetIplPropState(m.BikerWeedFarm.interiorId, style, true, refresh)
		end,
		Clear = function(refresh)
			m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Style.basic, m.BikerWeedFarm.Style.upgrade}, false, refresh)
		end
	},
	Security = {
		basic = "weed_low_security", upgrade = "weed_security_upgrade",
		Set = function(security, refresh)
			m.BikerWeedFarm.Security.Clear(false)
			m.SetIplPropState(m.BikerWeedFarm.interiorId, security, true, refresh)
		end,
		Clear = function(refresh)
			m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Security.basic, m.BikerWeedFarm.Security.upgrade}, false, refresh)
		end
	},
	Plant1 = {
		Stage = {
			small = "weed_growtha_stage1", medium = "weed_growtha_stage2", full = "weed_growtha_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant1.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant1.Stage.small, m.BikerWeedFarm.Plant1.Stage.medium, m.BikerWeedFarm.Plant1.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growtha_stage23_standard", upgrade = "light_growtha_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant1.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant1.Light.basic, m.BikerWeedFarm.Plant1.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hosea", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant1.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant1.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant1.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant1.Stage.Clear()
			m.BikerWeedFarm.Plant1.Light.Clear()
			m.BikerWeedFarm.Plant1.Hose.Enable(false, true)
		end
	},
	Plant2 = {
		Stage = {
			small = "weed_growthb_stage1", medium = "weed_growthb_stage2", full = "weed_growthb_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant2.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant2.Stage.small, m.BikerWeedFarm.Plant2.Stage.medium, m.BikerWeedFarm.Plant2.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthb_stage23_standard", upgrade = "light_growthb_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant2.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant2.Light.basic, m.BikerWeedFarm.Plant2.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hoseb", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant2.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant2.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant2.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant2.Stage.Clear()
			m.BikerWeedFarm.Plant2.Light.Clear()
			m.BikerWeedFarm.Plant2.Hose.Enable(false, true)
		end
	},
	Plant3 = {
		Stage = {
			small = "weed_growthc_stage1", medium = "weed_growthc_stage2", full = "weed_growthc_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant3.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant3.Stage.small, m.BikerWeedFarm.Plant3.Stage.medium, m.BikerWeedFarm.Plant3.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthc_stage23_standard", upgrade = "light_growthc_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant3.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant3.Light.basic, m.BikerWeedFarm.Plant3.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hosec", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant3.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant3.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant3.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant3.Stage.Clear()
			m.BikerWeedFarm.Plant3.Light.Clear()
			m.BikerWeedFarm.Plant3.Hose.Enable(false, true)
		end
	},
	Plant4 = {
		Stage = {
			small = "weed_growthd_stage1", medium = "weed_growthd_stage2", full = "weed_growthd_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant4.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant4.Stage.small, m.BikerWeedFarm.Plant4.Stage.medium, m.BikerWeedFarm.Plant4.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthd_stage23_standard", upgrade = "light_growthd_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant4.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant4.Light.basic, m.BikerWeedFarm.Plant4.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hosed", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant4.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant4.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant4.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant4.Stage.Clear()
			m.BikerWeedFarm.Plant4.Light.Clear()
			m.BikerWeedFarm.Plant4.Hose.Enable(false, true)
		end
	},
	Plant5 = {
		Stage = {
			small = "weed_growthe_stage1", medium = "weed_growthe_stage2", full = "weed_growthe_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant5.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant5.Stage.small, m.BikerWeedFarm.Plant5.Stage.medium, m.BikerWeedFarm.Plant5.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthe_stage23_standard", upgrade = "light_growthe_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant5.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant5.Light.basic, m.BikerWeedFarm.Plant5.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hosee", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant5.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant5.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant5.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant5.Stage.Clear()
			m.BikerWeedFarm.Plant5.Light.Clear()
			m.BikerWeedFarm.Plant5.Hose.Enable(false, true)
		end
	},
	Plant6 = {
		Stage = {
			small = "weed_growthf_stage1", medium = "weed_growthf_stage2", full = "weed_growthf_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant6.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant6.Stage.small, m.BikerWeedFarm.Plant6.Stage.medium, m.BikerWeedFarm.Plant6.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthf_stage23_standard", upgrade = "light_growthf_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant6.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant6.Light.basic, m.BikerWeedFarm.Plant6.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hosef", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant6.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant6.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant6.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant6.Stage.Clear()
			m.BikerWeedFarm.Plant6.Light.Clear()
			m.BikerWeedFarm.Plant6.Hose.Enable(false, true)
		end
	},
	Plant7 = {
		Stage = {
			small = "weed_growthg_stage1", medium = "weed_growthg_stage2", full = "weed_growthg_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant7.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant7.Stage.small, m.BikerWeedFarm.Plant7.Stage.medium, m.BikerWeedFarm.Plant7.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthg_stage23_standard", upgrade = "light_growthg_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant7.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant7.Light.basic, m.BikerWeedFarm.Plant7.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hoseg", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant7.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant7.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant7.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant7.Stage.Clear()
			m.BikerWeedFarm.Plant7.Light.Clear()
			m.BikerWeedFarm.Plant7.Hose.Enable(false, true)
		end
	},
	Plant8 = {
		Stage = {
			small = "weed_growthh_stage1", medium = "weed_growthh_stage2", full = "weed_growthh_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant8.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant8.Stage.small, m.BikerWeedFarm.Plant8.Stage.medium, m.BikerWeedFarm.Plant8.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthh_stage23_standard", upgrade = "light_growthh_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant8.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant8.Light.basic, m.BikerWeedFarm.Plant8.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hoseh", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant8.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant8.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant8.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant8.Stage.Clear()
			m.BikerWeedFarm.Plant8.Light.Clear()
			m.BikerWeedFarm.Plant8.Hose.Enable(false, true)
		end
	},
	Plant9 = {
		Stage = {
			small = "weed_growthi_stage1", medium = "weed_growthi_stage2", full = "weed_growthi_stage3",
			Set = function(stage, refresh)
				m.BikerWeedFarm.Plant9.Stage.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, stage, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant9.Stage.small, m.BikerWeedFarm.Plant9.Stage.medium, m.BikerWeedFarm.Plant9.Stage.full}, false, refresh)
			end
		},
		Light = {
			basic = "light_growthi_stage23_standard", upgrade = "light_growthi_stage23_upgrade",
			Set = function(light, refresh)
				m.BikerWeedFarm.Plant9.Light.Clear(false)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, light, true, refresh)
			end,
			Clear = function(refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, {m.BikerWeedFarm.Plant9.Light.basic, m.BikerWeedFarm.Plant9.Light.upgrade}, false, refresh)
			end
		},
		Hose = {
			Enable = function(state, refresh)
				m.SetIplPropState(m.BikerWeedFarm.interiorId, "weed_hosei", state, refresh)
			end
		},
		Set = function(stage, upgrade, refresh)
			m.BikerWeedFarm.Plant9.Stage.Set(stage, false)
			m.BikerWeedFarm.Plant9.Light.Set(upgrade, false)
			m.BikerWeedFarm.Plant9.Hose.Enable(true, true)
		end,
		Clear = function(refresh)
			m.BikerWeedFarm.Plant9.Stage.Clear()
			m.BikerWeedFarm.Plant9.Light.Clear()
			m.BikerWeedFarm.Plant9.Hose.Enable(false, true)
		end
	},
	Details = {
		production = "weed_production",
		fans = "weed_set_up",
		drying = "weed_drying",
		chairs = "weed_chairs",
		Enable = function(details, state, refresh)
			m.SetIplPropState(m.BikerWeedFarm.interiorId, details, state, refresh)
		end
	},

	LoadDefault = function()
		m.BikerWeedFarm.Ipl.Interior.Load()
		m.BikerWeedFarm.Style.Set(m.BikerWeedFarm.Style.upgrade)
		m.BikerWeedFarm.Security.Set(m.BikerWeedFarm.Security.basic)
		m.BikerWeedFarm.Details.Enable(m.BikerWeedFarm.Details.drying, false)
		m.BikerWeedFarm.Details.Enable(m.BikerWeedFarm.Details.chairs, false)
		m.BikerWeedFarm.Details.Enable(m.BikerWeedFarm.Details.production, false)

		m.BikerWeedFarm.Details.Enable({m.BikerWeedFarm.Details.production, m.BikerWeedFarm.Details.chairs, m.BikerWeedFarm.Details.drying}, true)


		m.BikerWeedFarm.Plant1.Stage.Clear(false)
		m.BikerWeedFarm.Plant2.Stage.Clear(false)
		m.BikerWeedFarm.Plant3.Stage.Clear(false)
		m.BikerWeedFarm.Plant4.Stage.Clear(false)
		m.BikerWeedFarm.Plant5.Stage.Clear(false)
		m.BikerWeedFarm.Plant6.Stage.Clear(false)
		m.BikerWeedFarm.Plant7.Stage.Clear(false)
		m.BikerWeedFarm.Plant8.Stage.Clear(false)
		m.BikerWeedFarm.Plant9.Stage.Clear(true)

		RefreshInterior(m.BikerWeedFarm.interiorId)
	end
}
