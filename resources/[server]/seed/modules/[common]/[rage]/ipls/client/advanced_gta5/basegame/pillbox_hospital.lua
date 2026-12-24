--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.PillboxHospital = {
    default = 'rc12b_default',
    fixed = 'rc12b_fixed',
    destroyed = 'rc12b_destroyed',
    hospitalinterior = 'rc12b_hospitalinterior',

    Enable = function(ipl, state)
        m.EnableIpl(ipl, state)
    end,

    Clear = function()
        m.PillboxHospital.Enable(m.PillboxHospital.default, false)
        m.PillboxHospital.Enable(m.PillboxHospital.fixed, false)
        m.PillboxHospital.Enable(m.PillboxHospital.destroyed, false)
        m.PillboxHospital.Enable(m.PillboxHospital.hospitalinterior, false)
    end,

    LoadDefault = function()
        m.PillboxHospital.Clear()
        m.PillboxHospital.Enable(m.PillboxHospital.default, true)
    end,
}
