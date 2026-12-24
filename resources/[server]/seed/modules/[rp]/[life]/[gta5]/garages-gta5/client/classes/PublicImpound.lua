--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('garages-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicImpound = m.PublicImpound

function PublicImpound.New(baseNode, npc, type, isCayo, outCoords, blip)
    local self = PublicImpound:Adopt(baseNode)
    self.npc = npc
    self.type = type
    self.isCayo = isCayo
    self.outCoords = outCoords or {}
    self.blip = blip

    self:Spawn()

    return self
end

function PublicImpound:GetImpoundData()
    return {
        id = self.id,
        type = self.type,
        isCayo = self.isCayo,
        outCoords = self.outCoords,
    }
end

function PublicImpound:Spawn()
    self.npc.interactions = {
        {
            label = i18n('vehicles_pound_npc'),
            onSelect = function()
                m.currentPound = self:GetImpoundData()
                m.SetGarageDisplay(true, nil, false, true)
            end
        }
    }
    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, 'WORLD_HUMAN_CLIPBOARD')
    end)
end

function PublicImpound.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicImpound.New(
        baseNode,
        npc,
        clData.type,
        clData.isCayo,
        clData.outCoords,
        blip
    )
end
