--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')

local worldEditorMod = Modules.Get('world-editor')

local entityStreamer = Modules.Get('entity-streamer')

local PublicPrisonGuard = m.PublicPrisonGuard

function PublicPrisonGuard.New(baseNode, model, coords, grounded)
    local self = PublicPrisonGuard:Adopt(baseNode)
    self.model = model
    self.coords = coords
    self.grounded = grounded
    self.deadGt = nil
    self.pedHandle = nil

    self:Spawn()

    return self
end

function PublicPrisonGuard:Spawn()
    local streamablePed <const> = entityStreamer.StreamableEntity(rageE.EntityType.Ped, self.model, self.coords)
    self.streamablePed = streamablePed

    streamablePed:SetStreamingDistance(424.0)

    streamablePed:on("streamedIn", function(pedHandle)
        SetPedAsCop(pedHandle, true)
        SetPedCombatAttributes(pedHandle, 0, true)
        SetPedCombatMovement(pedHandle, 0)
        SetPedFleeAttributes(pedHandle, 0, false)
        SetPedAccuracy(pedHandle, 50)
        SetPedCombatRange(pedHandle, self.grounded and 1 or 2)

        SetPedRelationshipGroupHash(pedHandle, m.bolingbrokeGuardsGroupHash)

        if self.grounded then
            GiveWeaponToPed(pedHandle, `WEAPON_COMBATPISTOL`, 999, false, false)
            SetCurrentPedWeapon(pedHandle, `WEAPON_COMBATPISTOL`, true)
            TaskStartScenarioInPlace(pedHandle, 'WORLD_HUMAN_COP_IDLES', 0, false)
        else
            GiveWeaponToPed(pedHandle, `WEAPON_HEAVYSNIPER`, 999, false, false)
            GiveWeaponComponentToPed(pedHandle, `WEAPON_HEAVYSNIPER`, `COMPONENT_AT_SCOPE_MAX`)
            SetCurrentPedWeapon(pedHandle, `WEAPON_HEAVYSNIPER`, true)
        end

        if self.deadGt then
            SetEntityHealth(pedHandle, 0)
        else
            SetPedArmour(pedHandle, 100)
        end

        self.pedHandle = pedHandle
    end)

    streamablePed:on("streamedOut", function()
        self.pedHandle = nil
    end)
end

function PublicPrisonGuard:Respawn()
    if self.streamablePed then
        self.streamablePed:Delete()
    end

    self.deadGt = nil
    self.pedHandle = nil
    self.streamablePed = nil

    self:Spawn()
end

function PublicPrisonGuard:Destroy()
    PublicPrisonGuard.Super.Destroy(self)

    if self.streamablePed then
        self.streamablePed:Delete()
        self.streamablePed = nil
    end
end

function PublicPrisonGuard.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords
    return PublicPrisonGuard.New(baseNode, clData.model, coords and vector4(coords.x, coords.y, coords.z, coords.w or 0.0) or nil, clData.grounded)
end
