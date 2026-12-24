--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.Animations = {
    baseDict = 'amb@code_human_wander_texting@male@base',
    baseAnim = 'static',

    vehicleDict = 'anim@cellphone@in_car@ps',
    vehicleAnim = 'cellphone_text_in'
}

Modules.Get('radio-gta5'):CFG(CFG)