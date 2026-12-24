--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local vehicles = nil

function m.GetVehicles()
    if not vehicles then
        vehicles = {}

        local GetHashKey = GetHashKey

        local vehicleModels <const> = GetAllVehicleModels()

        for i = 1, #vehicleModels do
            local modelKey = vehicleModels[i]
            local model = GetHashKey(modelKey)

            vehicles[i] = {
                modelKey = modelKey,
                model = model,
                name = SEED.GetDisplayNameFromVehicleModel(model, true) or 'Inconnu',
                class = GetVehicleClassFromName(model)
            }
        end
    end

    return vehicles
end