--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ipls")

local interiorsState = m.interiorsState

m:Thread(function()
    while true do
        local sleep = 500

        if interiorsState.Security.isInsideOffice1 or interiorsState.Security.isInsideOffice2 or interiorsState.Security.isInsideOffice3 or interiorsState.Security.isInsideOffice4 then
            sleep = 0

            if interiorsState.Security.isInsideOffice1 then
                EnableExteriorCullModelThisFrame(`bh1_05_build1`)
                EnableExteriorCullModelThisFrame(`bh1_05_em`)
            end

            if interiorsState.Security.isInsideOffice2 then
                EnableExteriorCullModelThisFrame(`hei_hw1_08_hotplaz01`)
                EnableExteriorCullModelThisFrame(`hw1_08_hotplaz_rail`)
                EnableExteriorCullModelThisFrame(`hw1_08_emissive_c`)
            end

            if interiorsState.Security.isInsideOffice3 then
                EnableExteriorCullModelThisFrame(`hei_kt1_05_01`)
                EnableExteriorCullModelThisFrame(`kt1_05_glue_b`)
                EnableExteriorCullModelThisFrame(`kt1_05_kt_emissive_kt1_05`)
            end

            if interiorsState.Security.isInsideOffice4 then
                EnableExteriorCullModelThisFrame(`hei_kt1_08_buildingtop_a`)
                EnableExteriorCullModelThisFrame(`hei_kt1_08_kt1_emissive_ema`)
            end

            DisableOcclusionThisFrame()
        end

        Wait(sleep)
    end
end)