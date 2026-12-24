--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Price = 200

if MAP == 'gta5' then
    Zones = {
        {
            coords = vec3(-700.082, -923.844, 18.014),
            interactive = true,
            startCoords = vec4(-700.1, -922.2, 18.4, 188.047),
            endCoords = vec3(-700.1, -943.6, 18.7),
            rollerVert = {
                coords = vec3(-699.97, -935, 17.9),
                heading = 180.0,
                unk1 = 3.6,
                minDistance = 2.0,
                duration = 2000
            },
            rollerHorz = {
                coords = vec3(-699.97, -931.7, 21.3),
                heading = 0.0,
                unk1 = 18.564493,
                minDistance = 4.0
            },
            jetSoap = {
                coords = vec3(-699.97, -927.7, 20.8279),
                heading = 0.0,
                unk1 = 4.85,
                minDistance = 5.0,
                duration = 4000
            },
            jet = {
                coords = vec3(-699.97, -938.8, 20.8279),
                heading = 180.0,
                unk1 = 4.85,
                minDistance = 3.0,
                duration = 2500
            },
            cameras = {
                first = { coords = vec3(-701.0261, -918.9723, 21.3734), rot = vec3(1.9948, 0.0, -121.2536), fov = 50.0 },
                second = { coords = vec3(-701.1696, -918.9987, 20.313), rot = vec3(-2.3997, 0.0, -166.3155), fov = 50.0 },

                rollerHorz = { coords = vec3(-701.5583, -942.6389, 20.2026), rot = vec3(-4.1156, 0.0, -23.5382), fov = 50.0 },

                rollerVert = { coords = vec3(-699.969, -929.1818, 19.2126), rot = vec3(-0.8962, -0.0038, -179.6509), fov = 50.0 }
            }
        }
    }
elseif MAP == 'london' then
    Zones = {
        {
            coords = vec3(-1445.263, 1257.065, 6.862),
        }
    }
end

if not HAS_ASSET('hc_soloty-crenshaw-v2') then
    if not CHECK_SERVER(eServerType.HURRICANE) then
        table.insert(Zones, { coords = vec3(167.77, -1715.22, 28.29) })
    end
    table.insert(Zones, { coords = vec3(171.0, -1718.04, 28.29), disableBlip = true })
end

if CHECK_SERVER(eServerType.HURRICANE) then
    table.insert(Zones, { coords = vec3(1965.979, 3855.675, 31.475) })
    table.insert(Zones, { coords = vec3(18.037, -1506.878, 28.373) })
elseif not HAS_ASSET ('soloty-compton3') then
    table.insert(Zones, {
        coords = vec3(50.301, -1392.091, 28.412),
        interactive = true,
        startCoords = vec4(47.6782, -1391.862, 28.4115, 88.80),
        endCoords = vec3(-5.4552, -1391.862, 28.2989),
        rollerVert = {
            coords = vec3(20.9, -1391.84, 28.3268),
            heading = 90.0,
            unk1 = 3.25,
            minDistance = 2.0,
            duration = 4000
        },
        rollerHorz = {
            coords = vec3(28.3, -1391.8398, 30.8),
            heading = 90.0,
            unk1 = 28.911366,
            minDistance = 4.0
        },
        jetSoap = {
            coords = vec3(37.0, -1391.8398, 30.9),
            heading = 270.0,
            unk1 = 4.0,
            minDistance = 5.0,
            duration = 5000
        },
        jet = {
            coords = vec3(13.65, -1391.8398, 30.9),
            heading = 90.0,
            unk1 = 4.0,
            minDistance = 4.0,
            duration = 4000
        },
        steam = {
            coords = vec3(6.692545, -1391.8398, 32.2147),
            heading = 90.0,
            unk1 = 5.23,
            minDistance = 4.0
        },
        cameras = {
            first = { coords = vec3(57.0218, -1388.355, 31.8075), rot = vec3(17.568, -0.0024, 117.87), fov = 34.4668 },
            second = { coords = vec3(56.4795, -1388.6339, 30.1578), rot = vec3(-4.4388, -0.0024, 117.2989), fov = 34.4668 },

            jetSoap = { coords = vec3(45.363, -1392.8889, 29.3736), rot = vec3(2.152, -0.0125, 81.5301), fov = 39.9774 },

            rollerHorz = { coords = vec3(24.6852, -1395.2002, 30.0), rot = vec3(-14.0934, -0.215, -45.281), fov = 40.0 },

            rollerVert = { coords = vec3(27.5526, -1391.9666, 29.4647), rot = vec3(1.0232, -0.215, 89.3674), fov = 28.1555 },

            jet = { coords = vec3(0.5057, -1394.3345, 29.1631), rot = vec3(2.9577, 0.0, -66.2075), fov = 40.0 },
        }
    })
end
