--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tattoos-gta5')
local CFG = m:CFG()

local function hashOf(value)
    if type(value) == 'string' then
        return tonumber(value) or GetHashKey(value)
    end

    return type(value) == 'number' and math.floor(value) or nil
end

local function sameHash(a, b)
    return a ~= nil and b ~= nil and (a & 0xFFFFFFFF) == (b & 0xFFFFFFFF)
end

local function modelOf(character)
    return character.skin and character.skin.model or `mp_m_freemode_01`
end

function m.AddCharacterTattoo(character, collection, preset)
    local skin = character.skin
    if type(skin) ~= 'table' then
        return false
    end

    skin.decorations = skin.decorations or {}

    for _, decoration in ipairs(skin.decorations) do
        if sameHash(decoration.collectionHash, collection) and sameHash(decoration.nameHash, preset) then
            return true
        end
    end

    skin.decorations[#skin.decorations + 1] = { collectionHash = collection, nameHash = preset }
    return true
end

function m.RemoveCharacterTattoo(character, collection, preset)
    local decorations = character.skin and character.skin.decorations or {}

    for i = #decorations, 1, -1 do
        if sameHash(decorations[i].collectionHash, collection) and sameHash(decorations[i].nameHash, preset) then
            table.remove(decorations, i)
        end
    end
end

local function readList(list)
    if type(list) ~= 'table' or #list > 100 then
        return nil
    end

    local out = {}

    for i, entry in ipairs(list) do
        local collection, preset = type(entry) == 'table' and hashOf(entry.collection), type(entry) == 'table' and hashOf(entry.preset)

        if not collection or not preset then
            return nil
        end

        out[i] = { collection = collection, preset = preset }
    end

    return out
end

local paying = {}

m:OnNetCb('pay', function(playerId, reply, method, tattoos, removals, removeAll)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    tattoos, removals = readList(tattoos or {}), readList(removals or {})

    if not character or not tattoos or not removals or paying[playerId] or (#tattoos == 0 and #removals == 0) then
        return reply(0x4)
    end

    local model = modelOf(character)
    local price = 0

    for _, tattoo in ipairs(tattoos) do
        price = price + (m.GetTattooPrice(model, tattoo.collection, tattoo.preset) or CFG.DefaultTattooPrice or 0)
    end

    if removeAll == true then
        price = price + (CFG.RemoveTattoosPrice or 0)
    else
        price = price + #removals * (CFG.RemoveTattooPrice or 0)
    end

    paying[playerId] = true

    if price > 0 then
        local gateway = Modules.Get('payment-gateway-gta5')

        if not gateway or not gateway.Charge(player, price, method, { reason = 'tattoo' }) then
            paying[playerId] = nil
            return reply(0x1)
        end
    end

    for _, removal in ipairs(removals) do
        m.RemoveCharacterTattoo(character, removal.collection, removal.preset)
    end

    for _, tattoo in ipairs(tattoos) do
        m.AddCharacterTattoo(character, tattoo.collection, tattoo.preset)
    end

    SEED.SaveCharacter(character)
    paying[playerId] = nil

    reply(nil)
end)

SEED.On('player:dropped', function(player)
    if player then
        paying[player.source] = nil
    end
end)

IO.Debug('tattoos-gta5: server ready')
