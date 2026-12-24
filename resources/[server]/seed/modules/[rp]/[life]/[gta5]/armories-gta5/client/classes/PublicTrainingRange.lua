--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('armories-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicTrainingRange = m.PublicTrainingRange

function PublicTrainingRange.New(baseNode, npc, possibleTargets)
    local self = PublicTrainingRange:Adopt(baseNode)
    self.npc = npc
    self.possibleTargets = possibleTargets or {}

    self:Spawn()

    return self
end

function PublicTrainingRange:Spawn()
    self.npc.interactions = {
        {
            label = i18n('training_range'),
            icon = 'crosshair',
            onSelect = function()
                m.OpenTrainingMenu(self)
            end
        }
    }
end

function PublicTrainingRange.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)

    local targets = {}
    for i = 1, #(clData.possibleTargets or {}) do
        local target = clData.possibleTargets[i]
        targets[i] = vector3(target.x, target.y, target.z)
    end

    return PublicTrainingRange.New(baseNode, npc, targets)
end

m.PublicTrainingRange = PublicTrainingRange