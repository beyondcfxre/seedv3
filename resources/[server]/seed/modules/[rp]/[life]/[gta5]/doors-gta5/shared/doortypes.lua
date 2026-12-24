--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')

local WorldSync = Modules.Get('world-sync')

m.DoorsSync = WorldSync.RegisterChannel('doors', {
    priority = WorldSync.Priority.P0,
    idType = 'u32',
    codec = {
        { 'groupId', 'intern_str' },
        { 'doorIdx', 'u16' },
        { 'locked', 'bool' },
    },
})

m.DoorTypesNUM = 6
m.DoorTypes = {
    DOOR = 0,
    DEPRECATED_DOUBLE_DOOR = 1,
    SLIDING_DOOR = 2,
    GARAGE_DOOR = 3,
    HATCH = 4,
    LARGE_SLIDING_DOOR = 5
}

m.DoorTurnDuration = 350

m.DoorGestures = {
    key = {
        dict = 'anim@heists@keycard@',
        clip = 'enter',
        duration = 1000,
        prop = {
            model = `m23_2_prop_m32_jailkey_01a`,
            boneTag = 0xE5F3,
            offset = vec3(0.018, 0.028, 0.003),
            rotation = vec3(-48.573, 11.619, 12.354),
            rotOrder = rageE.EulerRotOrder.YXZ
        }
    },
    remote = {
        dict = 'anim@mp_player_intmenu@key_fob@',
        clip = 'fob_click',
        duration = 1000,
        prop = {
            model = `lr_prop_carkey_fob`,
            boneTag = 0xFA60,
            offset = vec3(0.025, 0.031, 0.026),
            rotation = vec3(3.662, -126.829, 153.283),
            rotOrder = rageE.EulerRotOrder.YXZ
        }
    },
    keypad = {
        dict = 'anim@heists@keypad@',
        enterClip = 'enter',
        enterDuration = 900,
        idleClip = 'idle_a',
        exitClip = 'exit',
        exitDuration = 900
    }
}