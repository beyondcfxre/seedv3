--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-market-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local netEvents = Modules.Get('net-event')

local PublicDropZone = m.PublicDropZone

function PublicDropZone.New(baseNode, coords, startPos)
    local self = PublicDropZone:Adopt(baseNode)
    self.coords = coords
    self.startPos = startPos

    self:Spawn()

    return self
end

function PublicDropZone:Spawn()
    self.netEvent = netEvents.NetEvent(m.DropZoneNetEventId(self.id), self.coords, 0, {}, CFG.DropZoneRadius)

    self.netEvent:on('subscribed', function()
        m.OnDropZoneEntered(self)
    end)

    self.netEvent:on('unsubscribed', function()
        m.OnDropZoneExited(self)
    end)
end

function PublicDropZone:Destroy()
    PublicDropZone.Super.Destroy(self)

    m.OnDropZoneDestroyed(self)

    netEvents.NetEvent.List[self.netEvent:GetId()] = nil
end

function PublicDropZone.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    local startPos = clData.startPos and vector3(clData.startPos.x, clData.startPos.y, clData.startPos.z) or nil
    return PublicDropZone.New(baseNode, coords, startPos)
end

m.PublicDropZone = PublicDropZone