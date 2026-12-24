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

local function unequipSameName(player, name, exceptUid)
    for _, item in ipairs(player:GetInventoryItems()) do
        local uid = item.uid or item.uniqueId or item.id

        if item.name == name and uid ~= exceptUid and S.GetExtra(item, 'e') == true then
            S.SetExtra(item, 'e', nil)
        end
    end
end

local function unequipUid(player, uid)
    if not uid then
        return
    end

    local item = S.FindItem(player, uid)

    if item then
        S.SetExtra(item, 'e', nil)
    end
end

local function skinOf(player)
    local character = player:GetCharacter()
    local skin = character and character.skin

    if type(skin) ~= 'table' then
        return nil
    end

    skin.components = type(skin.components) == 'table' and skin.components or {}
    skin.props = type(skin.props) == 'table' and skin.props or {}

    local function set(list, id, drawable, texture)
        id = math.tointeger(tonumber(id))

        if not id then
            return
        end

        local key = tostring(id)
        local entry = type(list[key]) == 'table' and list[key] or {}
        list[key] = entry

        if drawable then
            entry.drawable = drawable
        end

        if texture then
            entry.texture = texture
        end

        return entry
    end

    return setmetatable({
        parent = player,
        components = skin.components,
        props = skin.props,
        SetComponentVariation = function(_, componentId, drawable, texture, palette)
            local entry = set(skin.components, componentId, drawable, texture)

            if entry and palette then
                entry.palette = palette
            end
        end,
        SetPropIndex = function(_, propId, drawable, texture)
            if drawable == -1 then
                texture = -1
            end

            local entry = set(skin.props, propId, drawable, texture)

            if entry then
                entry.attach = drawable ~= -1 or nil
            end
        end,
    }, { __index = skin })
end

local function writeSkin(player, fn, ...)
    local skin = skinOf(player)

    if not skin then
        return
    end

    local ok, err = pcall(fn, skin, ...)

    if not ok then
        IO.Warn(('clothes: skin of %s not updated: %s'):format(tostring(player.source), tostring(err)))
    end
end

local function isCloth(player, item)
    local definition = SEED.GetItem(item.name)

    if definition and definition.category == 'clothes' then
        return true
    end

    return false
end

m:OnNetCb('clothes:equipped', function(playerId, reply, name, uid, componentsToSave, unequippedItems)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, uid, name)

    if not player or not item or not isCloth(player, item) then
        return reply(false)
    end

    name = item.name
    unequipSameName(player, name, uid)
    S.SetExtra(item, 'e', true)

    if type(unequippedItems) == 'table' then
        for i = 1, #unequippedItems do
            local entry = unequippedItems[i]

            if type(entry) == 'table' then
                unequipUid(player, entry.uniqueId or entry.uid or entry.id)
            elseif type(entry) == 'string' then
                unequipUid(player, entry)
            end
        end
    end

    if type(componentsToSave) == 'table' and componentsToSave[1] then
        writeSkin(player, function(skin)
            m.EquipClothItem(name, skin, componentsToSave)
        end)
    end

    player:SaveCharacter()

    SEED.Emit('clothes:equipped', player, item, componentsToSave)
    reply(true)
end)

m:OnNetCb('clothes:equippedMany', function(playerId, reply, entries)
    local player = SEED.GetPlayer(playerId)

    if not player or type(entries) ~= 'table' or #entries == 0 or #entries > 32 then
        return reply(false)
    end

    local items = {}

    for i = 1, #entries do
        local entry = entries[i]
        local item = type(entry) == 'table' and type(entry.name) == 'string' and S.FindItem(player, entry.uniqueId, entry.name)

        if not item or not isCloth(player, item) then
            return reply(false)
        end

        items[i] = item
    end

    for i = 1, #entries do
        local entry = entries[i]

        entry.name = items[i].name
        unequipSameName(player, entry.name, entry.uniqueId)
        S.SetExtra(items[i], 'e', true)

        if type(entry.componentsToSave) == 'table' and entry.componentsToSave[1] then
            writeSkin(player, function(skin)
                m.EquipClothItem(entry.name, skin, entry.componentsToSave)
            end)
        end
    end

    player:SaveCharacter()

    for i = 1, #entries do
        SEED.Emit('clothes:equipped', player, items[i], entries[i].componentsToSave)
    end

    reply(true)
end)

m:OnNetCb('clothes:removed', function(playerId, reply, name, uid, pedModel, componentsToSave)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, uid, name)

    if not player or not item then
        return reply(false)
    end

    name = item.name
    S.SetExtra(item, 'e', nil)

    if type(componentsToSave) == 'table' then
        writeSkin(player, function(skin)
            m.ClothItemRemoved(name, skin, pedModel, componentsToSave)

            local clothItemData = m.ClothItems[name]
            if clothItemData and clothItemData.prop then
                skin:SetPropIndex(clothItemData.propId, -1, -1)
            end
        end)
    end

    player:SaveCharacter()

    SEED.Emit('clothes:removed', player, item, pedModel, componentsToSave)
    reply(true)
end)

m:OnNetCb('clothes:unequipped', function(playerId, reply, name, uid, pedModel, componentsToSave, slot)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, uid, name)

    if not player or not item then
        return reply(false)
    end

    name = item.name
    S.SetExtra(item, 'e', nil)

    if slot ~= nil then
        player:SetSession('clothes:returnSlot', math.tointeger(slot))
    end

    if type(componentsToSave) == 'table' then
        writeSkin(player, function(skin)
            m.UnequipClothItem(name, skin, pedModel, componentsToSave)
        end)
    end

    player:SaveCharacter()

    SEED.Emit('clothes:unequipped', player, item, pedModel, componentsToSave)
    reply(true)
end)

m:OnNet('clothes:wearOnArrival', function(playerId, name)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local definition = type(name) == 'string' and SEED.GetItem(name)
    local wearable = definition and (definition.category == 'clothes' or (m.EQUIPPABLE and m.EQUIPPABLE[name]))

    player:SetSession('clothes:wearOnArrival', wearable and { name = name, untilMs = GetGameTimer() + 5000 } or nil)
end)

m:OnNet('clothes:parachuteUsed', function(playerId, uid)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local item = S.FindItem(player, uid, 'gadget_parachute')

    if item then
        S.Consume(player, item, 1)
        player:SaveCharacter()
    end
end)

m:OnNet('clothes:policeHelmetShot', function(playerId, uid)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local item = S.FindItem(player, uid)

    if not item then
        return
    end

    local coords = player:GetCoords()

    S.SetExtra(item, 'e', nil)
    S.Consume(player, item, 1)
    player:SaveCharacter()

    m:EmitClient('clothes:policeHelmetBroken', playerId, coords)

    for _, other in ipairs(ServerPlayer.GetNearby(coords, 100.0, playerId)) do
        m:EmitClient('clothes:policeHelmetBroken', other.source, coords)
    end

    S.Log(player, 'items.clothes.policeHelmetBroken', '${actor} a eu son casque brisé', {})
end)
