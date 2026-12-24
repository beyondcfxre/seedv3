--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('booster-packs-gta5')
local CFG = m:CFG()

local PACK_ITEM <const> = 'booster-pack'
local CARD_ITEM <const> = 'booster-card'

local opened = {}

local function drawCard(set)
    local total = 0

    for _, card in ipairs(set.cards) do
        total = total + (card.weight or 1)
    end

    local roll = math.random() * total

    for _, card in ipairs(set.cards) do
        roll = roll - (card.weight or 1)

        if roll <= 0 then
            return card
        end
    end

    return set.cards[#set.cards]
end

local function cardData(theme, card)
    return { id = card.id, title = card.title, mainImg = card.mainImg, theme = theme }
end

local function openPack(player)
    local playerId = player.source
    local theme = CFG.Pack.theme or 'unity-1'
    local set = m.CardSets and m.CardSets[theme]

    if opened[playerId] then
        return
    end

    if not set or #set.cards == 0 then
        return player:Notify(i18n('generic_error'))
    end

    if (player:GetItemCount(PACK_ITEM) or 0) < 1 then
        return
    end

    local cards = {}

    for i = 1, math.max(1, CFG.Pack.cardsPerPack or 1) do
        cards[i] = cardData(theme, drawCard(set))
    end

    local id = ('%d:%d'):format(playerId, GetGameTimer())
    opened[playerId] = { id = id, cards = cards }

    m:EmitClient('boosterPack:open', playerId, {
        id = id,
        label = set.label,
        theme = theme,
        accentColor = CFG.Pack.accentColor,
        cards = cards,
    })
end

m:OnNet('boosterPack:collect', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local pack = opened[playerId]

    if not player or not pack or pack.collected then
        return
    end

    pack.collected = true

    if not player:RemoveItem(PACK_ITEM, 1) then
        return
    end

    for _, card in ipairs(pack.cards) do
        if not player:AddItem(CARD_ITEM, 1, { card = card, label = card.title }) then
            player:Notify(i18n('not_enough_space'))
        end
    end
end)

m:OnNet('boosterPack:closed', function(playerId)
    opened[playerId] = nil
end)

AddEventHandler('playerDropped', function()
    opened[source] = nil
end)

m:OnStart(function()
    local pack = SEED.GetItem(PACK_ITEM) or (SEED.RegisterItem and SEED.RegisterItem(PACK_ITEM, 'Booster', {
        category = 'misc', icon = 'booster_pack', weight = 0.05, description = 'Un paquet de cartes à collectionner.',
    }))

    if pack and pack.Action then
        pack:Action('use', 'Ouvrir', nil, function(player)
            if player and player.source then
                openPack(player)
            end
        end)
    end

    local card = SEED.GetItem(CARD_ITEM) or (SEED.RegisterItem and SEED.RegisterItem(CARD_ITEM, 'Carte à collectionner', {
        category = 'misc', icon = 'booster_card', weight = 0.01, description = 'Une carte à collectionner.',
    }))

    if card and card.Action then
        card:Action('use', 'Regarder', nil, function(player, invItem)
            local data = invItem and invItem.extra and invItem.extra.card

            if player and player.source and type(data) == 'table' then
                m:EmitClient('boosterPack:viewCard', player.source, data)
            end
        end)
    end
end)