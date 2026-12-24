--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local function addStatus(player, statusType, amount)
    if SEED.AddStatus then
        SEED.AddStatus(player, statusType, amount)
        return
    end

    local character = player:GetCharacter()
    local definition = GlobalCFG.Statuses and GlobalCFG.Statuses[statusType]

    if not character or not definition or not amount or amount == 0 then
        return
    end

    local status = character.statuses[statusType]

    if type(status) ~= 'table' then
        status = { amount = tonumber(status) or 0, maximum = definition.maximum or 100 }
        character.statuses[statusType] = status
    end

    status.maximum = tonumber(status.maximum) or definition.maximum or 100
    status.amount = math.max(0, math.min(status.maximum, (tonumber(status.amount) or 0) + (tonumber(amount) or 0)))

    SEED.EmitClient('status:amountUpdated', player.source, statusType, status.amount)
end

local function applyConsumable(player, item)
    local statuses = item.statuses

    if type(statuses) ~= 'table' then
        return false
    end

    for statusType, amount in pairs(statuses) do
        if statusType == 'health' then
            local ped = player:GetPed()

            if ped and ped ~= 0 and GetEntityHealth(ped) > 0 then
                local maxHealth = GetEntityMaxHealth(ped)
                SetEntityHealth(ped, math.min(maxHealth, GetEntityHealth(ped) + math.floor(amount)))
            end
        else
            addStatus(player, statusType, amount)
        end
    end

    return true
end

function m.RegisterConsumable(name, label, options)
    options = options or {}
    options.category = options.category or 'consumable'
    options.preset = options.preset or m.ItemPresets.CONSUMABLE

    local item = S.Register(name, label, options)

    if not item then
        return nil
    end

    item:Action('use', i18n('use'), nil, function(player, invItem)
        local now = os.time()
        local cooldown = (item.healthCooldown or 0)

        if cooldown > 0 then
            local lastUse = player:GetSession(('consumable:%s'):format(name)) or 0

            if now - lastUse < cooldown then
                player:Notify(i18n('action_repeated_too_fast'))
                return
            end
        end

        if not S.Consume(player, invItem, 1) then
            return
        end

        player:SetSession(('consumable:%s'):format(name), now)
        applyConsumable(player, item)

        SEED.Emit('item:consumed', player, item, invItem)
    end)

    return item
end

local defaults = {
    { 'water', 'Bouteille d’eau', { weight = 0.5, statuses = { thirst = 35 } } },
    { 'sandwich', 'Sandwich', { weight = 0.2, statuses = { hunger = 30 } } },
    { 'coffee', 'Café', { weight = 0.2, statuses = { thirst = 15 } } },
}

for i = 1, #defaults do
    local entry = defaults[i]

    if not SEED.GetItem(entry[1]) then
        m.RegisterConsumable(entry[1], entry[2], entry[3])
    end
end
