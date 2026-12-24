--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local PropertyState <const> = {
    UNDER_CONSTRUCTION = 1,
    OCCUPIED = 2,
    BEING_DESTROYED = 3,
    FOR_SALE = 4,
    TAKEN_BY_POLICE = 5
}

m.PropertyStateLabels = {
    [PropertyState.OCCUPIED] = i18nU('layouts.words.occupied'),
    [PropertyState.TAKEN_BY_POLICE] = i18n('taken_by_police'),
    [PropertyState.FOR_SALE] = i18n('for_sale'),
    [PropertyState.BEING_DESTROYED] = i18n('being_destroyed'),
}

m.PropertyStateBlipColours = {
    [PropertyState.OCCUPIED] = 2,
    [PropertyState.TAKEN_BY_POLICE] = 1,
    [PropertyState.FOR_SALE] = 30,
    [PropertyState.BEING_DESTROYED] = 55,
}

m.PropertyState = PropertyState