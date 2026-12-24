--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.Floyd = {
    interiorId = 171777,
    Style = {
        normal = {"swap_clean_apt", "layer_debra_pic", "layer_whiskey", "swap_sofa_A"},
        messedUp = {"layer_mess_A", "layer_mess_B", "layer_mess_C", "layer_sextoys_a", "swap_sofa_B", "swap_wade_sofa_A", "layer_wade_shit", "layer_torture"},
        Set = function(style, refresh)
            m.Floyd.Style.Clear(false)
            m.SetIplPropState(m.Floyd.interiorId, style, true, refresh)
        end,
        Clear = function(refresh) m.SetIplPropState(m.Floyd.interiorId, {m.Floyd.Style.normal, m.Floyd.Style.messedUp}, false, refresh) end
    },
    MrJam = {
        normal = "swap_mrJam_A", jammed = "swap_mrJam_B", jammedOnTable = "swap_mrJam_C",
        Set = function(mrJam, refresh)
            m.Floyd.MrJam.Clear(false)
            m.SetIplPropState(m.Floyd.interiorId, mrJam, true, refresh)
        end,
        Clear = function(refresh) m.SetIplPropState(m.Floyd.interiorId, {m.Floyd.MrJam.normal, m.Floyd.MrJam.jammed, m.Floyd.MrJam.jammedOnTable}, false, refresh) end
    },

    LoadDefault = function()
        m.Floyd.Style.Set(m.Floyd.Style.normal)
        m.Floyd.MrJam.Set(m.Floyd.MrJam.normal)
        RefreshInterior(m.Floyd.interiorId)
    end
}
