--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('usermisconfigs')

m.Problems = {
    {
        name = "nui_useInProcessGpu",
        isWrongValue = function()
            return GetConvarInt("nui_useInProcessGpu", 0) == 0
        end,
        title = i18n("misconfigs_nui_gpu_title"),
        description = i18n("misconfigs_nui_gpu_desc"),
        steps = {
            i18n("misconfigs_nui_gpu_step_1"),
            i18n("misconfigs_nui_gpu_step_2"),
            i18n("misconfigs_nui_gpu_step_3")
        },
        image = "https://i.ibb.co/N1SzT5r/Screenshot-1.png"
    },
    {
        name = 'vid_budgetScale',
        isWrongValue = function()
            return IS_GTA5_G8 and GetConvarInt("vid_budgetScale", 0) == 0
        end,
        title = i18n("misconfigs_texture_budget_title"),
        description = i18n("misconfigs_texture_budget_desc"),
        steps = {
            i18n("misconfigs_texture_budget_step_1"),
            i18n("misconfigs_texture_budget_step_2"),
            i18n("misconfigs_texture_budget_step_3")
        },
        image = "https://i.ibb.co/S5m7b7M/image.png"
    },
    {
        name = 'voice',
        isWrongValue = function()
            return GetConvarInt('profile_voiceEnable', 1) == 0
        end,
        title = i18n("voice_disabled_title"),
        description = i18n("misconfigs_voice_desc"),
        steps = {
            i18n("misconfigs_voice_step_1"),
            i18n("misconfigs_voice_step_2")
        }
    },
    {
        name = 'extended_distance_scaling',
        isWrongValue = function()
            return GetConvarInt('profile_advGfxMaxLod', 0) ~= 0
        end,
        title = i18n("misconfigs_distance_scaling_title", GetLabelText("AGFX_MAXLOD")),
        description = i18n("misconfigs_distance_scaling_desc", GetLabelText("AGFX_MAXLOD")),
        steps = {
            i18n("misconfigs_distance_scaling_step_1", GetLabelText("PM_PANE_AGFX")),
            i18n("misconfigs_distance_scaling_step_2", GetLabelText("AGFX_MAXLOD"))
        }
    }
}
