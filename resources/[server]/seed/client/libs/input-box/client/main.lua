--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

CreateThread(function()
    local ui = nil

    repeat
        Wait(0)
        ui = Modules.Get('ui')
    until ui and ui.IsReady() and ui.vueUi

    local frame = ui.vueUi

    frame:on('message', function(data, cb)
        local currentInputBox = SEED.Classes.InputBox.Current

        if data.action == 'inputBox_close' then
            if currentInputBox then
                currentInputBox:Close()
                currentInputBox:emit('cancelled')
            end
        elseif data.action == 'inputBox_confirmed' then
            if currentInputBox then
                currentInputBox:emit('confirmed', data.text)
            end
        else
            return
        end

        cb({})
    end)

    SEED.Classes.InputBox.Frame = frame
end)
