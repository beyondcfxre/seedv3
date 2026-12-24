--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('gifts-system')
if not m then
    return
end

local CFG = m:CFG() or {}
local DAY_MS <const> = 24 * 60 * 60 * 1000

local function getGiftState(account)
    account.extra = account.extra or {}
    account.extra.gifts = account.extra.gifts or { count = 0, nextAt = 0 }
    return account.extra.gifts
end

local function readState(player)
    local account = player:GetAccount()

    if not account then
        return 0, 0
    end

    local state = getGiftState(account)
    local remaining = math.max(0, (state.nextAt or 0) - os.time())

    return math.max(0, math.min(CFG.GiftMax or 7, state.count or 0)), remaining * 1000
end

local function getRewardLabel(reward)
    if reward.rewards then
        return getRewardLabel(reward.rewards[1])
    end

    if reward.type == 'currency' then
        return SEED.LocalizeCurrency(reward.info.amount, reward.info.name, true)
    end

    if reward.type == 'item' then
        local item = SEED.GetItem(reward.info.name)
        return item and item.label or reward.info.name
    end

    if reward.type == 'server_rank.add' then
        return reward.info.name
    end

    return reward.type or 'gift'
end

local function applyReward(player, reward)
    if reward.rewards then
        local applied = true

        for _, subReward in ipairs(reward.rewards) do
            applied = applyReward(player, subReward) and applied
        end

        return applied
    end

    local inventory = Modules.Get('inventory')

    if reward.type == 'currency' then
        return player:AddCurrency(reward.info.name or 'cash', math.floor(reward.info.amount or 0), 'gift')
    end

    if reward.type == 'item' then
        if not SEED.GetItem(reward.info.name) then
            return false
        end

        local added = nil

        if inventory and inventory.AddItemToCharacter then
            added = inventory.AddItemToCharacter(player, reward.info.name, reward.info.amount or 1, reward.info.options and reward.info.options.extra)
        else
            added = player:AddItem(reward.info.name, reward.info.amount or 1, reward.info.options and reward.info.options.extra)
        end

        if not added then
            return false
        end

        player:SaveCharacter()
        return true
    end

    if reward.type == 'server_rank.add' then
        local account = player:GetAccount()

        if not account then
            return false
        end

        account.addonGroups = account.addonGroups or {}

        for _, group in ipairs(account.addonGroups) do
            if group.name == reward.info.name then
                local compensation = CFG.AlreadyOwnAddonGroupCompensation or 0
                account.shopTokens = (account.shopTokens or 0) + compensation
                SEED.EmitClient('gm:data', player.source, 'account:shopTokens:updated', account.shopTokens)
                SEED.SaveAccount(account)
                return true
            end
        end

        local duration = tonumber(reward.info.duration) or 0
        local group = {
            name = reward.info.name,
            expiresAt = duration > 0 and (os.time() + duration) or nil,
        }

        account.addonGroups[#account.addonGroups + 1] = group
        SEED.EmitClient('gm:data', player.source, 'account:addonGroup:added', group)
        SEED.SaveAccount(account)

        return true
    end

    return false
end

local function sendGiftData(player)
    local count, remaining = readState(player)
    local icons = {}

    for _, reward in ipairs(CFG.GiftRewards or {}) do
        if reward.type == 'item' and reward.info then
            local item = SEED.GetItem(reward.info.name)
            icons[reward.info.name] = item and item.icon or nil
        elseif reward.rewards then
            for _, subReward in ipairs(reward.rewards) do
                if subReward.type == 'item' then
                    local item = SEED.GetItem(subReward.info.name)
                    icons[subReward.info.name] = item and item.icon or nil
                end
            end
        end
    end

    m:EmitClient('setGiftData', player.source, count, remaining, icons)
end

m:OnNetCb('requestClaimGift', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local account = player and player:GetAccount()

    if not player or not account or not CFG.Enabled then
        return reply(0x1)
    end

    local state = getGiftState(account)
    local maxGifts = CFG.GiftMax or 7

    if (state.count or 0) >= maxGifts then
        return reply(0x1)
    end

    if (state.nextAt or 0) > os.time() then
        return reply(0x1)
    end

    local reward = (CFG.GiftRewards or {})[(state.count or 0) + 1]

    if not reward then
        return reply(0x1)
    end

    if not applyReward(player, reward) then
        return reply(0x1)
    end

    local label = getRewardLabel(reward)

    state.count = (state.count or 0) + 1

    local cooldown = tonumber(CFG.GiftCooldown) or 24 * 60 * 60
    state.nextAt = state.count >= maxGifts and 0 or (os.time() + cooldown)

    SEED.SaveAccount(account)
    sendGiftData(player)

    reply(nil, label)
end)

SEED.On('player:characterSelected', function(player)
    sendGiftData(player)
end)

AddEventHandler('playerJoining', function()
    local src = source
    SetTimeout(5000, function()
        local player = SEED.GetPlayer(src)
        if player and player:GetAccount() then
            sendGiftData(player)
        end
    end)
end)

exports('getGiftState', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if not player then return nil end
    local count, remaining = readState(player)
    return { count = count, remainingMs = remaining }
end)
