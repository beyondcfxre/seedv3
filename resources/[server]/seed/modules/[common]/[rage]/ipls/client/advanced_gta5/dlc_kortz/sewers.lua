--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

m.KortzSewers = {
    interiorId = 305665,

    Gates = {
        gate01c = "set_gate_01c",
        gate03a = "set_gate_03a",
        gate04e = "set_gate_04e",
        gate05a = "set_gate_05a",
        gate05e = "set_gate_05e",
        gate02c = "set_gate_02c",
        gate03c = "set_gate_03c",
        gate04c = "set_gate_04c",
        gate06d = "set_gate_06d",
        gate01a = "set_gate_01a",
        gate01b = "set_gate_01b",
        gate03b = "set_gate_03b",
        gate02b = "set_gate_02b",
        gate06c = "set_gate_06c",
        gate05c = "set_gate_05c",
        gate06e = "set_gate_06e",
        gate03e = "set_gate_03e",
        gate02a = "set_gate_02a",
        gate03d = "set_gate_03d",
        gate04b = "set_gate_04b",

        Close = function(gate, state, refresh)
            m.SetIplPropState(m.KortzSewers.interiorId, gate, state, refresh)
        end
    }
}