--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m:OnStop(function()
	m.BikerGang.Clubhouse.ClearAll()
end)

m.BikerGang = {
	Name = {
		Colors = {black = 0, gray = 1, white = 2, orange = 3, red = 4, green = 5, yellow = 6, blue = 7},
		Fonts = {font1 = 0, font2 = 1, font3 = 2, font4 = 3, font5 = 4, font6 = 5, font7 = 6,
				 font8 = 7, font9 = 8, font10 = 9, font11 = 10, font12 = 11, font13 = 12},
		name = "",
		color = 0,
		font = 0,
		Set = function(name, color, font)
			m.BikerGang.Name.name = name
			m.BikerGang.Name.color = color
			m.BikerGang.Name.font = font
			m.BikerGang.Clubhouse.ClubName.stage = 0
		end
	},
	Emblem = {
		Logo = {
			eagle = "MPClubPreset1",
			skull = "MPClubPreset2",
			ace = "MPClubPreset3",
			brassKnuckles = "MPClubPreset4",
			UR = "MPClubPreset5",
			fox = "MPClubPreset6",
			city = "MPClubPreset7",
			dices = "MPClubPreset8",
			target = "MPClubPreset9"
		},

		emblem = "MPClubPreset1",
		rot = 90.0,

		Set = function(logo, rotation)
			m.BikerGang.Emblem.emblem = logo
			m.BikerGang.Emblem.rot = rotation
			m.BikerGang.Clubhouse.Emblem.stage = 0
		end
	},
	Clubhouse = {
		interiorId1 = 246273,
		interiorId2 = 246529,

		Members = {
			President = {
				needToLoad = false,
				loaded = false,
				renderId = -1,
				textureDict = "",
				pedheadshot = -1,
				target = "memorial_wall_president",
				prop = "bkr_prop_rt_memorial_president",
				stage = 0,
				Init = function()
					m.DrawEmptyRect(m.BikerGang.Clubhouse.Members.President.target, m.BikerGang.Clubhouse.Members.President.prop)
				end,
				Enable = function(state)
					m.BikerGang.Clubhouse.Members.President.needToLoad = state
				end,
				Set = function(ped)
					m.BikerGang.Clubhouse.Members.Set(m.BikerGang.Clubhouse.Members.President, ped)
				end,
				Clear = function()
					m.BikerGang.Clubhouse.Members.Clear(m.BikerGang.Clubhouse.Members.President)
				end
			},
			VicePresident = {
				needToLoad = false,
				loaded = false,
				renderId = -1,
				textureDict = "",
				pedheadshot = -1,
				target = "memorial_wall_vice_president",
				prop = "bkr_prop_rt_memorial_vice_pres",
				stage = 0,
				Init = function()
					m.DrawEmptyRect(m.BikerGang.Clubhouse.Members.VicePresident.target, m.BikerGang.Clubhouse.Members.VicePresident.prop)
				end,
				Enable = function(state)
					m.BikerGang.Clubhouse.Members.VicePresident.needToLoad = state
				end,
				Set = function(ped)
					m.BikerGang.Clubhouse.Members.Set(m.BikerGang.Clubhouse.Members.VicePresident, ped)
				end,
				Clear = function()
					m.BikerGang.Clubhouse.Members.Clear(m.BikerGang.Clubhouse.Members.VicePresident)
				end
			},
			RoadCaptain = {
				needToLoad = false,
				loaded = false,
				renderId = -1,
				textureDict = "",
				pedheadshot = -1,
				target = "memorial_wall_active_01",
				prop = "bkr_prop_rt_memorial_active_01",
				stage = 0,
				Init = function()
					m.DrawEmptyRect(m.BikerGang.Clubhouse.Members.RoadCaptain.target, m.BikerGang.Clubhouse.Members.RoadCaptain.prop)
				end,
				Enable = function(state)
					m.BikerGang.Clubhouse.Members.RoadCaptain.needToLoad = state
				end,
				Set = function(ped)
					m.BikerGang.Clubhouse.Members.Set(m.BikerGang.Clubhouse.Members.RoadCaptain, ped)
				end,
				Clear = function()
					m.BikerGang.Clubhouse.Members.Clear(m.BikerGang.Clubhouse.Members.RoadCaptain)
				end
			},
			Enforcer = {
				needToLoad = false,
				loaded = false,
				renderId = -1,
				textureDict = "",
				pedheadshot = -1,
				target = "memorial_wall_active_02",
				prop = "bkr_prop_rt_memorial_active_02",
				stage = 0,
				Init = function()
					m.DrawEmptyRect(m.BikerGang.Clubhouse.Members.Enforcer.target, m.BikerGang.Clubhouse.Members.Enforcer.prop)
				end,
				Enable = function(state)
					m.BikerGang.Clubhouse.Members.Enforcer.needToLoad = state
				end,
				Set = function(ped)
					m.BikerGang.Clubhouse.Members.Set(m.BikerGang.Clubhouse.Members.Enforcer, ped)
				end,
				Clear = function()
					m.BikerGang.Clubhouse.Members.Clear(m.BikerGang.Clubhouse.Members.Enforcer)
				end
			},
			SergeantAtArms = {
				needToLoad = false,
				loaded = false,
				renderId = -1,
				textureDict = "",
				pedheadshot = -1,
				target = "memorial_wall_active_03",
				prop = "bkr_prop_rt_memorial_active_03",
				stage = 0,
				Init = function()
					m.DrawEmptyRect(m.BikerGang.Clubhouse.Members.SergeantAtArms.target, m.BikerGang.Clubhouse.Members.SergeantAtArms.prop)
				end,
				Enable = function(state)
					m.BikerGang.Clubhouse.Members.SergeantAtArms.needToLoad = state
				end,
				Set = function(ped)
					m.BikerGang.Clubhouse.Members.Set(m.BikerGang.Clubhouse.Members.SergeantAtArms, ped)
				end,
				Clear = function()
					m.BikerGang.Clubhouse.Members.Clear(m.BikerGang.Clubhouse.Members.SergeantAtArms)
				end
			},
			Set = function(member, ped)
				member.Clear()

				local headshot, headshotTxd = GAME.GetPedHeadshot(ped, false)
				if not headshot then
					member.pedheadshot = -1
					return
				end

				member.pedheadshot = headshot
				member.textureDict = headshotTxd
				GAME.RequestStreamedTextureDict(headshotTxd)
			end,
			Clear = function(member)
				if IsNamedRendertargetRegistered(member.target) then
					ReleaseNamedRendertarget(GetHashKey(member.target))
				end

				if member.pedheadshot ~= -1 then
					UnregisterPedheadshot(member.pedheadshot)
				end

				if member.textureDict ~= "" then
					SetStreamedTextureDictAsNoLongerNeeded(member.textureDict)
				end

				member.renderId = -1
				member.textureDict = ""
				member.pedheadshot = -1
				member.stage = 0
			end
		},

		ClubName = {
			needToLoad = false,
			loaded = false,
			target = "clubname_blackboard_01a",
			prop = "bkr_prop_clubhouse_blackboard_01a",
			renderId = -1,
			movieId = -1,
			stage = 0,

			Init = function()
				m.DrawEmptyRect(m.BikerGang.Clubhouse.ClubName.target, m.BikerGang.Clubhouse.ClubName.prop)
			end,
			Enable = function(state)
				m.BikerGang.Clubhouse.ClubName.needToLoad = state
			end,
			Clear = function()
				if IsNamedRendertargetRegistered(m.BikerGang.Clubhouse.ClubName.target) then
					ReleaseNamedRendertarget(GetHashKey(m.BikerGang.Clubhouse.ClubName.target))
				end
				if HasNamedScaleformMovieLoaded(m.BikerGang.Clubhouse.ClubName.movieId) then
					SetScaleformMovieAsNoLongerNeeded(m.BikerGang.Clubhouse.ClubName.movieId)
				end
				m.BikerGang.Clubhouse.ClubName.renderId = -1
				m.BikerGang.Clubhouse.ClubName.movieId = -1
				m.BikerGang.Clubhouse.ClubName.stage = 0
			end
		},

		Emblem = {
			needToLoad = false,
			loaded = false,
			target = "clubhouse_table",
			prop = "bkr_prop_rt_clubhouse_table",
			renderId = -1,
			movieId = -1,
			stage = 0,

			Enable = function(state)
				m.BikerGang.Clubhouse.Emblem.needToLoad = state
			end,
			Init = function()
				m.DrawEmptyRect(m.BikerGang.Clubhouse.Emblem.target, m.BikerGang.Clubhouse.Emblem.prop)
			end,
			Clear = function()
				if IsNamedRendertargetRegistered(m.BikerGang.Clubhouse.Emblem.target) then
					ReleaseNamedRendertarget(GetHashKey(m.BikerGang.Clubhouse.Emblem.target))
				end
				m.BikerGang.Clubhouse.Emblem.renderId = -1
				m.BikerGang.Clubhouse.Emblem.stage = 0
			end
		},

		MissionsWall = {
			Missions = {
				Titles = {
					byThePoundUpper = "BDEAL_DEALN",
					byThePound = "DEAL_DEALN",
					prisonerOfWarUpper = "BIGM_RESCN",
					prisonerOfWar = "CELL_BIKER_RESC",
					gunsForHire = "LR_INTRO_ST",
					weaponOfChoice = "CELL_BIKER_CK",
					gunrunningUpper = "GB_BIGUNLOAD_U",
					gunrunning = "GB_BIGUNLOAD_T",
					nineTenthsOfTheLawUpper = "SB_INTRO_TITLE",
					nineTenthsOfTheLaw = "SB_MENU_TITLE",
					jailbreakUpper = "FP_INTRO_TITLE",
					jailbreak = "FP_MENU_TITLE",
					crackedUpper = "SC_INTRO_TITLE",
					cracked = "SC_MENU_TITLE",
					fragileGoodsUpper = "DV_SH_BIG",
					fragileGoods = "DV_SH_TITLE",
					torchedUpper = "BA_SH_BIG",
					torched = "BA_SH_TITLE",
					outriderUpper = "SHU_SH_BIG",
					outrider = "SHU_SH_TITLE"
				},
				Descriptions = {
					byThePound = "DEAL_DEALND",
					prisonerOfWar = "CELL_BIKER_RESD",
					gunsForHire = "GFH_MENU_DESC",
					weaponOfChoice = "CELL_BIKER_CKD",
					gunrunning = "GB_BIGUNLOAD_D",
					nineTenthsOfTheLaw = "SB_MENU_DESC",
					jailbreak = "FP_MENU_DESC",
					cracked = "SC_MENU_DESC",
					fragileGoods = "DV_MENU_DESC",
					torched = "BA_MENU_DESC",
					outrider = "SHU_MENU_DESC"
				},
				Pictures = {
					byThePound = "CHM_IMG0",
					prisonerOfWar = "CHM_IMG8",
					gunsForHire = "CHM_IMG4",
					weaponOfChoice = "CHM_IMG10",
					gunrunning = "CHM_IMG3",
					nineTenthsOfTheLaw = "CHM_IMG6",
					jailbreak = "CHM_IMG5",
					cracked = "CHM_IMG1",
					fragileGoods = "CHM_IMG2",
					torched = "CHM_IMG9",
					outrider = "CHM_IMG7"
				}
			},
			needToLoad = false,
			loaded = false,
			target = "clubhouse_Plan_01a",
			prop = "bkr_prop_rt_clubhouse_plan_01a",
			renderId = -1,
			movieId = -1,
			stage = 0,

			Position = {none = -1, left = 0, middle = 1, right = 2},

			Init = function()
				m.DrawEmptyRect(m.BikerGang.Clubhouse.MissionsWall.target, m.BikerGang.Clubhouse.MissionsWall.prop)
			end,
			Enable = function(state)
				m.BikerGang.Clubhouse.MissionsWall.needToLoad = state
			end,
			SelectMission = function(position)
				if m.BikerGang.Clubhouse.MissionsWall.movieId ~= -1 then
					BeginScaleformMovieMethod(m.BikerGang.Clubhouse.MissionsWall.movieId, "SET_SELECTED_MISSION")
					PushScaleformMovieMethodParameterInt(position)
					EndScaleformMovieMethod()
				end
			end,
			SetMission = function(position, title, desc, textDict, x, y)
				if m.BikerGang.Clubhouse.MissionsWall.needToLoad then
					if not HasNamedScaleformMovieLoaded(m.BikerGang.Clubhouse.MissionsWall.movieId) then
						m.BikerGang.Clubhouse.MissionsWall.movieId = m.LoadScaleform("BIKER_MISSION_WALL")
					end
					if m.BikerGang.Clubhouse.MissionsWall.movieId ~= -1 then
						if position > -1 then
							BeginScaleformMovieMethod(m.BikerGang.Clubhouse.MissionsWall.movieId, "SET_MISSION")
							PushScaleformMovieMethodParameterInt(position)
							PushScaleformMovieMethodParameterString(title)
							PushScaleformMovieMethodParameterString(desc)
							PushScaleformMovieMethodParameterButtonName(textDict)
							PushScaleformMovieMethodParameterFloat(x)
							PushScaleformMovieMethodParameterFloat(y)
							EndScaleformMovieMethod()
						else
							for key, value in pairs(m.BikerGang.Clubhouse.MissionsWall.Position) do
								m.BikerGang.Clubhouse.MissionsWall.RemoveMission(value)
							end
							m.BikerGang.Clubhouse.MissionsWall.SelectMission(m.BikerGang.Clubhouse.MissionsWall.Position.none)
						end
					end
				end
			end,
			RemoveMission = function(position)
				BeginScaleformMovieMethod(m.BikerGang.Clubhouse.MissionsWall.movieId, "HIDE_MISSION")
				PushScaleformMovieMethodParameterInt(position)
				EndScaleformMovieMethod()
			end,
			Clear = function()
				m.BikerGang.Clubhouse.MissionsWall.SelectMission(m.BikerGang.Clubhouse.MissionsWall.Position.none)
				m.BikerGang.Clubhouse.MissionsWall.SetMission(m.BikerGang.Clubhouse.MissionsWall.Position.none)

				if IsNamedRendertargetRegistered(m.BikerGang.Clubhouse.MissionsWall.prop) then
					ReleaseNamedRendertarget(GetHashKey(m.BikerGang.Clubhouse.MissionsWall.prop))
				end
				if HasNamedScaleformMovieLoaded(m.BikerGang.Clubhouse.MissionsWall.movieId) then
					SetScaleformMovieAsNoLongerNeeded(m.BikerGang.Clubhouse.MissionsWall.movieId)
				end

				m.BikerGang.Clubhouse.MissionsWall.renderId = -1
				m.BikerGang.Clubhouse.MissionsWall.movieId = -1
				m.BikerGang.Clubhouse.MissionsWall.stage = 0
			end
		},

		ClearAll = function()
			m.BikerGang.Clubhouse.ClubName.Clear()
			m.BikerGang.Clubhouse.ClubName.loaded = false

			m.BikerGang.Clubhouse.Emblem.Clear()
			m.BikerGang.Clubhouse.Emblem.loaded = false

			m.BikerGang.Clubhouse.MissionsWall.Clear()
			m.BikerGang.Clubhouse.MissionsWall.loaded = false

			for key, member in pairs(m.BikerGang.Clubhouse.Members) do
				if type(member) == 'table' then
					member.Clear()
					member.loaded = false
				end
			end
		end
	}
}

