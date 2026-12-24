--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')
local CFG <const> = {}

CFG.GuardsRespawnDelay = 5 * 60
CFG.PrisonMealDelay = 1 * 60 * 60

CFG.PrisonPeds = {
    { model = `s_m_m_prisguard_01`, coords = vec3(1835.88, 2586.38, 44.89), heading = 348.67, defaultComp = true, jailer = true },
    { model = `s_m_y_chef_01`, coords = vec3(1672.02, 2470.74, 44.55), heading = 267.38, defaultComp = true, chef = true },
    { model = `s_m_m_prisguard_01`, coords = vec3(1840.18, 2583.76, 44.89), heading = 275.09, scenarioName = 'WORLD_HUMAN_COP_IDLES' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1830.67, 2592.49, 44.89), heading = 268.82, scenarioName = 'WORLD_HUMAN_COP_IDLES' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1825.0, 2596.15, 44.89), heading = 176.06, scenarioName = 'WORLD_HUMAN_COP_IDLES' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1798.52, 2596.26, 44.76), heading = 181.76, scenarioName = 'WORLD_HUMAN_COP_IDLES' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1780.62, 2597.76, 44.17), heading = 221.73, scenarioName = 'PROP_HUMAN_SEAT_CHAIR' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1787.38, 2560.09, 44.07), heading = 135.65, scenarioName = 'PROP_HUMAN_SEAT_CHAIR' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1787.25, 2561.19, 44.07), heading = 76.28, scenarioName = 'PROP_HUMAN_SEAT_CHAIR' },
    { model = `s_m_m_prisguard_01`, coords = vec3(1775.81, 2553.75, 44.56), heading = 94.77, scenarioName = 'WORLD_HUMAN_COP_IDLES' }
}

CFG.Intake = {
    route = {
        vec3(1836.04, 2590.33, 45.89),
        vec3(1842.16, 2590.33, 45.89),
        vec3(1842.26, 2573.09, 45.89),
        vec3(1843.47, 2573.1, 45.89),
        vec3(1843.5, 2570.21, 45.89),
        vec3(1843.4, 2572.98, 45.98),
        vec3(1842.45, 2572.89, 45.89),
        vec3(1842.35, 2594.21, 45.89),
        vec3(1817.5, 2594.45, 45.89),
        vec3(1781.7, 2593.71, 45.66),
        vec3(1781.87, 2570.85, 45.66),
        vec3(1785.14, 2552.26, 45.57),
        vec3(1761.22, 2552.44, 45.56)
    },
    lockerStop = 5,
    guideModel = 'S_M_Y_PrisMuscl_01',
    guideCoords = vec4(1764.1, 2566.22, 44.51, 179.8),
    guideRoute = {
        vec3(1759.31, 2552.65, 45.56)
    }
}

