--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local cameraButtons

local drawCameraButtons <const> = m.interval.new(function()
    cameraButtons:Draw()
end, 0, false)

function m.impl.DisplayCameraButtons(buttons)
    if m:CFG().Camera.ShowTip == false or #buttons == 0 then
        return
    end

    if not cameraButtons then
        local rageMenu <const> = Modules.Get('rage-menu')

        cameraButtons = rageMenu.InstructionalButton.New()
        cameraButtons:Visible(true)
    end

    cameraButtons:RemoveAll()

    for i = 1, #buttons do
        cameraButtons:Add(buttons[i].label, buttons[i].control, { onClick = buttons[i].onClick })
    end

    cameraButtons:Refresh()
    drawCameraButtons:toggle(true)
end

function m.impl.StopDisplayingCameraButtons()
    drawCameraButtons:toggle(false)
end
