--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local DoorTypes = DoorTypes

MinDoorSearchDistance = 100.0

MaxDoorsPerGroup = 400
MaxDoorsGroupSocieties = 10
MaxDoorsGroupTags = 50

DoorActivationDistance = 15.0
MaxDoorPromptDistance = 10.0
DoorInteractionControl = 'context_primary'
MaxAutoLockDistance = 30.0

DoorTypesInfo = {
    [DoorTypes.DOOR] = { name = i18n('door'), distance = 1.5, canDouble = true },
    [DoorTypes.SLIDING_DOOR] = { name = i18n('doors_type_sliding'), distance = 6.0, canDouble = true },
    [DoorTypes.LARGE_SLIDING_DOOR] = { name = i18n('doors_type_large_sliding'), distance = 18.0, canDouble = true },
    [DoorTypes.GARAGE_DOOR] = { name = i18n('garage_door'), distance = 15.0 },
    [DoorTypes.HATCH] = { name = i18n('hatch'), distance = 4.0 }
}

Breach = {
    Stages = { 'arrows', 'circle' },
    Arrows = {
        length = 8,
        timeMs = 5000
    },
    Circle = {
        hits = 3,
        zoneSize = 0.16,
        turnsPerSecond = 0.65
    },
    Distance = 2.2,
    RepairDelay = 120,
    MinStageMs = 1200,
    IdleTimeoutMs = 60000,
    FxDistance = 40.0
}