CFG.BollingBrokeCoords = {
    vec2(1822.3133544922, 2473.8684082031),
    vec2(1824.2153320312, 2473.03125),
    vec2(1825.9814453125, 2473.7121582031),
    vec2(1826.8953857422, 2475.4458007812),
    vec2(1826.1925048828, 2477.3742675781),
    vec2(1824.3311767578, 2478.2409667969),
    vec2(1823.7042236328, 2479.1940917969),
    vec2(1816.0162353516, 2532.197265625),
    vec2(1817.9735107422, 2566.9877929688),
    vec2(1818.4638671875, 2579.8801269531),
    vec2(1825.8323974609, 2580.3156738281),
    vec2(1825.8359375, 2591.2351074219),
    vec2(1818.8739013672, 2591.3884277344),
    vec2(1818.4465332031, 2612.7097167969),
    vec2(1826.7869873047, 2612.3706054688),
    vec2(1821.3267822266, 2618.2358398438),
    vec2(1822.6849365234, 2618.8686523438),
    vec2(1824.6993408203, 2618.7399902344),
    vec2(1826.1646728516, 2620.0163574219),
    vec2(1826.42578125, 2621.912109375),
    vec2(1824.9881591797, 2623.5397949219),
    vec2(1823.0666503906, 2623.7080078125),
    vec2(1822.3590087891, 2624.5778808594),
    vec2(1847.2653808594, 2696.126953125),
    vec2(1848.0158691406, 2697.0786132812),
    vec2(1849.9674072266, 2697.2524414062),
    vec2(1851.2391357422, 2698.7980957031),
    vec2(1851.1594238281, 2700.751953125),
    vec2(1849.5859375, 2702.0915527344),
    vec2(1847.541015625, 2701.912109375),
    vec2(1845.8109130859, 2701.6496582031),
    vec2(1835.7237548828, 2710.9604492188),
    vec2(1777.2872314453, 2758.6708984375),
    vec2(1774.4107666016, 2759.4384765625),
    vec2(1775.1450195312, 2761.1586914062),
    vec2(1775.822265625, 2763.1623535156),
    vec2(1774.7821044922, 2764.8779296875),
    vec2(1773.1062011719, 2765.4301757812),
    vec2(1771.14453125, 2764.4538574219),
    vec2(1770.61328125, 2762.47265625),
    vec2(1652.2186279297, 2757.8354492188),
    vec2(1651.3898925781, 2759.8259277344),
    vec2(1649.5477294922, 2760.6313476562),
    vec2(1647.6813964844, 2760.0554199219),
    vec2(1646.8265380859, 2758.1713867188),
    vec2(1647.5255126953, 2756.2668457031),
    vec2(1648.451171875, 2754.6162109375),
    vec2(1587.8907470703, 2695.8745117188),
    vec2(1573.0344238281, 2681.2687988281),
    vec2(1571.9085693359, 2681.8278808594),
    vec2(1570.3271484375, 2682.9221191406),
    vec2(1568.3684082031, 2682.5363769531),
    vec2(1567.1997070312, 2681.0427246094),
    vec2(1567.5231933594, 2678.9711914062),
    vec2(1569.2041015625, 2677.7954101562),
    vec2(1568.9378662109, 2675.7470703125),
    vec2(1565.7213134766, 2667.3469238281),
    vec2(1536.7613525391, 2588.5061035156),
    vec2(1535.7375488281, 2587.7219238281),
    vec2(1533.7684326172, 2587.7219238281),
    vec2(1532.3720703125, 2586.2741699219),
    vec2(1532.2697753906, 2584.439453125),
    vec2(1533.7270507812, 2582.8679199219),
    vec2(1535.7788085938, 2582.8679199219),
    vec2(1536.8250732422, 2582.9697265625),
    vec2(1538.3292236328, 2563.6389160156),
    vec2(1541.7984619141, 2472.7495117188),
    vec2(1540.5423583984, 2472.1518554688),
    vec2(1538.8345947266, 2471.5224609375),
    vec2(1538.0358886719, 2469.6953125),
    vec2(1538.6126708984, 2467.8259277344),
    vec2(1540.4731445312, 2466.9587402344),
    vec2(1542.4007568359, 2467.6604003906),
    vec2(1544.1561279297, 2467.3464355469),
    vec2(1654.9141845703, 2397.6088867188),
    vec2(1656.7196044922, 2396.9260253906),
    vec2(1656.6574707031, 2395.8525390625),
    vec2(1656.5118408203, 2393.8449707031),
    vec2(1657.8354492188, 2392.3315429688),
    vec2(1659.7717285156, 2392.0620117188),
    vec2(1661.3435058594, 2393.3801269531),
    vec2(1661.5234375, 2395.423828125),
    vec2(1661.5706787109, 2397.0024414062),
    vec2(1758.3393554688, 2411.7646484375),
    vec2(1758.9345703125, 2410.2399902344),
    vec2(1759.7635498047, 2408.443359375),
    vec2(1761.6656494141, 2407.7922363281),
    vec2(1763.4801025391, 2408.5297851562),
    vec2(1764.1799316406, 2410.4572753906),
    vec2(1763.3125, 2412.3178710938),
    vec2(1763.6575927734, 2413.689453125),
    vec2(1821.6533203125, 2474.4289550781)
}

if CHECK_SERVER_ID("hurricane") then
    CFG.Guards = {
        { model = `s_m_m_prisguard_01`, coords = vec3(1819.85, 2621.56, 61.91), heading = 86.65 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1845.0, 2699.2, 61.93), heading = 93.09 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1772.3, 2758.98, 61.86), heading = 169.21 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1650.96, 2754.47, 61.85), heading = 200.47 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1573.04, 2678.13, 61.7), heading = 235.0 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1538.59, 2585.36, 61.66), heading = 272.13 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1544.33, 2471.06, 61.68), heading = 287.46 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1659.29, 2398.53, 61.68), heading = 357.05 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1759.79, 2413.83, 61.68), heading = 21.79 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1820.61, 2477.16, 61.66), heading = 63.17 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1690.5, 2635.05, 53.98), heading = 249.53 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1736.81, 2567.98, 59.02), heading = 177.52 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1690.14, 2550.73, 53.98), heading = 87.67 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1736.7, 2647.09, 59.02), heading = 358.94 }
    }