local function drawClubName(name, color, font)
	if m.BikerGang.Clubhouse.ClubName.stage == 0 then
		if m.BikerGang.Clubhouse.ClubName.renderId == -1 then
			m.BikerGang.Clubhouse.ClubName.renderId = m.CreateNamedRenderTargetForModel(m.BikerGang.Clubhouse.ClubName.target, m.BikerGang.Clubhouse.ClubName.prop)
		end
		if m.BikerGang.Clubhouse.ClubName.movieId == -1 then
			m.BikerGang.Clubhouse.ClubName.movieId = RequestScaleformMovie("CLUBHOUSE_NAME")
		end
		m.BikerGang.Clubhouse.ClubName.stage = 1
	elseif m.BikerGang.Clubhouse.ClubName.stage == 1 then
		if HasScaleformMovieLoaded(m.BikerGang.Clubhouse.ClubName.movieId) then
			m.SetupScaleform(m.BikerGang.Clubhouse.ClubName.movieId, "SET_CLUBHOUSE_NAME", {
				{type = "string", value = name},
				{type = "int", value = color},
				{type = "int", value = font}
			})

			m.BikerGang.Clubhouse.ClubName.stage = 2
		else
			m.BikerGang.Clubhouse.ClubName.movieId = RequestScaleformMovie("CLUBHOUSE_NAME")
		end
	elseif m.BikerGang.Clubhouse.ClubName.stage == 2 then
		SetTextRenderId(m.BikerGang.Clubhouse.ClubName.renderId)
		SetScriptGfxDrawOrder(4)
		SetScriptGfxDrawBehindPausemenu(true)
		SetScriptGfxAlign(string.byte('I'), string.byte('I'))
		DrawScaleformMovie(m.BikerGang.Clubhouse.ClubName.movieId, 0.0975, 0.105, 0.235, 0.35, 255, 255, 255, 255, 0)
		SetTextRenderId(GetDefaultScriptRendertargetRenderId())
		ResetScriptGfxAlign()
	end
