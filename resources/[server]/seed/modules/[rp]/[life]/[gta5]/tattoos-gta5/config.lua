--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.DefaultTattooPrice = 500
CFG.RemoveTattoosPrice = 10000
CFG.RemoveTattooPrice = 2500

CFG.Shops = {}

local function addShop(shop)
    table.insert(CFG.Shops, shop)
end

if MAP == 'gta5' then
    if CHECK_SERVER_ID("hurricane") then
    elseif CHECK_SERVER_ID("hurricane") then
        addShop({ coords = vec3(1322.64, -1651.97, 52.27) })
        addShop({ coords = vec3(322.13, 180.46, 103.58) })
        addShop({ coords = vec3(-3170.07, 1075.05, 20.82) })
        addShop({ coords = vec3(-293.71, 6200.04, 31.48) })

        if HAS_ASSET('amb-roxwood-map') then
            addShop({ coords = vec3(-330.70, 7187.72, 6.40) })
        end

        if HAS_ASSET('map_bollingbroke') then
            addShop({ coords = vec3(1697.889, 2578.394, 45.908), noBlip = true })
        end

        if HAS_ASSET('uj_cayoPerico') then
            addShop({ coords = vec3(4500.62, -4518.27, 4.41) })
        end
    elseif CHECK_SERVER_ID("unity_legacy") then
        addShop({ coords = vec3(1322.64, -1651.97, 52.27) })
        addShop({ coords = vec3(322.13, 180.46, 103.58) })
        addShop({ coords = vec3(-3170.07, 1075.05, 20.82) })
        addShop({ coords = vec3(1864.63, 3747.73, 33.03) })
        addShop({ coords = vec3(-293.71, 6200.04, 31.48) })
        addShop({ coords = vec3(-12940.301, 2961.076, 3.10) })

        if HAS_ASSET('amb-roxwood-map') then
            addShop({ coords = vec3(-330.70, 7187.72, 6.40) })
        end

        if not HAS_ASSET('soloty-long-beach') then
            addShop({ coords = vec3(-1153.67, -1425.6, 4.95) })
        end

        if HAS_ASSET('map_bollingbroke') then
            addShop({ coords = vec3(1697.889, 2578.394, 45.908), noBlip = true })
        end

        if HAS_ASSET('uj_cayoPerico') then
            addShop({ coords = vec3(4500.62, -4518.27, 4.41) })
        end
    elseif CHECK_SERVER_ID("unity") then
        addShop({ coords = vec3(1322.64, -1651.97, 52.27) })
        addShop({ coords = vec3(322.13, 180.46, 103.58) })
        addShop({ coords = vec3(1864.63, 3747.73, 33.03) })
        addShop({ coords = vec3(-293.71, 6200.04, 31.48) })

        if HAS_ASSET('amb-roxwood-map') then
            addShop({ coords = vec3(-330.70, 7187.72, 6.40) })
        end

        if HAS_ASSET('map_bollingbroke') then
            addShop({ coords = vec3(1697.889, 2578.394, 45.908), noBlip = true })
        end

        if HAS_ASSET('uj_cayoPerico') then
            addShop({ coords = vec3(4500.62, -4518.27, 4.41) })
        end
    end
elseif MAP == 'london' then
    CFG.Shops = {
        { coords = vec3(-1818.914, 2012.224, 7.598) },
    }
end

Modules.Get("tattoos-gta5"):CFG(CFG)