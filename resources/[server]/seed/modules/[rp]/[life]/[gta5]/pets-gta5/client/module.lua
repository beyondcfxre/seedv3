--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pets-gta5")

function m.OpenPetsMenu(parentMenu)
    m:TriggerServerCallback("retrieveOwnedPets", function(pets)
        if not pets then
            return
        end

        m.CreatePetsMenu(pets, parentMenu)
    end)
end