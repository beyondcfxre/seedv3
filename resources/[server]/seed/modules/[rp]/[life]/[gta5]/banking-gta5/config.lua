--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.PersonalAccountCreationPrice = 500
CFG.SocietyAccountCreationPrice = 5000

if CHECK_SERVER_ID("hurricane") then
    CFG.MaxOperationAmountLimit = true
    CFG.MaxOperationAmountOnDay = {
        BankTransfer = 500000,
        BankDeposit = 2500
    }
else
    CFG.MaxOperationAmountLimit = false
    CFG.MaxOperationAmountOnDay = {
        BankTransfer = 0,
        BankDeposit = 0
    }
end

CFG.AtmModels = {
    `prop_atm_01`,
    `prop_atm_02`,
    `prop_atm_03`,
    `prop_fleeca_atm`,
}

CFG.ObjectsToFreeze = {
    { model = `prop_off_chair_01`, coords = vec3(253.717, 207.710, 106.287) },
    { model = `prop_off_chair_01`, coords = vec3(248.103, 209.829, 106.287) }
}

if MAP == 'gta5' then
    CFG.Banks = {
        {
            isMain = true,
            coords = vec3(249.13, 217.77, 106.27),
            advisors = {
                { coords = vec3(253.717, 207.710, 106.287), heading = 337.918, model = `a_m_y_business_03` },
                { coords = vec3(248.103, 209.829, 106.287), heading = 336.643 }
            }
        },
        {
            coords = vec3(150.05, -1040.09, 29.37),
            advisors = {
                { coords = vec3(149.36, -1042.44, 29.36), heading = 341.03 }
            }
        },
        {
            coords = vec3(314.54, -278.030, 54.15),
            advisors = {
                { coords = vec3(313.62, -280.81, 54.15), heading = 340.15 }
            }
        },
        {
            coords = vec3(-2963.88, 482.95, 15.68),
            advisors = {
                { coords = vec3(-2960.86, 482.94, 15.68), heading = 87.87 }
            }
        },
        {
            coords = vec3(-1212.99, -330.0, 37.77),
            advisors = {
                { coords = vec3(-1211.7, -332.36, 37.77), heading = 19.84 }
            }
        },
        {
            coords = vec3(-350.7, -49.09, 49.03),
            advisors = {
                { coords = vec3(-351.47, -51.76, 49.03), heading = 342.99 }
            }
        },
        {
            coords = vec3(-113.79, 6469.42, 31.62),
            advisors = {
                { coords = vec3(-110.715, 6469.957, 31.634), heading = 224.728 }
            }
        }
    }

    if HAS_ASSET('kiiya_r68_bank_p') then
        table.insert(CFG.Banks, {
            coords = vec3(982.777, 2658.364, 40.463),
            advisors = {
                { coords = vec3(985.885, 2647.509, 39.718), heading = 357.75 }
            }
        })
    else
        table.insert(CFG.Banks, {
            coords = vec3(1175.04, 2705.88, 38.09),
            advisors = {
                { coords = vec3(1174.92, 2708.2, 38.08), heading = 175.75 }
            }
        })
    end

    if HAS_ASSET('amb-roxwood-map') then
        table.insert(CFG.Banks, {
            coords = vec3(-481.045, 7444.148, 8.307),
            advisors = {
                { coords = vec3(-481.045, 7444.148, 8.307), heading = 270.596 }
            }
        })
    end

    if HAS_ASSET('amb-roxwood-map2') then
        table.insert(CFG.Banks, {
            coords = vec3(-2831.006, 6228.408, 8.770),
            advisors = {
                { coords = vec3(-2831.562, 6229.866, 9.770), heading = 106.297 }
            }
        })
    end

    if HAS_ASSET('soloty-long-beach') then
        table.insert(CFG.Banks, {
            coords = vec3(-1261.846, -1130.100, 5.453),
            advisors = {
                { coords = vec3(-1257.349, -1131.942, 6.481), heading = 14.56 }
            }
        })
    end

    if HAS_ASSET('cfx_gn_sandy_stripmall') then
        table.insert(CFG.Banks, {
            coords = vec3(1734.230, 3631.642, 35.464),
            advisors = {
                { coords = vec3(1734.230, 3631.642, 35.464), heading = 299.294 }
            }
        })
    end
elseif MAP == 'london' then
    CFG.Banks = {
        {
            isMain = true,
            coords = vec3(-337.66, 1596.25, 7.92),
            advisors = {
                { coords = vec3(-349.06, 1602.16, 7.92), heading = 177.34 },
                { coords = vec3(-351.78, 1602.06, 7.92), heading = 177.34 },
                { coords = vec3(-350.84, 1591.86, 7.92), heading = -2.19 },
                { coords = vec3(-354.24, 1591.94, 7.92), heading = -2.19 },
                { coords = vec3(-353.71, 1602.21, 7.92), heading = 177.34 }
            }
        },
        {
            coords = vec3(-993.14, -26.27, 6.89),
            advisors = {
                { coords = vec3(-994.16, -29.73, 6.89), heading = -82.35 }
            }
        },
        {
            coords = vec3(1059.94, 1108.16, 5.44),
            advisors = {
                { coords = vec3(1063.40, 1109.05, 5.44), heading = 41.42 }
            }
        }
    }
else
    CFG.Banks = {}
end

Modules.Get("banking-gta5"):CFG(CFG)
