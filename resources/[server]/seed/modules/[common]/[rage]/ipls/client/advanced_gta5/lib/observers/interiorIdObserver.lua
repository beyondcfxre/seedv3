--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

local _scanDelay = 500
local interiorsState = m.interiorsState

m:Thread(function()
    local lastInteriorId = -1

    while true do
        local currentInteriorId = GetInteriorFromEntity(CPlayer().Ped)
        m.currentInteriorId = currentInteriorId

        if currentInteriorId ~= lastInteriorId then
            lastInteriorId = currentInteriorId

            if currentInteriorId == 0 then
                m.ResetInteriorVariables()
            else
                interiorsState.Biker.isInsideClubhouse1 = currentInteriorId == m.BikerClubhouse1.interiorId
                interiorsState.Biker.isInsideClubhouse2 = currentInteriorId == m.BikerClubhouse2.interiorId

                interiorsState.FinanceOffices.isInsideOffice1 = currentInteriorId == m.FinanceOffice1.currentInteriorId
                interiorsState.FinanceOffices.isInsideOffice2 = currentInteriorId == m.FinanceOffice2.currentInteriorId
                interiorsState.FinanceOffices.isInsideOffice3 = currentInteriorId == m.FinanceOffice3.currentInteriorId
                interiorsState.FinanceOffices.isInsideOffice4 = currentInteriorId == m.FinanceOffice4.currentInteriorId

                interiorsState.Security.isInsideOffice1 = currentInteriorId == m.MpSecurityOffice1.InteriorId
                interiorsState.Security.isInsideOffice2 = currentInteriorId == m.MpSecurityOffice2.InteriorId
                interiorsState.Security.isInsideOffice3 = currentInteriorId == m.MpSecurityOffice3.InteriorId
                interiorsState.Security.isInsideOffice4 = currentInteriorId == m.MpSecurityOffice4.InteriorId
            end
        end

        Wait(_scanDelay)
    end
end)
