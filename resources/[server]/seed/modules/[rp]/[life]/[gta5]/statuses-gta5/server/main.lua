--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')

local CFG = m:CFG()

local PRESETS <const> = m.ConsumablesAnimPresets or { EAT = 0, DRINK = 1 }

local CATALOGUE <const> = {
    { name = 'cs_meteorite', label = 'Meteorite', weight = 0.1, statuses = { hunger = 20 } },
    { name = 'cs_chips', label = 'Chips', weight = 0.1, statuses = { hunger = 20 } },
    { name = 'cs_mixapero', label = 'Mix apéritif', weight = 0.1, statuses = { hunger = 20 } },
    { name = 'cs_cookie', label = 'Cookie', weight = 0.1, statuses = { hunger = 20 } },
    { name = 'cs_donut', label = 'Donut', weight = 0.1, statuses = { hunger = 25 } },
    { name = 'cs_hotdog', label = 'Hotdog', weight = 0.2, statuses = { hunger = 40 } },
    { name = 'cs_cheeseburger', label = 'Cheeseburger', weight = 0.3, statuses = { hunger = 45 } },
    { name = 'cs_burger', label = 'Burger', weight = 0.3, statuses = { hunger = 50 } },
    { name = 'cs_fries', label = 'Frites', weight = 0.2, statuses = { hunger = 35 } },
    { name = 'cs_ecola', label = 'eCola', weight = 0.3, statuses = { thirst = 40 }, drink = true },
    { name = 'cs_sprunk', label = 'Sprunk', weight = 0.3, statuses = { thirst = 40 }, drink = true },
    { name = 'cs_redbull', label = 'Boisson énergisante', weight = 0.3, statuses = { thirst = 30 }, drink = true },
    { name = 'cs_jusfruit', label = 'Jus de fruits', weight = 0.3, statuses = { thirst = 35 }, drink = true },
    { name = 'cs_mojito', label = 'Mojito', weight = 0.3, statuses = { thirst = 20, alcohol = 15 }, drink = true },
    { name = 'cs_shooter', label = 'Shooter', weight = 0.1, statuses = { thirst = 5, alcohol = 20 }, drink = true },
    { name = 'cs_metreshooter', label = 'Mètre de shooters', weight = 1.0, statuses = { thirst = 10, alcohol = 60 }, drink = true },
    { name = 'cs_rhumcoca', label = 'Rhum coca', weight = 0.3, statuses = { thirst = 20, alcohol = 15 }, drink = true },
    { name = 'cs_rhumfruit', label = 'Rhum fruits', weight = 0.3, statuses = { thirst = 20, alcohol = 15 }, drink = true },
    { name = 'cs_sex_and_the_beach', label = 'Sex on the beach', weight = 0.3, statuses = { thirst = 20, alcohol = 15 }, drink = true },
    { name = 'cs_teqpaf', label = 'Tequila paf', weight = 0.1, statuses = { thirst = 5, alcohol = 20 }, drink = true },
    { name = 'cs_tequila', label = 'Tequila', weight = 0.3, statuses = { thirst = 10, alcohol = 20 }, drink = true },
    { name = 'cs_vodkafruit', label = 'Vodka fruits', weight = 0.3, statuses = { thirst = 20, alcohol = 15 }, drink = true },
    { name = 'cs_vodkaredbull', label = 'Vodka énergisante', weight = 0.3, statuses = { thirst = 20, alcohol = 15 }, drink = true },
}

local DEFAULT_MIN_DURATION <const> = 5000