else
    CFG.Guards = {
        { model = `s_m_m_prisguard_01`, coords = vec3(1819.85, 2621.56, 61.91), heading = 86.65 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1845.0, 2699.2, 61.93), heading = 93.09 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1772.3, 2758.98, 61.86), heading = 169.21 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1650.96, 2754.47, 61.85), heading = 200.47 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1573.04, 2678.13, 61.7), heading = 235.0 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1538.59, 2585.36, 61.66), heading = 272.13 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1544.33, 2471.06, 61.68), heading = 287.46 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1659.29, 2398.53, 61.68), heading = 357.05 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1759.79, 2413.83, 61.68), heading = 21.79 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1820.61, 2477.16, 61.66), heading = 63.17 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1690.5, 2635.05, 53.98), heading = 249.53 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1736.81, 2567.98, 59.02), heading = 177.52 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1690.14, 2550.73, 53.98), heading = 87.67 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1736.7, 2647.09, 59.02), heading = 358.94 },
        { model = `s_m_m_prisguard_01`, coords = vec3(1746.09, 2523.4, 44.51), heading = 82.48, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1695.53, 2515.37, 44.51), heading = 67.58, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1627.11, 2537.17, 44.51), heading = 278.52, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1757.32, 2665.12, 44.51), heading = 170.61, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1706.87, 2663.47, 44.51), heading = 98.6, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1664.61, 2652.49, 44.51), heading = 231.2, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1619.07, 2610.6, 44.51), heading = 313.91, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1619.94, 2586.44, 44.51), heading = 228.38, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1645.26, 2585.36, 44.51), heading = 358.26, grounded = true },
        { model = `s_m_m_prisguard_01`, coords = vec3(1621.52, 2654.23, 44.51), heading = 205.7, grounded = true }
    }
end

CFG.BolingbrokeArea = CFG.BolingbrokeArea or CFG.BollingBrokeCoords

