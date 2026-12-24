--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('surgeon-gta5')
local CFG = m:CFG()

local ERR_MONEY <const> = 0x1
local ERR_TOKEN <const> = 0x2

local FREE_GRANT_SECONDS <const> = 30 * 60
local FACE_FEATURES <const> = 20

local freeGrants = {}
local busy = {}

function m.GrantFreeSurgery(playerId)
    freeGrants[playerId] = os.time() + FREE_GRANT_SECONDS
end

local function clampNumber(v, min, max)
    v = tonumber(v)

    if not v or v ~= v then
        return nil
    end

    return math.max(min, math.min(max, v))
end

local function sanitize(skinUpdates)
    if type(skinUpdates) ~= 'table' then
        return nil
    end

    local clean = {}

    if type(skinUpdates.head) == 'table' then
        local h = skinUpdates.head

        clean.head = {
            motherId = math.tointeger(clampNumber(h.motherId, 0, 45)),
            fatherId = math.tointeger(clampNumber(h.fatherId, 0, 45)),
            shapeMix = clampNumber(h.shapeMix, 0.0, 1.0),
            skinMix = clampNumber(h.skinMix, 0.0, 1.0)
        }
    end

    if type(skinUpdates.faceFeatures) == 'table' then
        clean.faceFeatures = {}

        for index, scale in pairs(skinUpdates.faceFeatures) do
            local i = math.tointeger(tonumber(index))
            local s = clampNumber(scale, -1.0, 1.0)

            if i and i >= 0 and i < FACE_FEATURES and s then
                clean.faceFeatures[tostring(i)] = s
            end
        end
    end

    if not clean.head and not clean.faceFeatures then
        return nil
    end

    return clean
end

function m.ApplySkinUpdatesToCharacter(character, updates)
    local skin = character.skin

    if type(skin) ~= 'table' then
        return false
    end

    if updates.head then
        skin.head = skin.head or {}

        for key, value in pairs(updates.head) do
            skin.head[key] = value
        end
    end

    if updates.faceFeatures then
        skin.faceFeatures = skin.faceFeatures or {}

        for key, value in pairs(updates.faceFeatures) do
            skin.faceFeatures[key] = value
        end
    end

    SEED.SaveCharacter(character)

    return true
end

local function operate(playerId, skinUpdates, pay)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local updates = sanitize(skinUpdates)

    if not character or not updates or busy[playerId] then
        return ERR_MONEY
    end

    busy[playerId] = true

    local err = pay(player)

    if not err then
        m.ApplySkinUpdatesToCharacter(character, updates)
    end

    busy[playerId] = nil

    return err
end

m:OnNetCb('pay', function(playerId, reply, paymentMethod, skinUpdates)
    reply(operate(playerId, skinUpdates, function(player)
        local eco = Modules.Get('economy')
        local price = math.floor((eco and eco.SA and eco.SA(CFG.Price or 50000, eco.AT.LIFE_COSTS) or CFG.Price or 50000) + 0.5)
        local payment = Modules.Get('payment-gateway-gta5')

        if price > 0 and not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'surgeon' })) then
            return ERR_MONEY
        end

        return nil
    end))
end)

m:OnNetCb('payWithToken', function(playerId, reply, _, skinUpdates)
    reply(operate(playerId, skinUpdates, function(player)
        local S = Modules.Get('inventory') and Modules.Get('inventory').Internal
        local inv = S and S.characterInventory(player)

        for _, record in ipairs(inv and inv.items or {}) do
            if record.name == m.FreeSurgeryTokenItem then
                S.removeAmount(inv, record, 1)
                return nil
            end
        end

        return ERR_TOKEN
    end))
end)

m:OnNetCb('tryToApplySurgery', function(playerId, reply, skinUpdates)
    reply(operate(playerId, skinUpdates, function()
        if (freeGrants[playerId] or 0) < os.time() then
            return ERR_TOKEN
        end

        freeGrants[playerId] = nil
        return nil
    end))
end)

m:OnNet('cancelSurgery', function(playerId)
    freeGrants[playerId] = nil
end)

AddEventHandler('playerDropped', function()
    freeGrants[source] = nil
    busy[source] = nil
end)
