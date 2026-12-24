--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')
local CFG = {}

local ShopBrands = ShopBrands

CFG.DefaultPrice = 500

CFG.Multiplier = CHECK_SERVER(eServerType.HURRICANE) and 2.0 or 1.0

CFG.SimpleCitizenBrands = true

CFG.ShopBrandsInfo = {
    [ShopBrands.BINCO] = {
        name = 'Binco',
        citizen = true,
        blip = { sprite = 73, name = 'Magasin de vêtements' },
        blipInfo = {
            title = 'Binco',
            dict = 'blip_infos',
            tex = 'binco',
            rating = 3.5,
            content = {
                {
                    type = 'header',
                    leftText = 'Magasin de vêtements',
                    rightText = 'Moyen de gamme'
                },
                {
                    type = 'text',
                    leftText = 'Styles variés.',
                },
            }
        },
        sellerNpcModels = { `s_f_y_shop_mid`, `s_f_m_sweatshop_01` }
    },
    [ShopBrands.SUBURBAN] = {
        name = 'Suburban',
        citizen = true,
        blip = { sprite = 73, name = 'Magasin de vêtements' },
        blipInfo = {
            title = 'Suburban',
            dict = 'blip_infos',
            tex = 'suburban',
            rating = 4,
            content = {
                {
                    type = 'header',
                    leftText = 'Magasin de vêtements',
                    rightText = 'Streetwear, sports...'
                },
                {
                    type = 'text',
                    leftText = 'Jeans déchirés street et sweats à capuche.',
                },
            }
        },
        sellerNpcModels = { `a_f_y_rurmeth_01`, `g_f_y_vagos_01` }
    },
    [ShopBrands.PONSONBYS] = {
        name = 'Ponsonbys',
        citizen = true,
        blip = { sprite = 73, name = 'Magasin de vêtements' },
        blipInfo = {
            title = 'Ponsonbys',
            dict = 'blip_infos',
            tex = 'ponsonbys',
            rating = 5,
            content = {
                {
                    type = 'header',
                    leftText = 'Magasin de vêtements',
                    rightText = 'Haut de gamme'
                },
                {
                    type = 'text',
                    leftText = 'Pièces de créateurs et finitions raffinées.',
                }
            }
        },
        sellerNpcModels = { `s_f_m_shop_high` }
    },
    [ShopBrands.DISCOUNT] = {
        name = 'Discount',
        citizen = true,
        blip = { sprite = 73, name = 'Magasin de vêtements' },
        blipInfo = {
            title = 'Discount',
            dict = 'blip_infos',
            tex = 'discount',
            rating = 3,
            content = {
                {
                    type = 'header',
                    leftText = 'Magasin de vêtements',
                    rightText = 'Bas de gamme'
                },
                {
                    type = 'text',
                    leftText = "Juste ce qu'il te faut.",
                }
            }
        },
        sellerNpcModels = { `s_f_y_shop_low`, `s_f_y_sweatshop_01` }
    },
    [ShopBrands.MASK] = {
        name = 'Masque',
        blip = { sprite = 362, name = 'Magasin de masques' },
        sellerNpcModels = { `s_m_y_shop_mask` }
    },
    [ShopBrands.POLICE] = {
        name = 'Police',
        blip = nil,
        sellerNpcModels = { `a_f_m_ktown_01` }
    },
    [ShopBrands.CAYO_PERICO] = {
        name = 'Cayo Vêtements',
        citizen = true,
        blip = { sprite = 73, name = 'Magasin de vêtements' },
        sellerNpcModels = { `a_f_m_ktown_01` }
    },
    [ShopBrands.JEWELRY] = {
        name = 'Bijouterie',
        visualRedirectToBrand = MAP == 'london' and ShopBrands.SUBURBAN,
        blip = { sprite = 617, name = 'Bijouterie' },
        sellerNpcModels = { `s_f_m_shop_high` }
    },
    [ShopBrands.BLACKMARKET] = {
        name = 'BlackMarket',
        blip = nil,
        sellerNpcModels = { `csb_chin_goon` }
    },
    [ShopBrands.AMBULANCE] = {
        name = 'Ambulance',
        blip = nil,
        sellerNpcModels = { `a_f_m_ktown_01` }
    },
    [ShopBrands.FIREFIGHTER] = {
        name = 'Firefighter',
        blip = nil,
        sellerNpcModels = { `a_f_m_ktown_01` }
    }
}