CFG.Works = {
    ['broom'] = {
        label = 'Balayage',
        dialogues = {
            ['work-info'] = 'Allez prend ce balai et va tout me nettoyer'
        },
        boss = {
            name = 'Michael',
            model = `g_m_y_mexgoon_02`,
            coords = vec3(1712.75, 2524.55, 44.56),
            heading = 214.93,
            defaultComp = true,
            scenarioName = 'WORLD_HUMAN_LEANING'
        },
        mudsInfo = {
            respawnDelay = 30 * 1000,
            coords = {
                vec3(1707.298218, 2559.447510, 44.564899),
                vec3(1730.887085, 2542.249023, 44.564880),
                vec3(1707.757324, 2517.784912, 44.564877),
                vec3(1681.094727, 2522.250732, 44.564877),
                vec3(1625.348267, 2534.552734, 44.564842),
                vec3(1627.250366, 2505.492188, 44.564896),
                vec3(1658.427490, 2493.680176, 44.564896),
                vec3(1659.563477, 2544.741211, 44.568398),
                vec3(1613.909424, 2548.890625, 44.564899)
            }
        }
    },
    ['kitchen'] = {
        label = 'Cuisine',
        dialogues = {
            ['work-info'] = 'Va servir des plats à ces prisonniers et dépêche toi !'
        },
        boss = {
            name = 'Douglas',
            model = `s_m_y_chef_01`,
            coords = vec3(1671.37, 2487.91, 44.57),
            heading = 18.93,
            defaultComp = true,
            scenarioName = 'WORLD_HUMAN_CLIPBOARD'
        },
        missions = {
            {
                id = 'take_plate',
                text = 'Objectif : ~y~Prenez une assiette~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour prendre une assiette',
                coords = vec3(1667.95, 2485.2, 44.8),
                heading = 0.0
            },
            {
                id = 'cook',
                text = 'Objectif : ~y~Cuisinez le plat~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour cuisiner',
                coords = vec3(1671.02, 2477.35, 44.8),
                heading = 177.21
            },
            {
                id = 'serve_dish',
                text = 'Objectif : ~y~Servez le plat~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour servir le plat',
                coords = vec3(1667.59, 2469.13, 44.8),
                heading = 176.63
            }
        }
    },
    ['tailoring'] = {
        label = 'Couturerie',
        dialogues = {
            ['work-info'] = 'Maintenant va recoudre nos vêtements'
        },
        boss = {
            name = 'Anna',
            model = `cs_guadalope`,
            coords = vec3(1724.85, 2581.41, 50.88),
            heading = 29.32,
            defaultComp = true,
            scenarioName = 'WORLD_HUMAN_CLIPBOARD'
        },
        missions = {
            {
                id = 'take_materials',
                text = 'Objectif : ~y~Allez chercher le tissu~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour prendre le tissu',
                coords = vec3(1720.27, 2587.49, 51.08),
                heading = 90.0
            },
            {
                id = 'craft_patron',
                text = 'Objectif : ~y~Fabriquez le patron~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour prendre les matériaux',
                coords = vec3(1735.36, 2578.18, 51.08),
                heading = 82.5
            },
            {
                id = 'craft_fabric',
                text = 'Objectif : ~y~Fabriquez à votre atelier~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour fabriquer',
                coords = vec3(1724.73, 2566.54, 51.08),
                heading = -96.69
            }
        }
    },
    ['factory'] = {
        label = 'Usine',
        dialogues = {
            ['work-info'] = 'Répare moi ces outils avec les machines de la salle'
        },
        boss = {
            name = 'Bruce',
            model = `a_m_m_skidrow_01`,
            coords = vec3(1754.82, 2568.2, 44.57),
            heading = 193.18,
            defaultComp = true,
            scenarioName = 'WORLD_HUMAN_CLIPBOARD'
        },
        missions = {
            {
                id = 'study',
                text = 'Objectif : ~y~Étudiez les plans~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour étudier les plans',
                coords = vec3(1746.14, 2580.84, 44.88),
                heading = -2.5
            },
            {
                id = 'take_materials',
                text = 'Objectif : ~y~Allez chercher les matériaux dans l\'entrepôt~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour prendre les matériaux',
                coords = vec3(1733.29, 2599.12, 44.88),
                heading = -0.5
            },
            {
                id = 'craft',
                text = 'Objectif : ~y~Fabriquez à votre atelier~s~',
                helpText = 'Appuyez sur ~INPUT_CONTEXT~ pour fabriquer',
                coords = vec3(1738.86, 2581.85, 44.88),
                heading = 86.22
            }
        }
    }
}

CFG.PrisonerOutfit = {
    ['male'] = {
        ['face'] = 0, ['faceTexture'] = 0,
        ['mask'] = 0, ['maskTexture'] = 0,
        ['torso'] = 1, ['torsoTexture'] = 0,
        ['legs'] = 'mp_m_tuner:1', ['legsTexture'] = 2,
        ['bag'] = 0, ['bagTexture'] = 0,
        ['shoes'] = 7, ['shoesTexture'] = 0,
        ['accessory'] = 0, ['accessoryTexture'] = 0,
        ['undershirt'] = 15, ['undershirtTexture'] = 0,
        ['decal'] = 'mp_m_tuner:26', ['decalTexture'] = 0,
        ['torso2'] = 'mp_m_tuner:1', ['torso2Texture'] = 2,
    },
    ['female'] = {
        ['face'] = 0, ['faceTexture'] = 0,
        ['mask'] = 0, ['maskTexture'] = 0,
        ['torso'] = 1, ['torsoTexture'] = 0,
        ['legs'] = 'mp_f_tuner:1', ['legsTexture'] = 2,
        ['bag'] = 0, ['bagTexture'] = 0,
        ['shoes'] = 4, ['shoesTexture'] = 0,
        ['accessory'] = 0, ['accessoryTexture'] = 0,
        ['undershirt'] = 14, ['undershirtTexture'] = 0,
        ['decal'] = 'mp_f_tuner:26', ['decalTexture'] = 0,
        ['torso2'] = 'mp_f_tuner:1', ['torso2Texture'] = 2,
    }
}

m:CFG(CFG)