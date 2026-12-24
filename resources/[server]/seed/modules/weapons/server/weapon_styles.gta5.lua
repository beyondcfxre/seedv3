--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

if not m then
    return
end

local S = m.Server

local UNLOCKED_EXTRA <const> = m.UNLOCKED_STYLES_EXTRA or 'unlockedWeaponStyles'
local COLLECTION <const> = 'weapon_styles'

local ERROR_FAILED <const> = 'failed'
local ERROR_ALREADY <const> = 'already_unlocked'
local ERROR_TOKENS <const> = 'not_enough_tokens'

local function findStyle(key)
    if type(m.WeaponStyles) ~= 'table' then
        return nil
    end

    for _, style in pairs(m.WeaponStyles) do
        if style.key == key then
            return style
        end
    end

    return nil
end

local function getUnlocked(player)
    local account = player:GetAccount()

    if not account then
        return {}
    end

    account.extra = account.extra or {}
    account.extra[UNLOCKED_EXTRA] = account.extra[UNLOCKED_EXTRA] or {}

    return account.extra[UNLOCKED_EXTRA]
end

local function pushUnlocked(player)
    SEED.EmitClient('gm:data', player.source, 'accountExtra:updated', {
        key = UNLOCKED_EXTRA,
        value = getUnlocked(player),
    })
end

function m.SetStyleUnlocked(player, key, unlocked)
    local styles = getUnlocked(player)

    if unlocked then
        styles[key] = true
    else
        styles[key] = nil
    end

    SEED.SaveAccount(player:GetAccount())
    pushUnlocked(player)
end

m:OnNetCb('buyWeaponStyle', function(playerId, reply, key)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or type(key) ~= 'string' then
        return reply(ERROR_FAILED)
    end

    if player:GetSession('weaponStyleBuy') then
        return reply('busy')
    end

    local style = findStyle(key)

    if not style then
        return reply(ERROR_FAILED)
    end

    local unlocked = getUnlocked(player)

    if unlocked[key] then
        return reply(ERROR_ALREADY)
    end

    local account = player:GetAccount()
    local price = tonumber(style.price) or 0

    if price > 0 and (not account or (account.shopTokens or 0) < price) then
        return reply(ERROR_TOKENS)
    end

    player:SetSession('weaponStyleBuy', true)

    if price > 0 then
        player:SetShopTokens((account.shopTokens or 0) - price)
    end

    m.SetStyleUnlocked(player, key, true)

    player:ClearSession('weaponStyleBuy')

    S.Log(player, 'weapons.style.bought', '${actor} a acheté le style ${style}', {
        style = key,
        price = price,
    })

    reply(nil)
end)

SEED.On('player:characterSelected', function(player)
    pushUnlocked(player)
end)

SEED.On('player:accountLoaded', function(player)
    pushUnlocked(player)
end)
