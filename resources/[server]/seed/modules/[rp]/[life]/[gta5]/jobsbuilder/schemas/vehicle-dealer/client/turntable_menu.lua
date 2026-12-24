--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("vehicle-dealer")

local ui = Modules.Get("ui")

local vehicleMod = Modules.Get("vehicle")

local openMenu = nil

local function pushData(data)
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "vehicleDealerTurntable", data = data })
end

local function serializeVehicles(dealer)
    local allowed <const> = {}

    Utils.Table.ToSet(dealer:GetCategories(), allowed)

    local vehicles <const> = vehicleMod.GetAllVehicles()
    local serialized = {}

    for i = 1, #vehicles do
        local vehicle <const> = vehicles[i]

        if allowed[vehicle.category] then
            serialized[#serialized + 1] = {
                model = vehicle.model,
                name = SEED.GetDisplayNameFromVehicleModel(GetHashKey(vehicle.model), true) or vehicle.model,
                category = vehicle.category
            }
        end
    end

    return serialized
end

local function serializeCategories(dealer)
    local names <const> = dealer:GetCategories()
    local categories = {}

    for i = 1, #names do
        categories[i] = {
            value = names[i],
            label = vehicleMod.VehicleCategories[names[i]].label
        }
    end

    return categories
end

function s.OpenTurntableMenu(dealer, index)
    openMenu = {
        dealer = dealer,
        index = index
    }

    local current <const> = dealer.turntables[index].model

    ui.vueUi:Focus(true, false)

    pushData({
        visible = true,
        current = current or "",
        currentName = current and (SEED.GetDisplayNameFromVehicleModel(GetHashKey(current), true) or current) or "",
        vehicles = serializeVehicles(dealer),
        categories = serializeCategories(dealer)
    })
end

local function closeMenu()
    openMenu = nil

    ui.vueUi:Unfocus()
    pushData({ visible = false })
end

local UiReceivers <const> = {
    ["vehicleDealerTurntable_select"] = function(data, cb)
        m:EmitServer("vehicle-dealer:setTurntableVehicle", openMenu.dealer.societyId, openMenu.index, data.model)

        closeMenu()
        cb({})
    end,

    ["vehicleDealerTurntable_hideUI"] = function(_, cb)
        closeMenu()
        cb({})
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver <const> = UiReceivers[data.action]

        if receiver then
            receiver(data, cb)
        end
    end)
end)
