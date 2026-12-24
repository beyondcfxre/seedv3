--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local ImpoundTypes = ImpoundTypes

if MAP == 'gta5' then
    Pounds = {
        {
            type = ImpoundTypes.CAR,
            ped = {
                coords = vector4(408.61, -1625.47, 28.29, 232),
                model = `a_m_m_salton_01`
            },
            outCoords = {
                vec4(409.75, -1639.81, 29.29, 230.33),
                vec4(411.97, -1637.25, 29.29, 230.33),
                vec4(405.53, -1652.63, 28.53, 319.63)
            }
        },
        {
            type = ImpoundTypes.CAR,
            ped = {
                coords = vector4(-340.7, 266.88, 84.63, 232),
                model = `a_m_m_salton_01`
            },
            outCoords = {
                vec4(-340.05, 293.88, 85.48, 271.81),
                vec4(-340.05, 293.88, 85.48, 279.47)
            }
        },
        {
            type = ImpoundTypes.CAR,
            ped = {
                coords = vector4(-234.82, 6198.65, 30.94, 232),
                model = `a_m_m_socenlat_01`
            },
            outCoords = {
                vec4(-246.81, 6197.75, 30.49, 43.3)
            }
        },
        {
            type = ImpoundTypes.BOAT,
            ped = {
                coords = vector4(-738.67, -1400.43, 4.0, 232),
                model = `a_m_m_socenlat_01`
            },
            outCoords = {
                vec4(-738.33, -1381.51, 0.12, 137.85)
            }
        },
        {
            type = ImpoundTypes.BOAT,
            ped = {
                coords = vector4(1299.36, 4217.93, 32.91, 232),
                model = `a_m_m_socenlat_01`
            },
            outCoords = {
                vec4(1294.35, 4226.31, 29.86, 345.0)
            }
        },
        {
            type = ImpoundTypes.AIRCRAFT,
            ped = {
                coords = vector4(-1243.0, -3391.92, 12.94, 232),
                model = `a_m_m_salton_01`
            },
            outCoords = {
                vec4(-1272.27, -3382.46, 13.99, 330.25)
            }
        },
        {
            type = ImpoundTypes.AIRCRAFT,
            ped = {
                coords = vector4(1605.4, 3174.27, 39.85, 29),
                model = `a_m_m_socenlat_01`
            },
            outCoords = {
                vec4(1591.28, 3184.48, 40.53, 310.41)
            }
        }
    }
elseif MAP == 'london' then
    Pounds = {
        {
            type = ImpoundTypes.CAR,
            ped = {
                coords = vector4(-261.870, 1807.952, 5.036, 152.975),
                model = `a_m_m_salton_01`
            },
            outCoords = {
                vec4(-278.834, 1795.797, 5.069, 33.229),
                vec4(-271.344, 1792.305, 5.047, 208.809)
            }
        },
        {
            type = ImpoundTypes.CAR,
            ped = {
                coords = vector4(737.662, 2437.798, 4.364, 341.547),
                model = `a_m_m_salton_01`
            },
            outCoords = {
                vec4(757.930, 2447.672, 4.345, 233.035),
                vec4(786.797, 2509.007, 4.318, 59.444)
            }
        }
    }
end

if HAS_ASSET('map_hub') then
    table.insert(Pounds, {
        type = ImpoundTypes.CAR,
        ped = {
            coords = vector4(-152.42, -1175.42, 22.67, 232),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(-152.47, -1170.2, 22.7, 94.03),
            vec4(-147.52, -1162.01, 22.72, 0.45),
            vec4(-132.2, -1166.61, 22.72, 270.43),
            vec4(-132.51, -1178.78, 22.72, 272.42)
        }
    })
end

if HAS_ASSET('amb-roxwood-map') then
    table.insert(Pounds, {
        type = ImpoundTypes.AIRCRAFT,
        ped = {
            coords = vector4(-3095.905, 7202.205, 43.052, 110.979),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(-3122.129, 7171.277, 42.759, 104.949)
        }
    })
end

if HAS_ASSET('amb-roxwood-map2') then
    table.insert(Pounds, {
        type = ImpoundTypes.CAR,
        ped = {
            coords = vector4(-288.913, 7535.368, 5.186, 126.157),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(-296.792, 7532.924, 5.137, 105.568),
            vec4(-295.892, 7523.985, 5.137, 100.906),
            vec4(-293.571, 7515.477, 5.137, 98.655)
        }
    })
end

if HAS_ASSET('uj_cayoPerico') then
    table.insert(Pounds, {
        type = ImpoundTypes.CAR,
        isCayo = true,
        ped = {
            coords = vector4(5012.63, -5199.72, 1.52, 232),
            model = `a_m_m_socenlat_01`
        },
        outCoords = {
            vec4(5012.53, -5188.79, 2.52, 307.24)
        }
    })

    table.insert(Pounds, {
        type = ImpoundTypes.AIRCRAFT,
        isCayo = true,
        ped = {
            coords = vector4(4455.93, -4475.93, 3.30, 232),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(4489.74, -4491.75, 4.2, 110.8)
        }
    })

    table.insert(Pounds, {
        type = ImpoundTypes.BOAT,
        isCayo = true,
        ped = {
            coords = vector4(4948.9, -5154.39, 1.39, 232),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(4926.756, -5158.710, 1.0, 70.0)
        }
    })
end

if HAS_ASSET('agea59_archippelles') then
    table.insert(Pounds, {
        type = ImpoundTypes.BOAT,
        isCayo = true,
        ped = {
            coords = vector4(-13271.693, 2359.331, 0.983, 313.449),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(-13278.994, 2371.808, 0.640, 156.273)
        }
    })

    table.insert(Pounds, {
        type = ImpoundTypes.BOAT,
        isCayo = true,
        ped = {
            coords = vector4(-11168.307, 1864.846, 1.319, 135.074),
            model = `a_m_m_salton_01`
        },
        outCoords = {
            vec4(-11208.526, 1822.383, 0.309, 324.091)
        }
    })

    table.insert(Pounds, {
        type = ImpoundTypes.AIRCRAFT,
        ped = {
            coords = vector4(-12321.868, 2889.725, 2.372, 0.754),
            model = `a_m_m_socenlat_01`
        },
        outCoords = {
            vec4(-12321.057, 2918.698, 2.248, 271.153)
        }
    })
end

if CHECK_SERVER(eServerType.HURRICANE) then
    table.insert(Pounds, {
        type = ImpoundTypes.CAR,
        ped = {
            coords = vec4(1644.021, 3820.809, 34.123, 223.031),
            model = `a_m_m_socenlat_01`
        },
        outCoords = {
            vec4(1646.613, 3814.904, 34.106, 134.707)
        }
    })
else
    table.insert(Pounds, {
        type = ImpoundTypes.CAR,
        ped = {
            coords = vector4(1651.38, 3804.84, 37.65, 232),
            model = `a_m_m_socenlat_01`
        },
        outCoords = {
            vec4(1672.528, 3822.466, 33.915, 310.598)
        }
    })
end

if CHECK_SERVER_ID("unity_legacy") then
    table.insert(Pounds, {
        type = ImpoundTypes.CAR,
        ped = {
            coords = vector4(-13168.144, 2549.160, 2.172, 333.543),
            model = `a_m_m_socenlat_01`
        },
        outCoords = {
            vec4(-13158.427, 2544.201, 1.546, 332.625)
        }
    })
end