end

local function drawEmblem(texturesDict, rotation)
	if m.BikerGang.Clubhouse.Emblem.stage == 0 then
		if m.BikerGang.Clubhouse.Emblem.renderId == -1 then
			m.BikerGang.Clubhouse.Emblem.renderId = m.CreateNamedRenderTargetForModel(m.BikerGang.Clubhouse.Emblem.target, m.BikerGang.Clubhouse.Emblem.prop)
		end

		GAME.RequestStreamedTextureDict(texturesDict)
		m.BikerGang.Clubhouse.Emblem.stage = 1
	elseif m.BikerGang.Clubhouse.Emblem.stage == 1 then
		m.BikerGang.Clubhouse.Emblem.renderId = m.CreateNamedRenderTargetForModel(m.BikerGang.Clubhouse.Emblem.target, m.BikerGang.Clubhouse.Emblem.prop)
		m.BikerGang.Clubhouse.Emblem.stage = 2
	elseif m.BikerGang.Clubhouse.Emblem.stage == 2 then
		SetTextRenderId(m.BikerGang.Clubhouse.Emblem.renderId)
		SetScriptGfxAlign(string.byte('I'), string.byte('I'))
		SetScriptGfxDrawOrder(4)
		SetScriptGfxDrawBehindPausemenu(true)
		DrawInteractiveSprite(texturesDict, texturesDict, 0.5, 0.5, 1.0, 1.0, rotation, 255, 255, 255, 255)
		ResetScriptGfxAlign()
		SetTextRenderId(GetDefaultScriptRendertargetRenderId())
	end
