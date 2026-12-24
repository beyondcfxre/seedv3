--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.currentInteriorId = 0

m.interiorsState = {
	Online = {
		isInsideApartmentHi1 = false,
		isInsideApartmentHi2 = false,
		isInsideHouseHi1 = false,
		isInsideHouseHi2 = false,
		isInsideHouseHi3 = false,
		isInsideHouseHi4 = false,
		isInsideHouseHi5 = false,
		isInsideHouseHi6 = false,
		isInsideHouseHi7 = false,
		isInsideHouseHi8 = false,
		isInsideHouseLow1 = false,
		isInsideHouseMid1 = false
	},
	Biker = {
		isInsideClubhouse1 = false,
		isInsideClubhouse2 = false
	},
	FinanceOffices = {
		isInsideOffice1 = false,
		isInsideOffice2 = false,
		isInsideOffice3 = false,
		isInsideOffice4 = false
	},
	HighLife = {
		isInsideApartment1 = false,
		isInsideApartment2 = false,
		isInsideApartment3 = false,
		isInsideApartment4 = false,
		isInsideApartment5 = false,
		isInsideApartment6 = false
	},
    Security = {
        isInsideOffice1 = false,
        isInsideOffice2 = false,
        isInsideOffice3 = false,
        isInsideOffice4 = false
    }
}

local INTERIOR_TO_RESETS <const> = { "Biker", "FinanceOffices", "HighLife", "Security" }

function m.ResetInteriorVariables()
	for i = 1, #INTERIOR_TO_RESETS do
		local t = m.interiorsState[INTERIOR_TO_RESETS[i]]

		for k in pairs(t) do
			t[k] = false
		end
	end
end

function m.EnableIpl(ipl, activate)
	if type(ipl) == 'table' then
		for i = 1, #ipl do
			m.EnableIpl(ipl[i], activate)
		end

		return
	end

	if activate then
		if not IsIplActive(ipl) then
			RequestIpl(ipl)
		end
	else
		if IsIplActive(ipl) then
			RemoveIpl(ipl)
		end
	end
end

function m.SetIplPropState(interiorId, entitySetName, state, refresh)
	if refresh == nil then
		refresh = false
	end

	if type(interiorId) == 'table' then
		for key, value in pairs(interiorId) do
			m.SetIplPropState(value, entitySetName, state, refresh)
		end

		return
	end

	if type(entitySetName) == 'table' then
		for i = 1, #entitySetName do
			m.SetIplPropState(interiorId, entitySetName[i], state, false)
		end

		if refresh then
			RefreshInterior(interiorId)
		end

		return
	end

	if state then
		if not IsInteriorEntitySetActive(interiorId, entitySetName) then
			ActivateInteriorEntitySet(interiorId, entitySetName)
		end
	else
		if IsInteriorEntitySetActive(interiorId, entitySetName) then
			DeactivateInteriorEntitySet(interiorId, entitySetName)
		end
	end

	if refresh then
		RefreshInterior(interiorId)
	end
end

function m.CreateNamedRenderTargetForModel(name, model)
	local handle = 0

	if not IsNamedRendertargetRegistered(name) then
		RegisterNamedRendertarget(name, false)
	end

	if not IsNamedRendertargetLinked(model) then
		LinkNamedRendertarget(model)
	end

	if IsNamedRendertargetRegistered(name) then
		handle = GetNamedRendertargetRenderId(name)
	end

	return handle
end

function m.DrawEmptyRect(name, model)
	local step = 250
	local timeout = 5 * 1000
	local currentTime = 0
	local renderId = m.CreateNamedRenderTargetForModel(name, model)

	while not IsNamedRendertargetRegistered(name) do
		Wait(step)
		currentTime += step

		if currentTime >= timeout then
			return false
		end
	end

	if IsNamedRendertargetRegistered(name) then
		SetTextRenderId(renderId)
		SetScriptGfxDrawOrder(4)
		DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 0)
		SetTextRenderId(GetDefaultScriptRendertargetRenderId())

		ReleaseNamedRendertarget(0, name)
	end

	return true
end

function m.SetupScaleform(movieId, scaleformFunction, parameters)
	BeginScaleformMovieMethod(movieId, scaleformFunction)
	ScaleformMovieMethodAddParamTextureNameString_2(name)

	if type(parameters) == 'table' then
		for i = 1, #parameters do
			local p = parameters[i]

			if p.type == "bool" then
				ScaleformMovieMethodAddParamBool(p.value)
			elseif p.type == "int" then
				ScaleformMovieMethodAddParamInt(p.value)
			elseif p.type == "float" then
				ScaleformMovieMethodAddParamFloat(p.value)
			elseif p.type == "string" then
				ScaleformMovieMethodAddParamTextureNameString(p.value)
			elseif p.type == "buttonName" then
				ScaleformMovieMethodAddParamPlayerNameString(p.value)
			end
		end
	end

	EndScaleformMovieMethod()
	SetScaleformMovieToUseLargeRt(movieId, true)
end

function m.LoadScaleform(scaleform)
	local step = 1000
	local timeout = 5 * 1000
	local currentTime = 0
	local handle = RequestScaleformMovie(scaleform)

	while not HasScaleformMovieLoaded(handle) do
		Wait(step)
		currentTime += step

		if currentTime >= timeout then
			return -1
		end
	end

	return handle
end
