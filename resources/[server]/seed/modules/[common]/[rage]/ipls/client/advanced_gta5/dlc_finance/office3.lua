--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.FinanceOffice3 = {
    currentInteriorId = -1,
    currentSafeDoors = {hashL = "", hashR = ""},
    
    Style = {
        Theme = {
            warm = {interiorId = 240897, ipl = "ex_sm_13_office_01a", safe = "ex_prop_safedoor_office1a"},
            classical = {interiorId = 241153, ipl = "ex_sm_13_office_01b", safe = "ex_prop_safedoor_office1b"},
            vintage = {interiorId = 241409, ipl = "ex_sm_13_office_01c", safe = "ex_prop_safedoor_office1c"},
            contrast = {interiorId = 241665, ipl = "ex_sm_13_office_02a", safe = "ex_prop_safedoor_office2a"},
            rich = {interiorId = 241921, ipl = "ex_sm_13_office_02b", safe = "ex_prop_safedoor_office2a"},
            cool = {interiorId = 242177, ipl = "ex_sm_13_office_02c", safe = "ex_prop_safedoor_office2a"},
            ice = {interiorId = 242433, ipl = "ex_sm_13_office_03a", safe = "ex_prop_safedoor_office3a"},
            conservative = {interiorId = 242689, ipl = "ex_sm_13_office_03b", safe = "ex_prop_safedoor_office3a"},
            polished = {interiorId = 242945, ipl = "ex_sm_13_office_03c", safe = "ex_prop_safedoor_office3c"}
        },
        Set = function(style, refresh)
            if refresh == nil then refresh = false end
            if type(style) == 'table' then
                m.FinanceOffice3.Style.Clear()
                m.FinanceOffice3.currentInteriorId = style.interiorId
                m.FinanceOffice3.currentSafeDoors = {hashL = GetHashKey(style.safe .. "_l"), hashR = GetHashKey(style.safe .. "_r")}
                m.EnableIpl(style.ipl, true)
                if refresh then RefreshInterior(style.interiorId) end
            end
        end,
        Clear = function()
            for themeKey, themeValue in pairs(m.FinanceOffice3.Style.Theme) do
                for swagKey, swagValue in pairs(m.FinanceOffice3.Swag) do
                    if type(swagValue) == 'table' then
                        m.SetIplPropState(themeValue.interiorId, {swagValue.A, swagValue.B, swagValue.C}, false)
                    end
                end
                m.SetIplPropState(themeValue.interiorId, "office_chairs", false, false)
                m.SetIplPropState(themeValue.interiorId, "office_booze", false, true)
                m.FinanceOffice3.currentSafeDoors = {hashL = 0, hashR = 0}
                m.EnableIpl(themeValue.ipl, false)
            end
        end
    },
    Safe = {
        doorHeadingL = 126.0,
        Position = {x = -1554.08, y = -573.7122, z = 108.5272},

        isLeftDoorOpen = false, isRightDoorOpen = false,

        Open = function(doorSide)
            if doorSide:lower() == "left" then m.FinanceOffice3.Safe.isLeftDoorOpen = true
            elseif doorSide:lower() == "right" then m.FinanceOffice3.Safe.isRightDoorOpen = true
            else
                IO.Warn(doorSide .. " is not a correct value. Valid values are: left, right")
            end
        end,
        Close = function(doorSide)
            if doorSide:lower() == "left" then m.FinanceOffice3.Safe.isLeftDoorOpen = false
            elseif doorSide:lower() == "right" then m.FinanceOffice3.Safe.isRightDoorOpen = false
            else
                IO.Warn(doorSide .. " is not a correct value. Valid values are: left, right")
            end
        end,

        SetDoorState = function(doorSide, open)
            local doorHandle = 0
            local heading = m.FinanceOffice3.Safe.doorHeadingL

            if doorSide:lower() == "left" then
                doorHandle = m.FinanceOffice3.Safe.GetDoorHandle(m.FinanceOffice3.currentSafeDoors.hashL)
                if open then heading -= 90.0 end
            elseif doorSide:lower() == "right" then
                doorHandle = m.FinanceOffice3.Safe.GetDoorHandle(m.FinanceOffice3.currentSafeDoors.hashR)
                heading -= 180
                if open then heading += 90.0 end
            end

            if doorHandle == 0 then
                IO.Warn(doorSide .. " safe door handle is 0")
                return
            end

            SetEntityHeading(doorHandle, heading)
        end,

        GetDoorHandle = function(doorHash)
            local timeout = 4
            local doorHandle = GetClosestObjectOfType(m.FinanceOffice3.Safe.Position.x, m.FinanceOffice3.Safe.Position.y, m.FinanceOffice3.Safe.Position.z, 5.0, doorHash, false, false, false)

            while doorHandle == 0 do
                Wait(25)
                doorHandle = GetClosestObjectOfType(m.FinanceOffice3.Safe.Position.x, m.FinanceOffice3.Safe.Position.y, m.FinanceOffice3.Safe.Position.z, 5.0, doorHash, false, false, false)
                timeout -= 1
                if timeout <= 0 then
                    break
                end
            end

            return doorHandle
        end
    },
    Swag = {
        Cash = {
            A = "cash_set_01", B = "cash_set_02", C = "cash_set_03", D = "cash_set_04", E = "cash_set_05",
            F = "cash_set_06", G = "cash_set_07", H = "cash_set_08", I = "cash_set_09", J = "cash_set_10",
            K = "cash_set_11", L = "cash_set_12", M = "cash_set_13", N = "cash_set_14", O = "cash_set_15",
            P = "cash_set_16", Q = "cash_set_17", R = "cash_set_18", S = "cash_set_19", T = "cash_set_20",
            U = "cash_set_21", V = "cash_set_22", W = "cash_set_23", X = "cash_set_24"
        },
        BoozeCigs = {A = "swag_booze_cigs", B = "swag_booze_cigs2", C = "swag_booze_cigs3"},
        Counterfeit = {A = "swag_counterfeit", B = "swag_counterfeit2", C = "swag_counterfeit3"},
        DrugBags = {A = "swag_drugbags", B = "swag_drugbags2", C = "swag_drugbags3"},
        DrugStatue = {A = "swag_drugstatue", B = "swag_drugstatue2", C = "swag_drugstatue3"},
        Electronic = {A = "swag_electronic", B = "swag_electronic2", C = "swag_electronic3"},
        FurCoats = {A = "swag_furcoats", B = "swag_furcoats2", C = "swag_furcoats3"},
        Gems = {A = "swag_gems", B = "swag_gems2", C = "swag_gems3"},
        Guns = {A = "swag_guns", B = "swag_guns2", C = "swag_guns3"},
        Ivory = {A = "swag_ivory", B = "swag_ivory2", C = "swag_ivory3"},
        Jewel = {A = "swag_jewelwatch", B = "swag_jewelwatch2", C = "swag_jewelwatch3"},
        Med = {A = "swag_med", B = "swag_med2", C = "swag_med3"},
        Painting = {A = "swag_art", B = "swag_art2", C = "swag_art3"},
        Pills = {A = "swag_pills", B = "swag_pills2", C = "swag_pills3"},
        Silver = {A = "swag_silver", B = "swag_silver2", C = "swag_silver3"},
        Enable = function(details, state, refresh)
            m.SetIplPropState(m.FinanceOffice3.currentInteriorId, details, state, refresh)
        end
    },
    Chairs = {
        off = "", on = "office_chairs",
        Set = function(chairs, refresh)
            m.FinanceOffice3.Chairs.Clear(false)
            if chairs ~= nil then
                m.SetIplPropState(m.FinanceOffice3.currentInteriorId, chairs, true, refresh)
            else
                if refresh then RefreshInterior(m.FinanceOffice3.currentInteriorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.FinanceOffice3.currentInteriorId, m.FinanceOffice3.Chairs.on, false, refresh)
        end
    },
    Booze = {
        off = "", on = "office_booze",
        Set = function(booze, refresh)
            m.FinanceOffice3.Booze.Clear(false)
            if booze ~= nil then
                m.SetIplPropState(m.FinanceOffice3.currentInteriorId, booze, true, refresh)
            else
                if refresh then RefreshInterior(m.FinanceOffice3.currentInteriorId) end
            end
        end,
        Clear = function(refresh)
            m.SetIplPropState(m.FinanceOffice3.currentInteriorId, m.FinanceOffice3.Booze.on, false, refresh)
        end
    },

    LoadDefault = function()
        m.FinanceOffice3.Style.Set(m.FinanceOffice3.Style.Theme.conservative)
        m.FinanceOffice3.Chairs.Set(m.FinanceOffice3.Chairs.on, true)
    end
}