end

local function drawMissions()
	if m.BikerGang.Clubhouse.MissionsWall.stage == 0 then
		if m.BikerGang.Clubhouse.MissionsWall.renderId == -1 then
			m.BikerGang.Clubhouse.MissionsWall.renderId = m.CreateNamedRenderTargetForModel(m.BikerGang.Clubhouse.MissionsWall.target, m.BikerGang.Clubhouse.MissionsWall.prop)
		end
		m.BikerGang.Clubhouse.MissionsWall.stage = 1
	elseif m.BikerGang.Clubhouse.MissionsWall.stage == 1 then
		if HasScaleformMovieLoaded(m.BikerGang.Clubhouse.MissionsWall.movieId) then
			m.BikerGang.Clubhouse.MissionsWall.stage = 2
		else
			m.BikerGang.Clubhouse.MissionsWall.movieId = RequestScaleformMovie("BIKER_MISSION_WALL")
		end
	elseif m.BikerGang.Clubhouse.MissionsWall.stage == 2 then
		SetTextRenderId(m.BikerGang.Clubhouse.MissionsWall.renderId)
		SetScriptGfxDrawOrder(4)
		SetScriptGfxDrawBehindPausemenu(false)
		DrawScaleformMovie(m.BikerGang.Clubhouse.MissionsWall.movieId, 0.5, 0.5, 1.0, 1.0, 255, 255, 255, 255, 0)
		SetTextRenderId(GetDefaultScriptRendertargetRenderId())
		SetScaleformFitRendertarget(m.BikerGang.Clubhouse.MissionsWall.movieId, true)
	end
