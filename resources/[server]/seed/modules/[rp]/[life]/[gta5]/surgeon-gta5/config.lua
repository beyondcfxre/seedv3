--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.NpcModel = `s_m_m_doctor_01`

CFG.Price = 50000

if MAP == 'gta5' then
    if CHECK_SERVER_ID("hurricane") then
        CFG.Shops = {}
    else
        CFG.Shops = {
            { coords = vec4(-468.357, -692.457, 31.688, 3.945), blip = true }
        }
    end
elseif MAP == 'london' then
    CFG.Shops = {
        { coords = vec4(-331.0, 394.38, 25.04, 0.0), blip = false }
    }
elseif MAP == 'ninja' then
    CFG.Shops = {}
end


Modules.Get('surgeon-gta5'):CFG(CFG)