if MAP == 'gta5' then
    CFG.ShopSpots = {
        {
            brand = ShopBrands.BINCO,
            coords = vec3(427.863, -800.754, 28.481),
            npcCoords = vec4(427.156, -806.302, 28.491, 93.860)
        },
        {
            brand = ShopBrands.BINCO,
            coords = vec3(-828.970, -1074.464, 10.328),
            npcCoords = vec4(-823.257, -1072.200, 10.328, 213.123)
        },
        {
            brand = ShopBrands.DISCOUNT,
            coords = vec3(11.053, 6514.565, 30.878),
            npcCoords = vec4(5.871, 6511.413, 30.878, 43.654)
        },
        {
            brand = ShopBrands.DISCOUNT,
            coords = vec3(1696.063, 4828.885, 41.063),
            npcCoords = vec4(1695.380, 4822.973, 41.063, 98.254)
        },
        {
            brand = ShopBrands.DISCOUNT,
            coords = vec3(1191.136, 2712.703, 37.223),
            npcCoords = vec4(1196.638, 2711.664, 37.223, 178.993)
        },
        {
            brand = ShopBrands.DISCOUNT,
            coords = vec3(-1107.553, 2709.180, 18.108),
            npcCoords = vec4(-1102.406, 2711.606, 18.108, 218.709)
        }
    }

    if not CHECK_SERVER_ID("hurricane") and not CHECK_SERVER_ID("hurricane_fa") then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.JEWELRY,
            coords = vec3(-628.101, -230.930, 37.057),
            npcCoords = vec4(-622.046, -232.003, 37.057, 126.736),
            radius = 1.5
        })
    end

    if HAS_ASSET('soloty-long-beach') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.MASK,
            coords = vec3(-1319.881, -1327.175, 3.729),
            npcCoords = vec4(-1318.478, -1325.132, 3.749, 113.377)
        })
    else
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.MASK,
            coords = vec3(-1338.33, -1278.31, 3.85),
            npcCoords = vec4(-1336.78, -1277.04, 3.89, 135.0)
        })
    end

    if HAS_ASSET('cfx-fm-ponsonbys') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-706.14, -159.13, 36.42),
            npcCoords = vec4(-708.026, -150.511, 36.415, 137.368)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-161.24, -296.18, 38.73),
            npcCoords = vec4(-166.502, -303.013, 38.733, 264.864)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-1454.89, -242.72, 48.79),
            npcCoords = vec4(-1447.366, -238.549, 48.816, 53.716)
        })
    elseif HAS_ASSET('cfx-gabz-ponsonbys') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-706.14, -159.13, 36.42),
            npcCoords = vec4(-706.507, -150.878, 36.415, 118.791)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-161.24, -296.18, 38.73),
            npcCoords = vec4(-167.204, -301.787, 38.733, 253.071)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-1454.89, -242.72, 48.79),
            npcCoords = vec4(-1447.524, -239.723, 48.818, 50.796)
        })
    else
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-708.744, -160.158, 36.415),
            npcCoords = vec4(-708.828, -151.787, 36.415, 115.128)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-159.571, -296.478, 38.733),
            npcCoords = vec4(-165.004, -302.963, 38.733, 245.363)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.PONSONBYS,
            coords = vec3(-1456.961, -241.482, 48.806),
            npcCoords = vec4(-1448.774, -237.949, 48.813, 48.294)
        })
    end

    if HAS_ASSET('FavelasGM') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.BINCO,
            coords = vec3(2571.583, 3904.646, 65.303),
            npcCoords = vec4(2568.412, 3901.521, 65.303, 50.072)
        })
    end

    if HAS_ASSET('hc_agea59_cayo_perico_village_1') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.BINCO,
            coords = vec3(5130.952, -5089.588, 1.462),
            npcCoords = vec4(5142.150, -5093.459, 1.462, 92.165)
        })
    end

    if HAS_ASSET('soloty-long-beach') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.BINCO,
            coords = vec3(-1112.458, -1599.735, 4.857),
            npcCoords = vec4(-1114.248, -1593.859, 4.857, 305.143)
        })
    end

    if HAS_ASSET('agea59_archippelles') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.BINCO,
            coords = vec3(-12933.275, 2928.111, 2.205),
            npcCoords = vec4(-12939.648, 2930.711, 2.205, 357.555)
        })
    end

    if HAS_ASSET('uj_cayoPerico') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.CAYO_PERICO,
            coords = vec3(4507.783, -4515.933, 3.125),
            npcCoords = vec4(4508.083, -4517.843, 3.166, 335.258)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.MASK,
            coords = vec3(4495.93, -4523.39, 3.41),
            npcCoords = vec4(4495.93, -4523.39, 3.41, -1.49),
            radius = 1.5
        })
    end

    if HAS_ASSET('cfx-fm-suburban') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(120.465, -222.183, 53.558),
            npcCoords = vec4(129.918, -218.261, 53.583, 38.083)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-3175.432, 1045.738, 19.863),
            npcCoords = vec4(-3165.930, 1048.785, 19.888, 40.493)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-1190.198, -772.812, 16.329),
            npcCoords = vec4(-1199.547, -770.540, 16.340, 178.976)
        })
    elseif HAS_ASSET('cfx-gabz-suburban') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(125.01, -224.23, 53.56),
            npcCoords = vec4(123.145, -212.377, 53.558, 250.068)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(614.54, 2763.34, 41.08),
            npcCoords = vec4(621.326, 2753.296, 41.088, 95.478)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-3171.5, 1043.38, 19.85),
            npcCoords = vec4(-3172.612, 1055.344, 19.863, 247.934)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-1192.21, -767.71, 16.33),
            npcCoords = vec4(-1197.287, -779.103, 16.330, 34.794)
        })
    else
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(121.540, -225.214, 53.558),
            npcCoords = vec4(127.447, -223.331, 53.558, 79.867)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(617.525, 2766.466, 41.088),
            npcCoords = vec4(612.846, 2761.841, 41.088, 279.306)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-3175.389, 1042.218, 19.863),
            npcCoords = vec4(-3168.981, 1043.649, 19.863, 66.721)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-1188.376, -769.131, 16.326),
            npcCoords = vec4(-1194.589, -767.284, 16.316, 214.773)
        })
    end

    if HAS_ASSET('cfx_gn_sandy_stripmall') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.BINCO,
            coords = vec3(1780.685, 3643.311, 33.888),
            npcCoords = vec4(1782.547, 3637.629, 33.888, 123.628)
        })
    end

    if HAS_ASSET('amb-roxwood-map') then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.DISCOUNT,
            coords = vec3(-332.98, 7208.72, 5.80),
            npcCoords = vec4(-343.76, 7217.02, 5.80, -95.17)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.MASK,
            coords = vec3(-282.16, 7163.18, 5.41),
            npcCoords = vec4(-282.16, 7163.18, 5.41, 89.22)
        })
    end

    if CHECK_SERVER(eServerType.HURRICANE) then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-7.182, -1546.287, 28.249),
            npcCoords = vec4(-14.215, -1554.019, 28.249, 5.687)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(1873.158, 3805.324, 31.693),
            npcCoords = vec4(1873.897, 3808.252, 31.693, 123.382)
        })
    elseif not CHECK_SERVER_ID("unity_legacy") then
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.DISCOUNT,
            coords = vec3(72.09, -1398.74, 28.36),
            npcCoords = vec4(73.80, -1392.93, 28.37, -88.0)
        })
    else
        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.MASK,
            coords = vec3(910.98, 3644.74, 31.68),
            npcCoords = vec4(910.98, 3644.74, 31.68, -176.40)
        })

        table.insert(CFG.ShopSpots, {
            brand = ShopBrands.MASK,
            coords = vec3(-12955.325, 2965.112, 2.168),
            npcCoords = vec4(-12955.325, 2965.112, 2.168, 215.420)
        })
    end
