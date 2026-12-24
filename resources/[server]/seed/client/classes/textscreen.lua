--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local TextScreen = {}
local __instance = {
    __index = TextScreen,
    __type = "TextScreen"
}

function TextScreen.New(Coords, Text, Size, Font, MaxDistance)
    local self = setmetatable({}, __instance)

    self.Coords = Coords or vector3(0.0, 0.0, 0.0)
    self.Text = Text or 'Undefined'
    self.Size = Size or 1.0
    self.Font = Font or 0
    self.MaxDistance = MaxDistance or 20.0

    return self
end

function TextScreen:Get(k)
    return self[k]
end

function TextScreen:Set(k, v)
    self[k] = v
end

function TextScreen:Draw()
    if self.Text == "" then
        return
    end
    GAME.DrawText3D(self.Text, self.Coords, self.Size, self.Font)

    return self
end

setmetatable(TextScreen, {
    __call = function(self, ...)
        return TextScreen.New(...)
    end
})

SEED.Classes.TextScreen = TextScreen
