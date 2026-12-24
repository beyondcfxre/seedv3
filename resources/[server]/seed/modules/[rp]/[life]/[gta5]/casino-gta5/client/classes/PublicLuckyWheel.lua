--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('casino-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicLuckyWheel = m.PublicLuckyWheel

function PublicLuckyWheel.New(baseNode, label, coords, heading, baseModel, wheelModel, cooldownSeconds, spinDurationMs, rotationsMin, rotationsMax, segments)
    local self = PublicLuckyWheel:Adopt(baseNode)
    self.label = label
    self.coords = coords
    self.heading = heading
    self.baseModel = baseModel
    self.wheelModel = wheelModel
    self.cooldownSeconds = cooldownSeconds
    self.spinDurationMs = spinDurationMs
    self.rotationsMin = rotationsMin
    self.rotationsMax = rotationsMax
    self.segments = segments or {}

    self:Spawn()

    return self
end

function PublicLuckyWheel.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return PublicLuckyWheel.New(
        baseNode,
        clData.label,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil,
        clData.heading,
        clData.baseModel,
        clData.wheelModel,
        clData.cooldownSeconds,
        clData.spinDurationMs,
        clData.rotationsMin,
        clData.rotationsMax,
        clData.segments
    )
end

function PublicLuckyWheel:Spawn()
    m.SpawnLuckyWheel(self)
end

function PublicLuckyWheel:Destroy()
    PublicLuckyWheel.Super.Destroy(self)
    m.DestroyLuckyWheel(self)
end

m.PublicLuckyWheel = PublicLuckyWheel