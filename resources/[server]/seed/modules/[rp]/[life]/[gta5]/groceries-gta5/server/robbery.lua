--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local CFG = m:CFG()

local RESET_DELAY <const> = 5 * 60 * 1000
local ROB_DISTANCE <const> = 8.0
local CLERK_ATTACK_DELAY <const> = 4000
local CLERK_WEAPONS <const> = { 'WEAPON_PUMPSHOTGUN', 'WEAPON_PISTOL' }
local UNARMED <const> = GetHashKey('WEAPON_UNARMED')

local characterRobbedAt = {}

local function heists()
    return Modules.Get('heists-handler-gta5')
end

local function isPolice(player)
    local h = heists()
    return h ~= nil and h.IsOnDutyPolice ~= nil and h.IsOnDutyPolice(player) == true
end

local function robberyOf(playerId, groceryId)
    local grocery = m.GetServerGrocery(groceryId)
    local robbery = grocery and grocery.robbery

    if not robbery or robbery.robber ~= playerId or robbery.ended then
        return nil, nil
    end

    return grocery, robbery
end
m.RobberyOf = robberyOf

function m.EndRobbery(grocery, clerkState)
    local robbery = grocery.robbery

    if not robbery or robbery.ended then
        return
    end

    robbery.ended = true
    grocery.resetAt = GetGameTimer() + RESET_DELAY

    local data = grocery.netEvent.data

    if data.smasher then
        data.smasher = nil
        m.SendStoreEvent(grocery, 'groceries:tillSmasher', nil)
    end

    if clerkState and clerkState ~= data.clerkState then
        m.SetClerkState(grocery, clerkState, data.robber, data.weapon)
    end

    local h = heists()

    if h and h.AlertPolice then
        SEED.SetTimeout(60000, function()
            h.AlertPolice(m, 'stopNotifyRobbery', grocery.id)
        end)
    end
end

function m.PayRobbery(grocery)
    local robbery = grocery.robbery
    local player = robbery and SEED.GetPlayer(robbery.robber)

    if not robbery or robbery.ended or robbery.paid then
        return
    end

    robbery.paid = true

    if player then
        local reward = CFG.RobberyReward or { min = 75000, max = 90000 }
        local amount = math.random(math.floor(reward.min), math.floor(reward.max))
        local h = heists()

        if h and h.PayReward then
            h.PayReward(player, amount, 'grocery_robbery')
        else
            player:AddCurrency('black_cash', amount, 'grocery_robbery')
        end

        if h and h.RewardActivityInfluence then
            h.RewardActivityInfluence(player, grocery.coords, CFG.RobberyInfluencePoints)
        end

        m:EmitClient('robSuccess', player.source, amount)
    end

    m.EndRobbery(grocery, m.ClerkStates.FLED)
end

