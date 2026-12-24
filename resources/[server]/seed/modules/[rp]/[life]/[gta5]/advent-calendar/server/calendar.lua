--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('advent-calendar')

if not m then
    return
end

local CFG = m:CFG()
local CLAIMS <const> = 'advent_claims'
local DOORS <const> = 24

local busy = {}

local function calendarById(id)
    for _, calendar in ipairs(CFG.Calendars or {}) do
        if calendar.Id == id then
            return calendar
        end
    end

    return nil
end

local function localDate()
    local t = SEED.GetSvLocalTime and SEED.GetSvLocalTime() or os.time()
    return os.date('!*t', t)
end

local function claimsKey(player, calendar)
    return ('%s:%s'):format(player:GetCharacterId(), calendar.Id)
end

local function claimsOf(player, calendar)
    local doc = DB.Get(CLAIMS, claimsKey(player, calendar))
    return type(doc) == 'table' and type(doc.days) == 'table' and doc.days or {}
end

local function giftsOf(rewards)
    local gifts = {}

    for _, reward in ipairs(rewards or {}) do
        local item = reward.Type == 'item' and SEED.GetItem(reward.Name)

        gifts[#gifts + 1] = {
            type = reward.Type == 'clothing' and 'item' or reward.Type,
            icon = reward.Type == 'item' and (item and item.icon or reward.Name) or nil,
            amount = reward.Amount,
            label = reward.Label or (item and item.label) or (reward.Type == 'vehicle' and reward.Model) or nil
        }
    end

    return gifts
end

local function snapshot(player, calendar, sealed, hasDuplicates)
    local date = localDate()
    local claimed = sealed and {} or claimsOf(player, calendar)
    local december = date.month == 12
    local doors = {}

    for day = 1, DOORS do
        local state = 'locked'

        if claimed[tostring(day)] then
            state = 'claimed'
        elseif december and day <= date.day then
            state = 'available'
        end

        doors[#doors + 1] = {
            day = day,
            state = state,
            reward = state == 'claimed' and giftsOf(calendar.Rewards[day]) or nil
        }
    end

    local now = os.time() * 1000
    local nextDoorAt = false

    if december and date.day < DOORS then
        local sinceMidnight = date.hour * 3600 + date.min * 60 + date.sec
        nextDoorAt = now + (86400 - sinceMidnight) * 1000
    end

    return {
        calendar = calendar.Id,
        sealed = sealed,
        hasDuplicates = hasDuplicates,
        doors = doors,
        now = now,
        nextDoorAt = nextDoorAt
    }
end

local function countOf(player, name)
    return player:GetItemCount(name) or 0
end

local function ownOpened(player, calendar)
    for _, item in ipairs(player:GetInventoryItems() or {}) do
        local extra = item.extra or {}

        if item.name == calendar.OpenedItem and tostring(extra.characterId) == tostring(player:GetCharacterId()) then
            return item
        end
    end

    return nil
end

local function canGive(player, reward)
    if reward.Type == 'bank' then
        local banking = Modules.Get('banking-gta5')
        return banking and banking.GetCharacterMainAccount(player:GetCharacterId()) ~= nil, 'noBankAccount'
    elseif reward.Type == 'item' then
        return SEED.GetItem(reward.Name) ~= nil, 'unavailable'
    elseif reward.Type == 'vehicle' then
        local vehicles = Modules.Get('vehicle')
        return vehicles and vehicles.GiveOwnedVehicle ~= nil, 'unavailable'
    elseif reward.Type == 'shop_tokens' then
        return true
    end

    return false, 'unavailable'
end

