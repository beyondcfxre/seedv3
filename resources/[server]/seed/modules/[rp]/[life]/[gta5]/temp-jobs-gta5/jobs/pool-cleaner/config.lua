--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = Modules.Get('temp-jobs-gta5'):CFG()

CFG.PoolBlip = {
    sprite = 267,
    spriteName = '~BLIP_PROPERTY~',
    name = i18n('pool_to_clean'),
    scale = 0.5,
    colour = 30
}

CFG.PoolReward = 900
CFG.PoolCleaningDuration = 30000
CFG.PoolCleanedDuration = 60 * 1000 * 10
CFG.PoolMaxDutyVehicleDistance = 60.0

CFG.Pools = {
    { coords = vector4(-310.682, -1086.800, 29.385, 328.028) },
    { coords = vector4(-735.280, -998.389, 17.177, 208.729) },
    { coords = vector4(-998.021, -1506.033, 4.669, 299.860) },
    { coords = vector4(-1338.792, -926.251, 10.753, 115.938) },
    { coords = vector4(950.420, -688.866, 56.503, 237.272) },
    { coords = vector4(911.597, -652.626, 56.910, 237.775) },
    { coords = vector4(-1659.721, -423.636, 40.692, 291.555) },
    { coords = vector4(905.699, -644.887, 57.085, 51.537) },
    { coords = vector4(879.832, -618.044, 57.263, 43.193) },
    { coords = vector4(848.398, -576.630, 56.216, 93.176) },
    { coords = vector4(824.407, -532.180, 55.523, 353.547) },
    { coords = vector4(902.167, -463.475, 58.058, 117.303) },
    { coords = vector4(913.250, -461.529, 59.553, 301.249) },
    { coords = vector4(-1546.132, -109.825, 52.761, 260.826) },
    { coords = vector4(934.984, -448.723, 60.250, 42.056) },
    { coords = vector4(-1491.168, -60.046, 53.642, 317.412) },
    { coords = vector4(-1477.783, 11.053, 53.028, 26.996) },
    { coords = vector4(954.790, -437.504, 61.490, 126.044) },
    { coords = vector4(-1533.351, -6.484, 55.421, 354.036) },
    { coords = vector4(-1581.915, 7.044, 59.894, 112.527) },
    { coords = vector4(-1634.818, -2.466, 60.601, 127.991) },
    { coords = vector4(-1466.109, 166.656, 54.917, 23.296) },
    { coords = vector4(-1337.962, 342.365, 63.078, 21.717) },
    { coords = vector4(-1186.234, 315.337, 68.449, 111.089) },
    { coords = vector4(-1012.738, 221.254, 64.270, 331.962) },
    { coords = vector4(-1000.650, 126.409, 54.647, 217.473) },
    { coords = vector4(-892.907, 100.087, 53.712, 355.715) },
    { coords = vector4(-890.020, -39.499, 37.240, 126.041) },
    { coords = vector4(-554.661, -790.515, 29.737, 265.200) },
    { coords = vector4(-789.192, -775.500, 26.872, 178.940) },
    { coords = vector4(305.067, 461.300, 141.928, 91.866) },
    { coords = vector4(154.368, -268.015, 45.316, 240.521) },
    { coords = vector4(104.093, -249.711, 46.417, 79.064) },
    { coords = vector4(87.308, -244.639, 47.188, 80.894) },
    { coords = vector4(-7.565, -34.789, 67.998, 76.667) },
    { coords = vector4(291.606, 498.020, 147.174, 101.964) },
    { coords = vector4(-53.834, 109.566, 80.499, 39.261) },
    { coords = vector4(-17.409, 328.895, 112.161, 25.756) },
    { coords = vector4(510.067, 219.111, 103.823, 167.137) },
    { coords = vector4(289.945, 528.388, 151.618, 289.777) },
    { coords = vector4(151.368, 457.978, 139.727, 184.196) },
    { coords = vector4(96.836, 436.545, 141.210, 1.007) },
    { coords = vector4(29.663, 433.423, 141.915, 166.073) },
    { coords = vector4(256.276, 45.464, 87.540, 18.666) },
    { coords = vector4(-77.299, 465.854, 136.638, 346.928) },
    { coords = vector4(-110.307, 477.971, 136.031, 346.906) },
    { coords = vector4(-174.431, 478.626, 132.764, 101.087) },
    { coords = vector4(-241.689, 467.191, 125.823, 195.690) },
    { coords = vector4(-276.636, 460.275, 109.791, 171.801) },
    { coords = vector4(-1488.507, -684.844, 27.308, 307.567) },
    { coords = vector4(-1313.792, -437.751, 34.277, 37.580) },
    { coords = vector4(-316.373, 516.956, 120.425, 340.787) },
    { coords = vector4(-76.702, 950.391, 231.809, 43.880) },
    { coords = vector4(-208.452, 985.610, 230.534, 279.048) },
    { coords = vector4(-158.527, 866.667, 232.141, 326.054) },
    { coords = vector4(-395.972, 472.602, 119.199, 57.658) },
    { coords = vector4(1420.219, 1153.486, 113.674, 281.757) },
    { coords = vector4(-441.628, 508.613, 118.915, 152.706) },
    { coords = vector4(-464.285, 504.672, 120.490, 69.094) },
    { coords = vector4(-499.585, 491.734, 106.709, 143.061) },
    { coords = vector4(-531.142, 456.804, 102.205, 254.463) },
    { coords = vector4(-569.805, 583.726, 114.016, 146.404) },
    { coords = vector4(-618.143, 550.936, 111.303, 127.200) },
    { coords = vector4(-2800.962, 1454.445, 99.905, 240.366) },
    { coords = vector4(-655.656, 548.205, 110.455, 80.507) },
    { coords = vector4(-2996.654, 753.604, 25.687, 265.632) },
    { coords = vector4(-671.838, 530.042, 109.777, 293.763) },
    { coords = vector4(-2955.815, 701.172, 27.593, 21.672) },
    { coords = vector4(-2941.229, 643.554, 23.179, 13.025) },
    { coords = vector4(-752.377, 493.368, 106.473, 122.874) },
    { coords = vector4(-3042.370, 41.164, 9.118, 6.880) },
    { coords = vector4(-649.617, 452.511, 109.491, 97.845) },
    { coords = vector4(-701.762, 433.193, 105.944, 108.538) },
    { coords = vector4(-2010.816, -290.767, 31.096, 326.054) },
    { coords = vector4(-793.902, 414.711, 90.720, 181.239) },
    { coords = vector4(-1712.895, -197.979, 56.629, 264.455) },
    { coords = vector4(-819.135, 458.704, 89.169, 230.004) },
}