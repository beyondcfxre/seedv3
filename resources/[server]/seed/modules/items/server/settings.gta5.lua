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

m.Server = m.Server or {}

local S = m.Server

function S.FindItem(player, uid, name)
    if not player then
        return nil
    end

    local ok, items = pcall(function()
        return player:GetInventoryItems()
    end)

    if ok and type(items) == 'table' then
        for i = 1, #items do
            local item = items[i]
            local itemUid = item.uid or item.uniqueId or item.id

            if (uid and itemUid == uid and (not name or item.name == name)) or (not uid and name and item.name == name) then
                return item
            end
        end
    end

    local character = player.GetCharacter and player:GetCharacter() or nil
    local inventory = character and character.inventory

    if inventory and inventory.items then
        for i = 1, #inventory.items do
            local item = inventory.items[i]
            local itemUid = item.uid or item.uniqueId or item.id

            if (uid and itemUid == uid and (not name or item.name == name)) or (not uid and name and item.name == name) then
                return item
            end
        end
    end

    return nil
end

function S.GetExtra(item, key)
    if not item then
        return nil
    end

    if type(item.GetExtra) == 'function' then
        return item:GetExtra(key)
    end

    return item.extra and item.extra[key]
end

function S.SetExtra(item, key, value)
    if not item then
        return
    end

    if type(item.SetExtra) == 'function' then
        item:SetExtra(key, value)
        return
    end

    item.extra = item.extra or {}
    item.extra[key] = value
end

function S.Consume(player, item, amount)
    amount = math.max(1, math.floor(amount or 1))

    if not item then
        return false
    end

    if type(item.Remove) == 'function' then
        item:Remove(amount)
        return true
    end

    if item.name and type(player.RemoveItem) == 'function' then
        return player:RemoveItem(item.name, amount)
    end

    return false
end

function S.HasItem(player, name, amount)
    if not player then
        return false
    end

    local ok, has = pcall(function()
        return player:HasItem(name, amount or 1)
    end)

    if ok then
        return has == true
    end

    return S.FindItem(player, nil, name) ~= nil
end

function S.GiveItem(player, name, amount, extra)
    if not player then
        return nil
    end

    if type(player.AddItem) ~= 'function' then
        return nil
    end

    return player:AddItem(name, amount or 1, extra)
end

function S.IsNear(player, coords, maxDistance)
    if type(coords) ~= 'vector3' then
        return false
    end

    return #(player:GetCoords() - coords) <= maxDistance
end

function S.IsDead(player)
    local ped = player:GetPed()

    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return true
    end

    return IsEntityDead(ped)
end

function S.CanAct(player)
    return not S.IsDead(player) and player:GetSession('cuffed') == nil
end

function S.Register(name, label, options)
    if SEED.GetItem(name) then
        return SEED.GetItem(name)
    end

    return SEED.RegisterItem(name, label, options)
end

function S.RegisterUsable(name, label, options, onUse)
    local item = S.Register(name, label, options)

    if item then
        item:Action('use', i18n('use'), nil, onUse)
    end

    return item
end

function S.Notify(player, message, ...)
    if player then
        player:Notify(message, ...)
    end
end

function S.Log(player, category, message, data)
    local logs = Modules.Get('logs')

    if not logs then
        return
    end

    data = data or {}
    data.actor = player

    logs.Write(category, message, data)
end

function S.GetEntity(netId)
    if type(netId) ~= 'number' then
        return nil
    end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return nil
    end

    return entity
end

S.Register('handcuffs', i18n('handcuffs'), {
    category = 'tool',
    icon = 'handcuffs',
    weight = 0.3,
    isIllegal = false,
    description = nil
})

S.Register('cuff_keys', 'Clés de menottes', {
    category = 'keys',
    icon = 'keys',
    weight = 0.05
})

S.Register('lockpick', 'Kit de crochetage', {
    category = 'tool',
    icon = 'lockpick',
    weight = 0.1,
    isIllegal = true
})

S.Register('advanced_lockpick', i18n('items_advanced_lockpick'), {
    category = 'tool',
    icon = 'advanced_lockpick',
    weight = 0.1,
    isIllegal = true
})

S.Register('slim_jim', i18n('items_slim_jim'), {
    category = 'tool',
    icon = 'slim_jim',
    weight = 0.5,
    isIllegal = true
})

S.Register('ram', 'Bélier', {
    category = 'tool',
    icon = 'ram',
    weight = 3.0,
    isIllegal = true
})

S.Register('notepad', i18n('notepad'), {
    category = 'documents',
    icon = 'notepad',
    weight = 0.1,
    isUnique = true,
    getDefaultExtra = function()
        return { t = '' }
    end
})

S.Register('keyring', i18n('keyring'), {
    category = 'keys',
    icon = 'keyring',
    weight = 0.1,
    isUnique = true
})

S.Register('document_holder', i18n('items_document_holder'), {
    category = 'documents',
    icon = 'document_holder',
    weight = 0.2,
    isUnique = true
})

S.Register('iphone', i18n('iphone'), {
    category = 'tool',
    icon = 'iphone',
    weight = 0.2,
    isUnique = true
})

S.Register('radio', i18n('radio'), {
    category = 'tool',
    icon = 'radio',
    weight = 0.3,
    isUnique = true
})

S.Register('bmx', 'BMX', {
    category = 'tool',
    icon = 'bmx',
    weight = 12.0,
    isUnique = true,
    objectModel = GetHashKey('bmx')
})
