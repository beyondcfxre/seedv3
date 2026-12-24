--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('arm-wrestling-gta5')

local worldEditorMod = Modules.Get('world-editor')

local entityStreamer = Modules.Get('entity-streamer')

local target = Modules.Get('target')

local parties = Modules.Get('player-parties')

local PublicArmWrestling = m.PublicArmWrestling

function PublicArmWrestling.New(baseNode, coords, spawn, inverseCam)
    local self = PublicArmWrestling:Adopt(baseNode)
    self.coords = coords
    self.spawn = spawn
    self.inverseCam = inverseCam

    self:Spawn()

    return self
end

function PublicArmWrestling:Spawn()
    self.zone = target.Circle({ coords = self.coords, radius = 5 })
    self.zone:on('exited', function()
        local party = parties.GetCurrentParty()
        if party and party.type == 'arm_wrestling' then
            parties.LeaveParty()
        end
    end)

    if self.spawn then
        self.streamableTable = entityStreamer.StreamableEntity(rageE.EntityType.Object, `prop_arm_wrestle_01`, self.coords)
        self.streamableTable:on('streamedIn', function(tableEntity)
            PlaceObjectOnGroundProperly(tableEntity, false)
            FreezeEntityPosition(tableEntity, true)
        end)
    end
end

function PublicArmWrestling:Destroy()
    PublicArmWrestling.Super.Destroy(self)

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end

    if self.streamableTable then
        self.streamableTable:Delete()
        self.streamableTable = nil
    end
end

function PublicArmWrestling.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicArmWrestling.New(
        baseNode,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil,
        clData.spawn,
        clData.inverseCam
    )
end
