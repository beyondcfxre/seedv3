--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('keypad')

local AREA_MARGIN <const> = 0.006

local TERMINAL_LABELS <const> = {
    { { '1', 'digit' }, { '2', 'digit' }, { '3', 'digit' }, { 'red', 'clear' } },
    { { '4', 'digit' }, { '5', 'digit' }, { '6', 'digit' }, { 'green', 'submit' } },
    { { '7', 'digit' }, { '8', 'digit' }, { '9', 'digit' }, { 'blue', 'none' } },
    { { '*', 'none' }, { '0', 'digit' }, { '#', 'none' }, { 'yellow', 'erase' } },
}

local function grid(columns, rows, labels)
    local keys = {}

    for r = 1, #rows do
        for c = 1, #columns do
            local label = labels[r][c]
            keys[#keys + 1] = { id = label[1], action = label[2], x = columns[c], z = rows[r] }
        end
    end

    return keys
end

m.Devices = {
    prop_ld_keypad_01b = {
        face = -0.0198,
        keySize = 0.013,
        keys = grid({ -0.0343, -0.0120, 0.0104, 0.0325 }, { 0.0114, -0.0092, -0.0299, -0.0505 }, TERMINAL_LABELS),
        screen = { x = -0.0005, z = 0.0689, width = 0.0800, height = 0.0346 },
    },
    prop_ld_keypad_01 = {
        face = -0.0196,
        keySize = 0.0135,
        keys = grid({ -0.0338, -0.0112, 0.0112, 0.0339 }, { -0.0143, -0.0352, -0.0560, -0.0764 }, TERMINAL_LABELS),
        screen = { x = 0.0, z = 0.0432, width = 0.0814, height = 0.0347 },
    },
}

m.DevicesByModel = {}

for name, device in pairs(m.Devices) do
    local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
    local half <const> = device.keySize * 0.5

    for i = 1, #device.keys do
        local key = device.keys[i]
        minX, maxX = math.min(minX, key.x - half), math.max(maxX, key.x + half)
        minZ, maxZ = math.min(minZ, key.z - half), math.max(maxZ, key.z + half)
    end

    device.name = name
    device.center = { x = (minX + maxX) * 0.5, z = (minZ + maxZ) * 0.5 }
    device.area = { minX = minX - AREA_MARGIN, maxX = maxX + AREA_MARGIN, minZ = minZ - AREA_MARGIN, maxZ = maxZ + AREA_MARGIN }

    local screen = device.screen
    minX, maxX = math.min(minX, screen.x - screen.width * 0.5), math.max(maxX, screen.x + screen.width * 0.5)
    minZ, maxZ = math.min(minZ, screen.z - screen.height * 0.5), math.max(maxZ, screen.z + screen.height * 0.5)

    device.view = { x = (minX + maxX) * 0.5, z = (minZ + maxZ) * 0.5 }

    m.DevicesByModel[GetHashKey(name) & 0xFFFFFFFF] = device
end

m.Pose = {
    dict = 'anim@apt_trans@buzzer',
    clip = 'buzz_reg',
    restPhase = 0.10,
    holdPhase = 0.24,
    raiseDuration = 800,
    lowerDuration = 500,
    tipReach = 0.022,
    tipShift = vector3(0.0055, 0.0, 0.003),
    watchHoverPhase = 0.226,
    watchPressPhase = 0.246,
    watchHoverGap = 0.045,
    watchHoverSide = 0.011,
}
