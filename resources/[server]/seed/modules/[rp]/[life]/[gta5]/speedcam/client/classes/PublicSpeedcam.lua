--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('speedcam')

local worldEditorMod = Modules.Get('world-editor')

local PublicSpeedcam = m.PublicSpeedcam

function PublicSpeedcam.New(baseNode, prop, speed)
    local self = PublicSpeedcam:Adopt(baseNode)
    self.prop = prop
    self.speed = speed
    self.lastFlash = 0
    return self
end

function PublicSpeedcam:Destroy()
    PublicSpeedcam.Super.Destroy(self)

    if self.prop then
        self.prop:Destroy()
        self.prop = nil
    end
end

function PublicSpeedcam.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local prop = worldEditorMod.WorldObject.FromClientData(clData.prop)
    return PublicSpeedcam.New(baseNode, prop, clData.speed)
end

m.PublicSpeedcam = PublicSpeedcam