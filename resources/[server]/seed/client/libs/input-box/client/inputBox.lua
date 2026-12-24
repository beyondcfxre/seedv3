--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local ALLOWED_INPUT_TYPES <const> = {
    ['text'] = true,
    ['number'] = true,
    ['password'] = true
}

local InputBox = {}
local __instance = {
    __index = InputBox,
    __type = 'InputBox'
}

function InputBox.New(title, params)
    if SEED.Classes.InputBox.Current then
        IO.Warn('InputBox: An input is already opened.')
        return
    end

    if params and params.type then
        if not ALLOWED_INPUT_TYPES[params.type] then
            IO.Warn(('InputBox: "%s" is not an allowed input type.'):format(params.type))
            return
        end
    end

    local self = setmetatable(EventBase(), __instance)

    self.title = title
    self.params = params

    SEED.Classes.InputBox.Frame:Focus(true, false, 'inputBox')
    SEED.Classes.InputBox.Frame:SendMessage({ action = 'inputBox_show', title = self.title, params = self.params })

    SEED.Classes.InputBox.Current = self

    return self
end

function InputBox:Close()
    SEED.Classes.InputBox.Frame:SendMessage({ action = 'inputBox_clear' })
    SEED.Classes.InputBox.Frame:Unfocus('inputBox')

    SEED.Classes.InputBox.Current = nil
end

function SEED.IsUsingInputBox()
    return SEED.Classes.InputBox.Current ~= nil
end

setmetatable(InputBox, {
    __index = EventBase,
    __call = function(self, ...)
        return InputBox.New(...)
    end
})

SEED.Classes.InputBox = InputBox