local function clerkAttacks(grocery, robbery)
    SEED.SetTimeout(CLERK_ATTACK_DELAY, function()
        if grocery.robbery ~= robbery or robbery.ended then
            return
        end

        local weapon = CLERK_WEAPONS[math.random(#CLERK_WEAPONS)]

        m.SetClerkState(grocery, m.ClerkStates.ATTACKING, robbery.robber, weapon)

        if GetPlayerName(robbery.robber) then
            m:EmitClient('clerkAttack', robbery.robber)
        end

        m.EndRobbery(grocery)
    end)
end

m:OnNetCb('canRob', function(playerId, reply, groceryId, hasTill)
    local player = SEED.GetPlayer(playerId)
    local grocery = m.GetServerGrocery(groceryId)

    if not player or not player:GetCharacter() or not grocery then
        return reply(false)
    end

    if not m.IsNear(player, grocery, ROB_DISTANCE) then
        return reply(false, i18n('groceries_robbery_too_far'))
    end

    if grocery.robbery or grocery.netEvent.data.clerkState ~= m.ClerkStates.IDLE then
        return reply(false, i18n('robbery_in_progress'))
    end

    if isPolice(player) then
        return reply(false, i18n('groceries_robbery_cooldown'))
    end

    local ped = player:GetPed()

    if ped == 0 or GetSelectedPedWeapon(ped) == UNARMED then
        return reply(false)
    end

    local now = os.time()

    if grocery.lastRobbedAt and now - grocery.lastRobbedAt < (CFG.RobberyCooldownMinutes or 90) * 60 then
        return reply(false, i18n('groceries_robbery_cooldown'))
    end

    local characterId = player:GetCharacterId()
    local last = characterRobbedAt[characterId]

    if last and now - last < (CFG.RobberyCharacterCooldownMinutes or 120) * 60 then
        return reply(false, i18n('groceries_robbery_cooldown'))
    end

    local h = heists()
    local required = CFG.RobberyPoliceAmountRequired or 0

    if h and h.RequiredCops then
        required = h.RequiredCops(required)
    end

    if h and h.CountOnDutyPolice and h.CountOnDutyPolice() < required then
        return reply(false, i18n('not_enough_cops'))
    end

    local robbery = {
        robber = playerId,
        startedAt = GetGameTimer(),
        hasTill = hasTill == true,
        hits = 0,
        misses = 0,
    }

    grocery.robbery = robbery
    grocery.resetAt = nil
    grocery.lastRobbedAt = now
    characterRobbedAt[characterId] = now

    m.SetClerkState(grocery, m.ClerkStates.HELD_UP, playerId)
    reply(true)

    if h and h.AlertPolice then
        h.AlertPolice(m, 'startNotifyRobbery', grocery.id)
    end

    if math.random(100) <= (CFG.RobberyClerkAttackChance or 0) then
        return clerkAttacks(grocery, robbery)
    end

    if not robbery.hasTill then
        SEED.SetTimeout(CFG.RobberyDuration, function()
            if grocery.robbery ~= robbery or robbery.ended then
                return
            end

            local robber = SEED.GetPlayer(robbery.robber)

            if not robber or not m.IsNear(robber, grocery, (CFG.RobberyDistanceToFail or 15.0) + 2.0) then
                return m.EndRobbery(grocery, m.ClerkStates.FLED)
            end

            m.PayRobbery(grocery)
        end)
    end
end)

m:OnNet('clerkUnthreatened', function(playerId, groceryId)
    local grocery, robbery = robberyOf(playerId, groceryId)

    if not grocery or robbery.alarmChecked then
        return
    end

    robbery.alarmChecked = true

    if math.random(100) > (CFG.RobberyAlarmChance or 0) then
        return
    end

    grocery.netEvent.data.alarmUntil = os.time() + m.StoreAlarmDuration
    m.SendStoreEvent(grocery, 'groceries:storeAlarm')
end)

m:OnNet('robberyFailed', function(playerId)
    for _, grocery in pairs(m.Groceries) do
        local robbery = grocery.robbery

        if robbery and robbery.robber == playerId and not robbery.ended then
            m.EndRobbery(grocery, m.ClerkStates.FLED)
        end
    end
end)

m:OnNet('clerkKilled', function(playerId, groceryId)
    local grocery = m.GetServerGrocery(groceryId)

    if not grocery or grocery.netEvent.data.clerkState ~= m.ClerkStates.ATTACKING or grocery.netEvent.data.robber ~= playerId then
        return
    end

    m.SetClerkState(grocery, m.ClerkStates.DEAD, grocery.netEvent.data.robber)
    grocery.resetAt = GetGameTimer() + RESET_DELAY
end)

m:OnNet('acceptRobberyNotify', function(playerId, groceryId)
    local player = SEED.GetPlayer(playerId)
    local h = heists()

    if not player or not isPolice(player) or not m.GetServerGrocery(groceryId) then
        return
    end

    for _, officerId in ipairs(h and h.GetOnDutyPolice() or {}) do
        local officer = officerId ~= playerId and SEED.GetPlayer(officerId)

        if officer then
            officer:Notify(('%s se rend sur le braquage de supérette.'):format(player:GetFullName() or player:GetName()))
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source

    for _, grocery in pairs(m.Groceries) do
        local robbery = grocery.robbery

        if robbery and robbery.robber == src and not robbery.ended then
            m.EndRobbery(grocery, m.ClerkStates.FLED)
        end
    end
end)
