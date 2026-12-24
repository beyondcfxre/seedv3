--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('containers-heists-gta5')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicContainerHeist = m.PublicContainerHeist

function PublicContainerHeist.New(baseNode, coords, state, propFull, propEmpty, rewardRetrieved)
    local self = PublicContainerHeist:Adopt(baseNode)
    self.coords = coords
    self.pos = coords
    self.state = state or 'available'
    self.rewardPropFull = propFull
    self.rewardPropEmpty = propEmpty
    self.rewardRetrieved = rewardRetrieved

    self:Spawn()

    return self
end

function PublicContainerHeist:Spawn()
    local containerId = self.id
    local pos = self.coords

    local zonePos = pos.xyz
    local zone = target.Circle({ coords = zonePos, radius = 100, z = { -100.0, 100.0 } })
    zone:on('entered', function()
        m.onEnterZone(containerId)
    end)
    zone:on('exited', function()
        m.onExitZone(containerId)
    end)

    m.containersZones[containerId] = {
        zone = zone,
        pos = pos,
        state = self.state,
        isInitiator = false,
        lockPromptZone = nil,
        rewardPropFull = self.rewardPropFull,
        rewardPropEmpty = self.rewardPropEmpty,
        rewardRetrieved = self.rewardRetrieved or false,
        rewardPromptZone = nil,
        rewardTarget = nil,
        isLooting = false,
        minigameState = 'idle',
        _freeAnim = nil,
        entities = {
            containerEntity = nil,
            containerCollisionEntity = nil,
            lockEntity = nil,
            rewardEntity = nil,
        },
    }
end

function PublicContainerHeist:Destroy()
    PublicContainerHeist.Super.Destroy(self)

    local containerId = self.id
    local cd = m.containersZones[containerId]
    if not cd then
        return
    end

    if cd.zone:IsIn() then
        m.onExitZone(containerId)
    end

    cd.zone:Destroy()
    m.containersZones[containerId] = nil
end

function PublicContainerHeist.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.New(clData.nodeId, clData.label or clData.nodeId, clData.folderId)
    return PublicContainerHeist.New(
        baseNode,
        clData.coords and vector4(clData.coords.x, clData.coords.y, clData.coords.z, clData.coords.w or 0.0) or nil,
        clData.state,
        clData.propFull,
        clData.propEmpty,
        clData.rewardRetrieved
    )
end