end

local function drawMember(member)
	if member.stage == 0 then
		member.stage = 1
	elseif member.stage == 1 then
		member.renderId = m.CreateNamedRenderTargetForModel(member.target, member.prop)
		member.stage = 2
	elseif member.stage == 2 then
		if HasStreamedTextureDictLoaded(member.textureDict) then
			SetTextRenderId(member.renderId)
			SetScriptGfxAlign(string.byte('I'), string.byte('I'))
			DrawInteractiveSprite(member.textureDict, member.textureDict, 0.5, 0.5, 1.0, 1.0, 0.0, 255, 255, 255, 255)
			ResetScriptGfxAlign()
			SetTextRenderId(GetDefaultScriptRendertargetRenderId())
		end
	end
end

m:Thread(function()
	m.BikerGang.Clubhouse.Members.President.Init()
	m.BikerGang.Clubhouse.Members.VicePresident.Init()
	m.BikerGang.Clubhouse.Members.RoadCaptain.Init()
	m.BikerGang.Clubhouse.Members.Enforcer.Init()
	m.BikerGang.Clubhouse.Members.SergeantAtArms.Init()

	m.BikerGang.Clubhouse.ClubName.Init()
	m.BikerGang.Clubhouse.Emblem.Init()
	m.BikerGang.Clubhouse.MissionsWall.Init()

	while true do
		if m.BikerGang.Clubhouse.ClubName.needToLoad or
			m.BikerGang.Clubhouse.Emblem.needToLoad or
			m.BikerGang.Clubhouse.MissionsWall.needToLoad or
			m.BikerGang.Clubhouse.Members.President.needToLoad or
			m.BikerGang.Clubhouse.Members.VicePresident.needToLoad or
			m.BikerGang.Clubhouse.Members.RoadCaptain.needToLoad or
			m.BikerGang.Clubhouse.Members.Enforcer.needToLoad or
			m.BikerGang.Clubhouse.Members.SergeantAtArms.needToLoad then

			if m.interiorsState.Biker.isInsideClubhouse1 or m.interiorsState.Biker.isInsideClubhouse2 then
				if m.BikerGang.Clubhouse.ClubName.needToLoad then
					drawClubName(m.BikerGang.Name.name, m.BikerGang.Name.color, m.BikerGang.Name.font)
					m.BikerGang.Clubhouse.ClubName.loaded = true
				elseif m.BikerGang.Clubhouse.ClubName.loaded then
					m.BikerGang.Clubhouse.ClubName.Clear()
					m.BikerGang.Clubhouse.ClubName.loaded = false
				end

				if m.BikerGang.Clubhouse.Emblem.needToLoad then
					drawEmblem(m.BikerGang.Emblem.emblem, m.BikerGang.Emblem.rot)
					m.BikerGang.Clubhouse.Emblem.loaded = true
				elseif m.BikerGang.Clubhouse.Emblem.loaded then
					m.BikerGang.Clubhouse.Emblem.Clear()
					m.BikerGang.Clubhouse.Emblem.loaded = false
				end

				if m.BikerGang.Clubhouse.MissionsWall.needToLoad then
					drawMissions()
					m.BikerGang.Clubhouse.MissionsWall.loaded = true
				elseif m.BikerGang.Clubhouse.MissionsWall.loaded then
					m.BikerGang.Clubhouse.MissionsWall.Clear()
					m.BikerGang.Clubhouse.MissionsWall.loaded = false
				end

				for key, member in pairs(m.BikerGang.Clubhouse.Members) do
					if type(member) == 'table' then
						if member.needToLoad then
							drawMember(member)
							member.loaded = true
						elseif member.loaded then
							member.Clear()
							member.loaded = false
						end
					end
				end

				Wait(0)
			else
				Wait(1000)
			end
		else
			Wait(1000)
		end
	end
end)
