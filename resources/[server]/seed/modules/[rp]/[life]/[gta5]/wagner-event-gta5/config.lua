--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')
local CFG = {}

CFG.PurgeEnabled = false
CFG.PurgeAllowRespawn = 60 * 1000
CFG.PurgeRespawnRadius = 30.0
CFG.PurgeParachuteHeight = 300.0
CFG.PurgeTransitionDuration = 10000
CFG.PurgeMapEnabled = CHECK_SERVER_ID('unity') or CHECK_SERVER_ID('unity_legacy')

CFG.PurgeVehicles = {
    { model = 'valkyrie', label = 'Valkyrie', price = 8000000, txd = 'candc_default', texture = 'valkyrie' },
    { model = 'annihilator', label = 'Annihilator', price = 6000000, txd = 'elt_default', texture = 'annihl' },
    { model = 'cerberus', label = 'Cerberus', price = 5000000, txd = 'mba_vehicles', texture = 'cerberus1' },
    { model = 'phantom2', label = 'Phantom Wedge', price = 3000000, txd = 'candc_importexport', texture = 'phantom2' },
    { model = 'halftrack', label = 'Half-track', price = 2800000, txd = 'candc_gunrunning', texture = 'halftrack' },
    { model = 'scarab', label = 'Scarab', price = 1800000, txd = 'mba_vehicles', texture = 'scarab1' },
    { model = 'barrage', label = 'Barrage', price = 3500000, txd = 'candc_xmas2017', texture = 'barrage' },
    { model = 'zombieb', label = 'Zombie Chopper', price = 200000, txd = 'sssa_dlc_biker', texture = 'zombieb' },
    { model = 'dune3', label = 'Dune FAV', price = 1500000, txd = 'candc_gunrunning', texture = 'dune3' }
}

CFG.CountdownDuration = 2 * 60 * 60
CFG.Timings = {
    PhoneRinging = 6000,
    PhoneObjectSpawnAfterAnim = 300,
    PhoneCameraZoomInAfterSpawn = 2000,
    PlayVideoAfterZoomIn = 1000,

    PhoneObjectDeletionAfterAnim = 700,
}

CFG.WaterFloodingSpeed = 0.125

CFG.VideoPlaybackRates = {}

if DEV then
    CFG.Timings.PhoneRinging = 500
    CFG.Timings.PhoneCameraZoomInAfterSpawn = 500

    CFG.VideoPlaybackRates['wagner_first'] = 16.0
    CFG.VideoPlaybackRates['gov_talk'] = 16.0
    CFG.VideoPlaybackRates['wagner_second'] = 16.0

    CFG.WaterFloodingSpeed = 2.0
end

