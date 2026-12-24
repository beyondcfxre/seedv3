--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('scratch-cards-gta5')
local CFG = m:CFG()

local ICONS <const> = 9
local BOXES <const> = 9
local MATCH <const> = 3

local cards = {}

local function formatMoney(amount)
    local s = tostring(math.floor(amount)):reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', '')
    return s .. ' $'
end

local function drawBoxes(winIcon)
    local boxes, counts = {}, {}

    if winIcon then
        for _ = 1, MATCH do
            boxes[#boxes + 1] = winIcon
        end

        counts[winIcon] = MATCH
    end

    while #boxes < BOXES do
        local icon = math.random(1, ICONS)

        if icon ~= winIcon and (counts[icon] or 0) < MATCH - 1 then
            counts[icon] = (counts[icon] or 0) + 1
            boxes[#boxes + 1] = icon
        end
    end

    for i = #boxes, 2, -1 do
        local j = math.random(1, i)
        boxes[i], boxes[j] = boxes[j], boxes[i]
    end

    return boxes
end

local function pay(player, card)
    if card.win and not card.paid then
        card.paid = true
        player:AddCurrency('cash', card.jackpot, 'scratch_card')
    end
end

local function openCard(player, name)
    local playerId = player.source
    local cardCfg = CFG.Cards[name]
    local current = cards[playerId]

    if not cardCfg then
        return false
    end

    if current then
        pay(player, current)
        cards[playerId] = nil
    end

    if (player:GetItemCount(name) or 0) < 1 or not player:RemoveItem(name, 1) then
        return false
    end

    local win = math.random(1, math.max(1, cardCfg.odds or 100)) == 1
    local winIcon = win and math.random(1, ICONS) or nil
    local jackpotStr = formatMoney(cardCfg.jackpot or 0)
    local themes = cardCfg.themes or { cardCfg.theme }

    cards[playerId] = { name = name, win = win, paid = false, jackpot = cardCfg.jackpot or 0 }

    m:EmitClient('scratch:open', playerId, {
        theme = themes[math.random(1, #themes)],
        boxes = drawBoxes(winIcon),
        prizes = winIcon and { [tostring(winIcon)] = jackpotStr } or {},
        prizesRecapStr = win and jackpotStr or '',
        jackpot = jackpotStr,
        remaining = player:GetItemCount(name) or 0,
    })

    return true
end

m:OnNet('scratch:collect', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local card = cards[playerId]

    if player and card then
        pay(player, card)
    end
end)

m:OnNet('scratch:another', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local card = cards[playerId]

    if not player or not card then
        return
    end

    if not openCard(player, card.name) then
        m:EmitClient('scratch:noMore', playerId)
    end
end)

m:OnNet('scratch:closed', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local card = cards[playerId]

    if player and card then
        pay(player, card)
    end

    cards[playerId] = nil
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    local card = cards[playerId]
    local player = SEED.GetPlayer(playerId)

    if card and player then
        pcall(pay, player, card)
    end

    cards[playerId] = nil
end)

m:OnStart(function()
    local labels = { lucky_scratch = 'Lucky Scratch', lucky_scratch_deluxe = 'Lucky Scratch Deluxe' }

    for name, cardCfg in pairs(CFG.Cards or {}) do
        local item = SEED.GetItem(name)

        if not item and SEED.RegisterItem then
            item = SEED.RegisterItem(name, labels[name] or name, {
                category = 'misc',
                icon = name,
                weight = 0.01,
                description = ('Ticket à gratter. Gros lot : %s'):format(formatMoney(cardCfg.jackpot or 0)),
            })
        end

        if item and item.Action then
            item:Action('use', 'Gratter', nil, function(player)
                if player and player.source then
                    openCard(player, name)
                end
            end)
        end
    end
end)
