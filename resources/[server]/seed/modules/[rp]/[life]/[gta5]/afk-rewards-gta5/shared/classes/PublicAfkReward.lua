local m = iAm('afk-rewards-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicAfkReward = Class.Define('PublicAfkReward', { extends = worldEditorMod.WorldNode, manual = true })

function PublicAfkReward.GetEditorFields()
    return {
        {
            name = 'npc',
            label = 'npcs',
            type = 'node',
            nodeType = 'npcs',
        },
    }
end

function PublicAfkReward.GetEditorProperties()
    return {
        label = i18n('node_type_afk_rewards_label'),
        icon = 'hourglass_empty',
        description = i18n('node_type_afk_rewards_description')
    }
end

m.PublicAfkReward = PublicAfkReward
worldEditorMod.RegisterNodeType('afk-rewards', PublicAfkReward)
