--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m:OnStop(function()
	m.FinanceOrganization.Office.Clear()
end)

m.FinanceOrganization = {
	Name = {
		Colors = {black = 0, gray = 1, yellow = 2, blue = 3, orange = 5, red = 6, green = 7},
		Fonts = {font1 = 0, font2 = 1, font3 = 2, font4 = 3, font5 = 4, font6 = 5, font7 = 6,
				 font8 = 7, font9 = 8, font10 = 9, font11 = 10, font12 = 11, font13 = 12},
		Style = {normal = 3, light = 1},
		name = "",
		style = 0,
		color = 0,
		font = 0,
		Set = function(name, style, color, font)
			m.FinanceOrganization.Name.name = name
			m.FinanceOrganization.Name.style = style
			m.FinanceOrganization.Name.color = color
			m.FinanceOrganization.Name.font = font
			m.FinanceOrganization.Office.stage = 0
		end
	},
	Office = {
		needToLoad = false,
		loaded = false,
		target = "prop_ex_office_text",
		prop = "ex_prop_ex_office_text",
		renderId = -1,
		movieId = -1,
		stage = 0,

		Init = function()
			m.DrawEmptyRect(m.FinanceOrganization.Office.target, m.FinanceOrganization.Office.prop)
		end,
		Enable = function(state)
			m.FinanceOrganization.Office.needToLoad = state
		end,
		Clear = function()
			if IsNamedRendertargetRegistered(m.FinanceOrganization.Office.target) then
				ReleaseNamedRendertarget(GetHashKey(m.FinanceOrganization.Office.target))
			end
			if HasNamedScaleformMovieLoaded(m.FinanceOrganization.Office.movieId) then
				SetScaleformMovieAsNoLongerNeeded(m.FinanceOrganization.Office.movieId)
			end
			m.FinanceOrganization.Office.renderId = -1
			m.FinanceOrganization.Office.movieId = -1
			m.FinanceOrganization.Office.stage = 0
		end
	}
}

local function drawOrganizationName(name, style, color, font)
	if m.FinanceOrganization.Office.stage == 0 then
		if m.FinanceOrganization.Office.renderId == -1 then
			m.FinanceOrganization.Office.renderId = m.CreateNamedRenderTargetForModel(m.FinanceOrganization.Office.target, m.FinanceOrganization.Office.prop)
		end
		if m.FinanceOrganization.Office.movieId == -1 then
			m.FinanceOrganization.Office.movieId = RequestScaleformMovie("ORGANISATION_NAME")
		end
		m.FinanceOrganization.Office.stage = 1
	elseif m.FinanceOrganization.Office.stage == 1 then
		if HasScaleformMovieLoaded(m.FinanceOrganization.Office.movieId) then
			m.SetupScaleform(m.FinanceOrganization.Office.movieId, "SET_ORGANISATION_NAME", {
				{type = "string", value = name},
				{type = "int", value = style},
				{type = "int", value = color},
				{type = "int", value = font}
			})

			m.FinanceOrganization.Office.stage = 2
		else
			m.FinanceOrganization.Office.movieId = RequestScaleformMovie("ORGANISATION_NAME")
		end
	elseif m.FinanceOrganization.Office.stage == 2 then
		SetTextRenderId(m.FinanceOrganization.Office.renderId)
		SetScriptGfxDrawOrder(4)
		SetScriptGfxDrawBehindPausemenu(true)
		SetScriptGfxAlign(string.byte('I'), string.byte('I'))
		DrawScaleformMovie(m.FinanceOrganization.Office.movieId, 0.196, 0.245, 0.46, 0.66, 255, 255, 255, 255, 0)
		SetTextRenderId(GetDefaultScriptRendertargetRenderId())
		ResetScriptGfxAlign()
	end
end

m:Thread(function()
	m.FinanceOrganization.Office.Init()

	while true do
		if m.FinanceOrganization.Office.needToLoad then
			if m.interiorsState.FinanceOffices.isInsideOffice1 or
				m.interiorsState.FinanceOffices.isInsideOffice2 or
				m.interiorsState.FinanceOffices.isInsideOffice3 or
				m.interiorsState.FinanceOffices.isInsideOffice4
			then
				drawOrganizationName(m.FinanceOrganization.Name.name, m.FinanceOrganization.Name.style, m.FinanceOrganization.Name.color, m.FinanceOrganization.Name.font)
				m.FinanceOrganization.Office.loaded = true
				Wait(0)
			else
				Wait(1000)
			end
		elseif m.FinanceOrganization.Office.loaded then
			m.FinanceOrganization.Office.Clear()
			m.FinanceOrganization.Office.loaded = false
			Wait(1000)
		else
			Wait(1000)
		end
	end
end)