CFG.FireworkDuration = 182000
CFG.FireworkCoords = {
    vector3(817.273, 3832.650, 352.457),
    vector3(1334.806, 3959.661, 245.285),
    vector3(1906.097, 4140.174, 219.836),
    vector3(2021.681, 3427.028, 215.644),
    vector3(1550.874, 3259.199, 185.664),
    vector3(441.309, 3496.377, 253.553),
    vector3(469.231, 2868.434, 507.556),
    vector3(555.372, 2006.430, 655.437),
    vector3(-786.616, 1643.467, 688.133),
    vector3(-2211.462, 1414.086, 642.063),
    vector3(-2830.631, 669.715, 525.889),
    vector3(-2726.856, -343.695, 374.684),
    vector3(-1758.049, -1006.251, 314.840),
    vector3(-1708.300, -1514.223, 174.012),
    vector3(-2089.861, -1304.001, 126.607),
    vector3(-1325.707, -1954.514, 137.444),
    vector3(1105.441, 141.018, 345.993),
    vector3(385.197, 318.404, 520.037),
    vector3(148.193, -293.517, 376.779),
    vector3(-240.845, -1980.694, 229.278),
    vector3(163.819, -1511.529, 270.637),
    vector3(-295.504, -897.564, 288.509),
    vector3(-465.731, 72.399, 345.501),
    vector3(572.509, 85.486, 316.826),
    vector3(884.409, -771.842, 249.171),
    vector3(967.594, -1771.249, 185.864),
    vector3(1742.077, -1112.609, 294.420),
    vector3(2055.984, 331.916, 344.676),
    vector3(2250.393, 1198.752, 288.409),
    vector3(2270.022, 2169.438, 367.580),
    vector3(1940.296, -1563.134, 402.159),
    vector3(1510.008, 1916.182, 344.151),
    vector3(-1109.452, 2505.390, 372.702),
    vector3(-2549.715, 2823.094, 355.572),
    vector3(2246.250, 5701.533, 390.491),
    vector3(869.256, 6460.972, 377.532),
    vector3(-278.738, 6392.181, 427.342),
    vector3(-1605.336, 6703.523, 451.767),
    vector3(-901.825, 8058.033, 340.281),
    vector3(-462.893, 7525.226, 271.053),
    vector3(-133.047, 5881.352, 364.489),
    vector3(878.308, 4827.932, 347.629),
    vector3(453.988, 5220.091, 804.014),
    vector3(385.086, 5830.334, 850.432),
    vector3(753.847, 5520.131, 873.274),
    vector3(287.425, 873.685, 445.738),
    vector3(1131.404, 924.296, 460.997),
    vector3(-2383.934, -948.445, 132.938),
    vector3(-963.164, -1003.463, 142.784),
    vector3(-798.699, 4078.420, 536.027),
    vector3(-1297.314, 5587.723, 234.595),
    vector3(-1103.861, 6237.334, 108.187),
    vector3(560.266, 6944.528, 107.356),
    vector3(3644.327, 5531.163, 83.496),
    vector3(3563.313, 5074.359, 77.204),
    vector3(3038.308, 4368.021, 197.011),
    vector3(3145.570, 3430.998, 208.930),
    vector3(2836.889, 2629.286, 204.149),
    vector3(2080.876, 4858.120, 256.044),

    vector3(4349.085, -4385.286, 131.745),
    vector3(4473.500, -4650.073, 135.823),
    vector3(4814.022, -4425.477, 108.619),
    vector3(4680.243, -4855.662, 83.309),
    vector3(4696.854, -4967.699, 85.103),
    vector3(5196.275, -4806.718, 88.998),
    vector3(5275.919, -5133.485, 81.808),
    vector3(5503.018, -5372.702, 96.904),
    vector3(5489.067, -5652.679, 91.995),
    vector3(5322.677, -5511.384, 171.506),
    vector3(5167.155, -5716.090, 113.364),
    vector3(5140.774, -5902.516, 93.852),
    vector3(4859.101, -5877.810, 100.172),
    vector3(4826.555, -5625.210, 106.412),
    vector3(4770.342, -5290.353, 109.513),
    vector3(5024.238, -5117.377, 82.153)
}

CFG.BunkerBlip = {
    sprite = 557,
    name = 'Bunkers d\'évacuation',
    colour = 21,
}

CFG.BunkerDoorCoords = vector4(486.166, 4820.006, -59.383, 104.612)

CFG.Bunkers = {
    { coords = vec3(1286.924, 2846.060, 48.394), voiceChunk = 'ls', color = 'utility', style = 'style01' },
    { coords = vec3(18.633, 2610.834, 85.000), voiceChunk = 'ls', color = 'supremacy', style = 'style09' },
    { coords = vec3(2768.574, 3919.924, 44.818), voiceChunk = 'ls', color = 'altitude', style = 'style03' },
    { coords = vec3(3406.900, 5504.770, 25.278), voiceChunk = 'bc', color = 'power', style = 'style04' },
    { coords = vec3(1.900, 6832.180, 14.817), voiceChunk = 'bc', color = 'influence', style = 'style05' },
    { coords = vec3(-2231.530, 2418.420, 11.181), voiceChunk = 'bc', color = 'expertise', style = 'style06' },
    { coords = vec3(-6.920, 3327.000, 40.631), voiceChunk = 'cayo', color = 'authority', style = 'style07' },
    { coords = vec3(2073.620, 1748.770, 103.514), voiceChunk = 'cayo', color = 'order', style = 'style08' },
    { coords = vec3(1874.350, 284.340, 163.305), voiceChunk = 'cayo', color = 'empire', style = 'style02' },
}

m:CFG(CFG)
