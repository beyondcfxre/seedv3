--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local inventory = Modules.Get("inventory")

local function isInVehicle()
    if not IsPedInAnyVehicle(CPlayer().Ped, false) then
        return false
    end

    GAME.Notification(i18n("camera_device_no_vehicle"))

    return true
end

m:OnNet("use", function(uniqueId, photos)
    if m.isOpen then
        return
    end

    if m.tripod?.uniqueId == uniqueId then
        GAME.Notification(i18n("camera_device_on_tripod"))

        return
    end

    inventory.CloseInventory()
    m.OpenCamera(uniqueId, photos, false)
end)

m:OnNet("placeOnTripod", function(uniqueId)
    if isInVehicle() then
        return
    end

    if m.tripod then
        GAME.Notification(i18n("camera_device_tripod_placed"))
    elseif m.isOpen and not m.onTripod then
        m.CloseThenPlaceTripod(uniqueId)
    elseif not m.isOpen then
        inventory.CloseInventory()
        m.PlaceTripod(uniqueId)
    end
end)
