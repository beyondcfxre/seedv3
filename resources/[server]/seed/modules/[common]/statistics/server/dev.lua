--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local m = Modules.Get('statistics')

if not m then
    return
end

function m.DevSeed(count)
    count = math.min(500, math.max(1, count or 20))

    local players = SEED.GetLoadedPlayers()

    for i = 1, count do
        local player = players[math.random(1, math.max(1, #players))]
        local sourceIds = {}

        for id in pairs(m.Sources) do
            sourceIds[#sourceIds + 1] = id
        end

        local sourceId = #sourceIds > 0 and sourceIds[math.random(1, #sourceIds)] or 'unknown:?'
        local source = m.ResolveSource(sourceId)

        m.Record(m.EventKind.ACTION, {
            characterId = player and player:GetCharacterId() or nil,
            accountId = player and player:GetAccountId() or nil,
            source = source and source.id or sourceId,
            domain = source and source.domain or 'dev',
            flow = source and source.flow or nil,
            amount = math.random(1, 1000),
            meta = { dev = true, index = i },
        })
    end

    return count
end

SEED.AddCommand('statsdev', function(playerId, args)
    local count = tonumber(args[1]) or 20
    local created = m.DevSeed(count)

    m.FlushLedger()
    SEED.SendChatMessage(playerId, ('statistics: %d enregistrements de test créés'):format(created))
end, { help = 'Crée des enregistrements de statistiques de test' }, { permission = 'access_statistics', noStaffMode = true })
