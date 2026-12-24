--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local INTERACTION_DISTANCE <const> = 2.0

local PublicPrisonPed = m.PublicPrisonPed

function PublicPrisonPed.New(baseNode, model, coords, role, defaultComp, scenarioName, animDict, animName)
    local self = PublicPrisonPed:Adopt(baseNode)
    self.model = model
    self.coords = coords
    self.role = role
    self.defaultComp = defaultComp
    self.scenarioName = scenarioName
    self.animDict = animDict
    self.animName = animName

    self:Spawn()

    return self
end

function PublicPrisonPed:Spawn()
    local npc <const> = npcsMod.CreateLocalNpc(GetHashKey(self.model), self.coords.xyz, self.coords.w, "Gardien de prison", m.GetPrisonPedInteractions(self.role), INTERACTION_DISTANCE)
    self.npc = npc

    npc:on('streamedIn', function(ped)
        if self.defaultComp then
            SetPedDefaultComponentVariation(ped)
        end

        FreezeEntityPosition(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        SetEntityInvincible(ped, true)

        SetPedRelationshipGroupHash(ped, m.bolingbrokeGuardsGroupHash)

        if self.animDict and self.animDict ~= '' then
            local freeDict = GAME.RequestAnimDict(self.animDict)
            TaskPlayAnim(ped, self.animDict, self.animName, 8.0, 8.0, -1, 1, 0.0, false, false, false)
            freeDict()
        elseif self.scenarioName and self.scenarioName ~= '' then
            TaskStartScenarioInPlace(ped, self.scenarioName, 0, false)
        end
    end)
end

function PublicPrisonPed:Destroy()
    PublicPrisonPed.Super.Destroy(self)

    self.npc:Destroy()
    self.npc = nil
end

function PublicPrisonPed.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords

    return PublicPrisonPed.New(baseNode, clData.model, vector4(coords.x, coords.y, coords.z, coords.w or 0.0), clData.role, clData.defaultComp, clData.scenarioName, clData.animDict, clData.animName)
end
