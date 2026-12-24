local m = iAm('afk-rewards-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicAfkReward = m.PublicAfkReward

function PublicAfkReward.New(baseNode, npc)
    local self = PublicAfkReward:Adopt(baseNode)
    self.npc = npc

    self:Spawn()

    return self
end

function PublicAfkReward:Spawn()
    self.npc.interactionTitle = 'AFK Zone'
    self.npc.interactions = {
        {
            label = 'Intéragir',
            icon = 'user',
            onSelect = function()
                m:EmitServer('requestAfkRewardsMenu')
            end
        }
    }
end

function PublicAfkReward.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    return PublicAfkReward.New(baseNode, npc)
end
