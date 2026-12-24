--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ped')

m.AllowedAttachingVehicles = {
    {
        model = `cargobob`,
        maxAttachedPlayers = 10,
        polygon = {
            points = {vec2(-1.04509580135345, 4.76463222503662), vec2(0.76494204998016, 4.82505941390991), vec2(1.01375913619995, -3.88965702056884), vec2(-1.04952299594879, -3.73848748207092)},
            maxZ = 1.5
        }
    },
    {
        model = `tug`,
        maxAttachedPlayers = 10,
        interactionDist = 15.0
    },
    {
        model = `cargoplane`,
        maxAttachedPlayers = 10,
        polygon = {
            points = {vec2(-3.42692923545837, 27.84619903564453), vec2(2.91072726249694, 28.16472053527832), vec2(2.4981300830841, -23.93945121765136), vec2(-2.28207755088806, -24.30676460266113)},
            maxZ = 1.5
        },
        interactionDist = 35.0
    },
}

function m.GetAllowedAttachingVehicle(model)
    for i = 1, #m.AllowedAttachingVehicles do
        local allowedVehicle = m.AllowedAttachingVehicles[i]

        if allowedVehicle.model == model then
            return allowedVehicle
        end
    end
end
