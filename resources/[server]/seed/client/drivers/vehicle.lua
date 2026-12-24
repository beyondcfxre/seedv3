--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.IsVehicleEmpty(vehicle)
    local passengers, driverSeatFree = GetVehicleNumberOfPassengers(vehicle), IsVehicleSeatFree(vehicle, -1)
    return passengers == 0 and driverSeatFree
end
