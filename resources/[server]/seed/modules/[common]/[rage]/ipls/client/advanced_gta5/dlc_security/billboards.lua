--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.MpSecurityBillboards = {
    Ipl = {
        Interior = {
            ipl = {
                'sf_billboards',
            }
        },

        Load = function()
            m.EnableIpl(m.MpSecurityBillboards.Ipl.Interior.ipl, true)
        end,
        Remove = function()
            m.EnableIpl(m.MpSecurityBillboards.Ipl.Interior.ipl, false)
        end,
    },
    
    LoadDefault = function()
        m.MpSecurityBillboards.Ipl.Load()
    end
}