local function give(player, reward)
    if reward.Type == 'bank' then
        local banking = Modules.Get('banking-gta5')
        local account = banking.GetCharacterMainAccount(player:GetCharacterId())
        return banking.AddMoney(account, reward.Amount, 'deposit', {}, "Calendrier de l'Avent", true)
    elseif reward.Type == 'item' then
        return player:AddItem(reward.Name, reward.Amount or 1, reward.Extra) ~= nil
    elseif reward.Type == 'vehicle' then
        return Modules.Get('vehicle').GiveOwnedVehicle(player, reward.Model, nil, { purchaseOrigin = 3 }) ~= nil
    elseif reward.Type == 'shop_tokens' then
        player:AddCurrency('shop_tokens', reward.Amount or 0, 'advent_calendar')
        return true
    end

    return false
end

m:OnNetCb('unseal', function(playerId, reply, calendarId)
    local player = SEED.GetPlayer(playerId)
    local calendar = calendarById(calendarId)

    if not player or not calendar or not player:GetCharacterId() then
        return reply(false)
    end

    if ownOpened(player, calendar) or countOf(player, calendar.Item) < 1 then
        return reply(false)
    end

    if not player:RemoveItem(calendar.Item, 1) then
        return reply(false)
    end

    if not player:AddItem(calendar.OpenedItem, 1, { characterId = player:GetCharacterId() }) then
        player:AddItem(calendar.Item, 1)
        return reply(false)
    end

    reply(true)
    m:EmitClient('open', playerId, snapshot(player, calendar, false, countOf(player, calendar.Item) > 0))
end)

m:OnNetCb('claim', function(playerId, reply, calendarId, day)
    local player = SEED.GetPlayer(playerId)
    local calendar = calendarById(calendarId)
    day = math.tointeger(tonumber(day))

    if not player or not calendar or not day or day < 1 or day > DOORS or busy[playerId] then
        return reply(false, 'unavailable')
    end

    if not ownOpened(player, calendar) then
        return reply(false, 'unavailable')
    end

    local date = localDate()

    if date.month ~= 12 or day > date.day then
        return reply(false, 'locked')
    end

    local days = claimsOf(player, calendar)

    if days[tostring(day)] then
        return reply(false, 'alreadyClaimed')
    end

    local rewards = calendar.Rewards[day] or {}

    for _, reward in ipairs(rewards) do
        local ok, errorKey = canGive(player, reward)

        if not ok then
            return reply(false, errorKey or 'unavailable')
        end
    end

    busy[playerId] = true
    days[tostring(day)] = os.time()
    DB.Set(CLAIMS, claimsKey(player, calendar), { days = days })

    for _, reward in ipairs(rewards) do
        local ok, given = pcall(give, player, reward)

        if not ok or not given then
            IO.Warn(('advent-calendar: reward %s of day %d not given to %s'):format(tostring(reward.Type), day, player:GetCharacterId()))
        end
    end

    busy[playerId] = nil
    reply(true, giftsOf(rewards))
end)

local function register(name, label, description)
    local item = SEED.GetItem(name)

    if not item and SEED.RegisterItem then
        item = SEED.RegisterItem(name, label, { category = 'misc', icon = name, weight = 0.5, description = description })
    end

    return item
end

m:OnStart(function()
    for _, calendar in ipairs(CFG.Calendars or {}) do
        local sealed = register(calendar.Item, calendar.Label, calendar.Description)
        local opened = register(calendar.OpenedItem, calendar.Label, calendar.Description)

        if sealed and sealed.Action then
            sealed:Action('use', i18n('use'), nil, function(player)
                if player and player.source then
                    m:EmitClient('open', player.source, snapshot(player, calendar, true, false))
                end
            end)
        end

        if opened and opened.Action then
            opened:Action('use', i18n('use'), nil, function(player, invItem)
                local extra = invItem and invItem.extra or {}

                if extra.characterId and tostring(extra.characterId) ~= tostring(player:GetCharacterId()) then
                    return player:Notify("Ce calendrier appartient à quelqu'un d'autre.")
                end

                m:EmitClient('open', player.source, snapshot(player, calendar, false, countOf(player, calendar.OpenedItem) > 1))
            end)
        end
    end
end)

AddEventHandler('playerDropped', function()
    busy[source] = nil
end)
