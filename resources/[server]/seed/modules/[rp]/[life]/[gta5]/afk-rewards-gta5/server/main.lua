--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('afk-rewards-gta5')
local CFG = m:CFG()

local NPC_REACH <const> = 6.0
local MOVE_TOLERANCE <const> = 3.0
local TICK_MS <const> = 5000
local RANK_ORDER <const> = { 'vip', 'vip+', 'mvp', 'elite', 'prestige' }

local sessions = {}

local function rankIndex(name)
    if type(name) ~= 'string' then
        return 0
    end

    name = name:gsub('_limited$', '')

    for i = 1, #RANK_ORDER do
        if RANK_ORDER[i] == name then
            return i
        end
    end

    return 0
end

local function playerRank(player)
    local ok, account = pcall(player.GetAccount, player)
    local best = 0

    if ok and type(account) == 'table' then
        for key, group in pairs(account.addonGroups or {}) do
            local name = type(group) == 'table' and group.name or group

            if type(name) ~= 'string' and type(key) == 'string' then
                name = key
            end

            best = math.max(best, rankIndex(name))
        end

        if type(account.extra) == 'table' then
            best = math.max(best, rankIndex(account.extra.rank))
        end
    end

    return RANK_ORDER[best]
end

local function tierOf(player)
    local rank = playerRank(player)
    local fallback = CFG.tiers[1]

    for _, tier in ipairs(CFG.tiers) do
        if rank and tier.role == rank then
            return tier
        end
    end

    return fallback
end

local function nearNode(playerId)
    local editor = Modules.Get('world-editor')
    local ped = GetPlayerPed(playerId)

    if not editor or ped == 0 then
        return false
    end

    local coords = GetEntityCoords(ped)
    local nodes = editor.GetNodesOfType('afk-rewards')

    for _, node in ipairs(nodes) do
        local npc = node.npc

        if type(npc) == 'string' then
            npc = editor.GetNode(npc)
        end

        local c = type(npc) == 'table' and npc.coords

        if not node.nodeDisabled and c and c.x and #(coords - vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0)) <= NPC_REACH then
            return true
        end
    end

    return #nodes == 0 or false
end

local function stop(playerId)
    sessions[playerId] = nil
end

local function pay(player, amount)
    local banking = Modules.Get('banking-gta5')
    local charId = player:GetCharacterId()
    local account = banking and charId and banking.GetCharacterMainAccount and banking.GetCharacterMainAccount(charId)

    if account and banking.AddMoney then
        local ok = pcall(banking.AddMoney, account, amount, 'afk_reward', {}, 'Récompense AFK', true)

        if ok then
            return
        end
    end

    player:AddCurrency('cash', amount, 'afk_reward')
end

m:OnNet('requestAfkRewardsMenu', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacterId() or not nearNode(playerId) then
        return
    end

    local tier = tierOf(player)

    sessions[playerId] = {
        tier = tier,
        coords = GetEntityCoords(GetPlayerPed(playerId)),
        nextPayAt = GetGameTimer() + tier.timeRequiredSecs * 1000,
    }

    m:EmitClient('openAfkRewardsMenu', playerId, tier.role, CFG.tiers)
end)

m:OnNet('exitAfkRewardsZone', function(playerId)
    stop(playerId)
end)

AddEventHandler('playerDropped', function()
    stop(source)
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(TICK_MS)

            local nowMs = GetGameTimer()

            for playerId, session in pairs(sessions) do
                local player = SEED.GetPlayer(playerId)
                local ped = GetPlayerPed(playerId)

                if not player or ped == 0 or #(GetEntityCoords(ped) - session.coords) > MOVE_TOLERANCE then
                    stop(playerId)
                elseif nowMs >= session.nextPayAt then
                    session.nextPayAt = nowMs + session.tier.timeRequiredSecs * 1000

                    local amount = session.tier.amount
                    local eco = Modules.Get('economy')

                    if eco and eco.SA and eco.AT and eco.AT.LEGAL_EARNINGS then
                        amount = math.floor(eco.SA(amount, eco.AT.LEGAL_EARNINGS))
                    end

                    pay(player, amount)
                    player:Notify(('Récompense AFK : +%d $'):format(amount))
                end
            end
        end
    end)
end)