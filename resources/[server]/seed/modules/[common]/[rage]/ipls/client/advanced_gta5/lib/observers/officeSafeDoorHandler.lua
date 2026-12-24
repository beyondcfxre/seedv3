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
    while true do
        local office = nil

        if interiorsState.FinanceOffices.isInsideOffice1 then
            office = m.FinanceOffice1
        elseif interiorsState.FinanceOffices.isInsideOffice2 then
            office = m.FinanceOffice2
        elseif interiorsState.FinanceOffices.isInsideOffice3 then
            office = m.FinanceOffice3
        elseif interiorsState.FinanceOffices.isInsideOffice4 then
            office = m.FinanceOffice4
        end

        if office then
            local doorHandle = office.Safe.GetDoorHandle(office.currentSafeDoors.hashL)
            if doorHandle ~= 0 then
                office.Safe.SetDoorState("left", office.Safe.isLeftDoorOpen)
            end

            doorHandle = office.Safe.GetDoorHandle(office.currentSafeDoors.hashR)
            if doorHandle ~= 0 then
                office.Safe.SetDoorState("right", office.Safe.isRightDoorOpen)
            end
        end

        Wait(_scanDelay)
    end
end)
