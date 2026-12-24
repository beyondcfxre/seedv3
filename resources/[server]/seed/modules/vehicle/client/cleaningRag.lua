--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

if not IS_GTA5 then
    return
end

local inventory = Modules.Get('inventory')

local CLEANING_DURATION <const> = 5000
local TARGET_DISTANCE <const> = 2.5

local isUsingCleaningRag = false

local function cleanWithRag(vehicle)
    if isUsingCleaningRag then
        return false
    end

    isUsingCleaningRag = true

    local released = false

    if not m.PlayVehicleCleaningAnimation(vehicle, CLEANING_DURATION, function()
        released = true
        inventory.ReleaseHandProp()
    end) then
        if released then
            inventory.RestoreHand(true)
        end

        isUsingCleaningRag = false
        return false
    end

    m:EmitServer('cleaningRagUsed', NetworkGetNetworkIdFromEntity(vehicle))
    GAME.Notification(i18n('veh_cleaned'))
    isUsingCleaningRag = false

    return true
end

m:OnStart(function()
    inventory.RegisterHandContext('cleaning-rag', function()
        return {
            label = i18n("clean"),
            targets = 'vehicle',
            distance = TARGET_DISTANCE,
            canTarget = function(vehicle)
                return not isUsingCleaningRag and NetworkGetEntityIsNetworked(vehicle)
            end,
            onInteract = cleanWithRag
        }
    end)
end)
