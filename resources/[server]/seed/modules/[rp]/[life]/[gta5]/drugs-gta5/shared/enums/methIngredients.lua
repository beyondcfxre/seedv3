--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

m.MethIngredients = {
    METHYLAMINE = 1,
    RED_PHOSPHORUS = 2,
    SOLVENT = 3
}

m.MethIngredientsNames = {
    [m.MethIngredients.METHYLAMINE] = i18n('methylamine'),
    [m.MethIngredients.RED_PHOSPHORUS] = i18n('drugs_red_phosphorus'),
    [m.MethIngredients.SOLVENT] = i18n('solvent')
}