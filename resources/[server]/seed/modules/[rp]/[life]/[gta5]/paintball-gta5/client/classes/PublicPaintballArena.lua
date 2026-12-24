--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("paintball-gta5")

local worldEditorMod = Modules.Get("world-editor")

local npcsMod = Modules.Get("npcs")

local PublicPaintballArena = m.PublicPaintballArena

function PublicPaintballArena.New(baseNode, npc, teams, weapons, roundDuration, maxRounds, outfits)
    local self = PublicPaintballArena:Adopt(baseNode)
    self.npc = npc
    self.teams = teams or {}
    self.weapons = weapons or {}
    self.roundDuration = roundDuration
    self.maxRounds = maxRounds
    self.outfits = outfits or {}

    if m.OpenPaintballMenu then
        self.npc:SetInteractions({
            {
                label = i18nU("paintball_organizer"),
                icon = "user",
                onSelect = function()
                    m.OpenPaintballMenu(self)
                end
            }
        })
    end

    return self
end

function PublicPaintballArena.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)

    return PublicPaintballArena.New(baseNode, npc, clData.teams, clData.weapons, clData.roundDuration, clData.maxRounds, clData.outfits)
end