elseif MAP == 'london' then
    CFG.ShopSpots = {
        {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(1453.06, 1845.04, 4.27),
            npcCoords = vec4(1466.110, 1847.547, 4.269, -174.80),
        },
        {
            brand = ShopBrands.MASK,
            coords = vec3(1477.09, 1839.30, 4.27),
            npcCoords = vec4(1478.63, 1837.98, 4.27, 61.99),
            radius = 1.5
        },
        {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(-752.030, 1825.177, 5.935),
            npcCoords = vec4(-760.676, 1815.076, 5.929, 44.407),
        },
        {
            brand = ShopBrands.MASK,
            coords = vec3(-774.963, 1813.924, 5.920),
            npcCoords = vec4(-776.471, 1814.393, 5.918, 283.822),
            radius = 1.5
        },
        {
            brand = ShopBrands.SUBURBAN,
            coords = vec3(75.339, -795.757, 4.386),
            npcCoords = vec4(83.842, -804.788, 4.386, 128.971),
        },
        {
            brand = ShopBrands.MASK,
            coords = vec3(83.153, -818.027, 4.386),
            npcCoords = vec4(83.360, -820.421, 4.386, 4.411),
            radius = 1.5
        }
    }
end

CFG.OutfitBenefitPercentage = 0.1
CFG.RegisterOutfitPrice = 1000
CFG.MaxPersonalOutfits = { default = 20, vip = 30, ['vip+'] = 35, mvp = 40, elite = 50, prestige = 60 }

m:CFG(CFG)