local function statusList(statuses)
    local list = {}

    if type(statuses) ~= 'table' then
        return list
    end

    if type(statuses[1]) == 'string' then
        return { { statuses[1], tonumber(statuses[2]) or 0 } }
    end

    if type(statuses[1]) == 'table' then
        for _, pair in ipairs(statuses) do
            if type(pair[1]) == 'string' and tonumber(pair[2]) then
                list[#list + 1] = { pair[1], tonumber(pair[2]) }
            end
        end

        return list
    end

    for statusType, amount in pairs(statuses) do
        if type(statusType) == 'string' and tonumber(amount) then
            list[#list + 1] = { statusType, tonumber(amount) }
        end
    end

    table.sort(list, function(a, b) return a[1] < b[1] end)

    return list
end

local function isConsumable(item)
    return item and #statusList(item.statuses) > 0
end

local function animPresetOf(item)
    if type(item.consumableAnimPreset) == 'number' then
        return item.consumableAnimPreset
    end

    for _, status in ipairs(statusList(item.statuses)) do
        if status[1] == 'thirst' or status[1] == 'alcohol' then
            return PRESETS.DRINK
        end
    end

    return PRESETS.EAT
end

local function clientConsumable(item)
    return {
        name = item.name,
        objectModel = item.objectModel,
        animPreset = animPresetOf(item),
        customAnim = item.consumableAnim,
        statuses = statusList(item.statuses),
    }
end

local function minDurationOf(item)
    local custom = type(item.consumableAnim) == 'table' and tonumber(item.consumableAnim.minDuration)
    return custom or DEFAULT_MIN_DURATION
end

local consuming = {}
local lastHealthAt = {}

local function applyStatuses(player, item)
    for _, status in ipairs(statusList(item.statuses)) do
        local statusType, amount = status[1], status[2]

        if statusType == (m.HEALTH_STATUS or 'health') then
            local cooldown = tonumber(item.healthCooldown) or 0
            local last = lastHealthAt[player.source]

            if not last or cooldown <= 0 or GetGameTimer() - last >= cooldown * 1000 then
                lastHealthAt[player.source] = GetGameTimer()
                m:EmitClient('healHealth', player.source, amount)
            end
        elseif GlobalCFG.Statuses and GlobalCFG.Statuses[statusType] then
            SEED.AddStatus(player, statusType, amount)
        end
    end
end

local function onUse(player, invItem)
    local item = invItem and SEED.GetItem(invItem.name)

    if not player or not isConsumable(item) or consuming[player.source] then
        return
    end

    consuming[player.source] = { name = item.name, at = GetGameTimer(), minDuration = minDurationOf(item) }

    m:EmitClient('statusItemUsed', player.source, item.name, invItem.label or item.label)
end

local equipped = {}

local function equipConsumables()
    local added = {}

    for name, item in pairs(SEED.Items or {}) do
        if not equipped[name] and isConsumable(item) then
            equipped[name] = true

            if not (item.actions and item.actions.use) then
                item:Action('use', i18n('use'), nil, onUse)
            end

            added[#added + 1] = clientConsumable(item)
        end
    end

    return added
end

local function allConsumables()
    local list = {}

    for name in pairs(equipped) do
        local item = SEED.GetItem(name)

        if isConsumable(item) then
            list[#list + 1] = clientConsumable(item)
        end
    end

    return list
end

m:OnNet('statusItemUsageDone', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local usage = consuming[playerId]

    consuming[playerId] = nil

    if not player or not usage then
        return
    end

    if GetGameTimer() - usage.at < usage.minDuration - 1500 then
        return
    end

    local item = SEED.GetItem(usage.name)

    if not item or (player:GetItemCount(usage.name) or 0) < 1 then
        return
    end

    if player:RemoveItem(usage.name, 1) == false then
        return
    end

    applyStatuses(player, item)
end)

m:OnNet('statusItemUsageAborted', function(playerId)
    consuming[playerId] = nil
end)

local lastConsumed = {}

m:OnNet('consumeStatus', function(playerId, statusType)
    local player = SEED.GetPlayer(playerId)
    local consumption = CFG.StatusesConsumption and tonumber(CFG.StatusesConsumption[statusType])
    local character = player and player:GetCharacter()

    if not character or not consumption or consumption <= 0 or not GlobalCFG.Statuses[statusType] then
        return
    end

    lastConsumed[playerId] = lastConsumed[playerId] or {}

    local last = lastConsumed[playerId][statusType]

    if last and GetGameTimer() - last < 100 * 1000 then
        return
    end

    lastConsumed[playerId][statusType] = GetGameTimer()

    local status = character.statuses and character.statuses[statusType]
    local amount = type(status) == 'table' and tonumber(status.amount) or tonumber(status) or 0

    if amount <= 0 then
        return
    end

    if type(status) == 'table' and status.isBoostActivated then
        local percentages = CFG.StatusesConsumptionBoostLevelPercentages and CFG.StatusesConsumptionBoostLevelPercentages[statusType]
        local percent = percentages and percentages[('level%d'):format(tonumber(status.boostLevel) or 1)]

        if percent then
            consumption = consumption * percent / 100
        end
    end

    SEED.SetStatus(player, statusType, amount - consumption)
end)

SEED.On('player:characterSelected', function(player)
    if player and player.source then
        m:EmitClient('registerAdditionalConsumables', player.source, allConsumables())
    end
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    consuming[playerId] = nil
    lastConsumed[playerId] = nil
    lastHealthAt[playerId] = nil
end)

CreateThread(function()
    while not DB or not DB.IsReady() do
        Wait(500)
    end

    Wait(3000)

    for _, entry in ipairs(CATALOGUE) do
        if not SEED.GetItem(entry.name) then
            SEED.RegisterItem(entry.name, entry.label, {
                category = 'consumable',
                weight = entry.weight,
                statuses = entry.statuses,
                consumableAnimPreset = entry.drink and PRESETS.DRINK or PRESETS.EAT,
            })
        end
    end

    equipConsumables()

    local list = allConsumables()

    IO.Debug(('statuses-gta5: %d consumable(s)'):format(#list))

    m:EmitClient('registerAdditionalConsumables', -1, list)

    while true do
        Wait(30000)

        local added = equipConsumables()

        for _, consumable in ipairs(added) do
            m:EmitClient('registerSingleAdditionalConsumable', -1, consumable)
        end
    end
end)
