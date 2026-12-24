--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('headbag-gta5')

if not m then
    return
end

local CFG = m:CFG() or {}
local REQUIRED_ITEM <const> = CFG.requiredItem or 'headbag'
local TOGGLE_REACH <const> = 3.0
local TOGGLE_COOLDOWN <const> = 1500

local lastToggle = {}

local function ensureItem()
    if not SEED.GetItem(REQUIRED_ITEM) then
        SEED.RegisterItem(REQUIRED_ITEM, 'Sac sur la tête', {
            category = 'tool',
            icon = 'headbag',
            weight = 0.4,
            description = 'Un sac opaque, pour cacher le visage de quelqu\'un.',
        })
    end

    return true
end

local function itemCount(player)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.GetItemCount then
        local inventoryId = player:GetSession('characterInventoryId')

        if not inventoryId then
            local character = player:GetCharacter()
            inventoryId = character and (character.inventoryId or character.id) or nil
        end

        if inventoryId then
            local count = inventory.GetItemCount(inventoryId, REQUIRED_ITEM)

            if count then
                return count
            end
        end
    end

    return player:GetItemCount(REQUIRED_ITEM)
end

local function takeBag(player)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.RemoveItemFromCharacter then
        return inventory.RemoveItemFromCharacter(player, REQUIRED_ITEM, 1) == true
    end

    return player:RemoveItem(REQUIRED_ITEM, 1)
end

local function giveBag(player)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.AddItemToCharacter then
        return inventory.AddItemToCharacter(player, REQUIRED_ITEM, 1) ~= nil
    end

    return player:AddItem(REQUIRED_ITEM, 1) ~= nil
end

local function isBagged(player)
    return Player(player.source).state.headbag == true
end

m:OnNet('toggleHeadbag', function(playerId, targetId)
    local player = SEED.GetPlayer(playerId)

    if not player or type(targetId) ~= 'number' then
        return
    end

    targetId = math.tointeger(targetId)

    local target = targetId and SEED.GetPlayer(targetId)

    if not target or target.source == player.source or not target:GetCharacter() then
        return
    end

    local now = GetGameTimer()

    if lastToggle[playerId] and now - lastToggle[playerId] < TOGGLE_COOLDOWN then
        return
    end

    lastToggle[playerId] = now

    local targetAt, playerAt = target:GetCoords(), player:GetCoords()

    if not targetAt or not playerAt or not (#(targetAt - playerAt) <= TOGGLE_REACH) then
        player:Notify(i18n('you_are_too_far_away'))
        return
    end

    local targetPed = target:GetPed()

    if targetPed == 0 or IsEntityDead(targetPed) then
        player:Notify(i18n('generic_error'))
        return
    end

    if isBagged(target) then
        Player(target.source).state.headbag = nil

        if not giveBag(player) then
            Player(target.source).state.headbag = true
            player:Notify(i18n('inventory_full'))
            return
        end

        m:EmitClient('printConsole', target.source, playerId, false)

        local logs = Modules.Get('logs')
        if logs then
            logs.Write('rp.headbag.removed', '${actor} a retiré le sac de ${target}', {
                actor = player,
                target = target,
            })
        end

        return
    end

    if itemCount(player) < 1 then
        player:Notify(i18n('items_not_in_inventory'))
        return
    end

    if not takeBag(player) then
        player:Notify(i18n('generic_error'))
        return
    end

    Player(target.source).state.headbag = true

    m:EmitClient('printConsole', target.source, playerId, true)

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('rp.headbag.placed', '${actor} a mis un sac sur la tête de ${target}', {
            actor = player,
            target = target,
        })
    end
end)

AddEventHandler('playerDropped', function()
    lastToggle[source] = nil
end)

m:OnStart(function()
    ensureItem()
end)

SEED.On('itemRegistered', function(item)
    if item.name == REQUIRED_ITEM then
        ensureItem()
    end
end)
