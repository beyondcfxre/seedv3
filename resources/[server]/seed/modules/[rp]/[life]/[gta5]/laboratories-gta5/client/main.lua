--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("laboratories-gta5")

local CFG <const> = m:CFG()

local target <const> = Modules.Get("target")

local properties = Modules.Get("properties-gta5")

local worldEditorMod = Modules.Get("world-editor")

local LABO_COMPUTER_POS <const> = vec3(908.932, -3207.991, -97.385)

local computerTarget = nil

local function refreshComputerTarget()
    if computerTarget then
        computerTarget:Destroy()
        computerTarget = nil
    end

    computerTarget = target.Circle({ coords = LABO_COMPUTER_POS, radius = CFG.ComputerInteractionDistance - 0.5 }, {
        mode = 'prompt',
        promptOffset = vec3(0.0, 0.0, 0.0)
    })

    computerTarget:AddOption(i18n("deliveries"), "handshake")
        :ShowWhen(function()
            local currentProperty = properties.currentProperty
            return currentProperty and currentProperty.interiorCfg.interiorId == 'lab_weapon'
        end)
        :on('select', function()
            m:EmitServerCb("getDeliveryMenuData", function(menuData)
                m.OpenMenu(LABO_COMPUTER_POS, menuData)
            end)
        end)
end

m:On('settingsInit', refreshComputerTarget)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'ComputerInteractionDistance') then
        refreshComputerTarget()
    end
end)
