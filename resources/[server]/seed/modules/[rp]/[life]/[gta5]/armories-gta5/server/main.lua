--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('armories-gta5')

if not m then
    return
end

local CFG = m:CFG()

local SHOP_TYPE <const> = 'armories'
local CATEGORY_TYPE <const> = 'weapon-categories'

local E <const> = {
    GENERIC = 0x1,
    NOT_ENOUGH_MONEY = 0x2,
    INVENTORY_FULL = 0x3,
    LICENSE_REQUIRED = 0x4,
    RANK_REQUIRED_BUY = 0x5,
    RANK_REQUIRED_CUSTOM = 0x6,
    LICENSE_REQUIRED_CUSTOM = 0x7,
    LICENSE_REQUIRED_REPAIR = 0x8,
    NOT_DAMAGED = 0x9,
    TOO_FAR = 0xA,
    NO_ACCESS = 0xB,
    NOTHING_TO_REPAIR = 0xD,
}

local PAY_CASH <const> = 1
local PAY_DIRTY <const> = 4

local MAX_SHOP_DISTANCE <const> = 15.0
local MAX_CLIPS <const> = 100
local THROTTLE_MS <const> = 750

local lastRequest = {}

AddEventHandler('playerDropped', function()
    lastRequest[source] = nil
end)

local function editorStore()
    local editor = Modules.Get('world-editor')
    return editor and editor.Store or nil
end

local function economy()
    return Modules.Get('economy')
end

local function inventoryInternals()
    local inventory = Modules.Get('inventory')
    return inventory and inventory.Internal or nil
end

local function weaponsMod()
    return Modules.Get('weapons')
end

local function throttled(playerId)
    local now = GetGameTimer()

    if lastRequest[playerId] and now - lastRequest[playerId] < THROTTLE_MS then
        return true
    end

    lastRequest[playerId] = now
    return false
end

local function getPlayer(playerId)
    local player = SEED.GetPlayer(playerId)
    return player and player:GetCharacter() and player or nil
end

local function scaled(price)
    price = tonumber(price) or 0

    local eco = economy()
    if eco and eco.SA and eco.AT then
        local ok, value = pcall(eco.SA, price, eco.AT.LIFE_COSTS)

        if ok and tonumber(value) then
            return math.ceil(value)
        end
    end

    return math.ceil(price)
end

local function nodeValues(id, nodeType)
    local store = editorStore()
    local record = store and type(id) == 'string' and store.nodes[id]

    if not record or record.nodeType ~= nodeType or record.disabled then
        return nil
    end

    return record.values or {}
end

local function vec(value)
    if type(value) == 'table' or type(value) == 'vector3' or type(value) == 'vector4' then
        local x, y, z = tonumber(value.x), tonumber(value.y), tonumber(value.z)

        if x and y and z then
            return vector3(x, y, z)
        end
    end

    return nil
end

local function shopFor(playerId, shopId)
    local shop = nodeValues(shopId, SHOP_TYPE)

    if not shop then
        return nil, E.GENERIC
    end

    local ped = GetPlayerPed(playerId)
    local at = ped and ped ~= 0 and GetEntityCoords(ped)
    local spots = { vec(shop.coords), vec(shop.npc and shop.npc.coords) }
    local near = false

    for i = 1, 2 do
        if at and spots[i] and #(at - spots[i]) <= MAX_SHOP_DISTANCE then
            near = true
        end
    end

    if not near then
        return nil, E.TOO_FAR
    end

    return shop
end

local function shopSellsCategory(shop, categoryId)
    for _, id in ipairs(shop.categories or {}) do
        if id == categoryId then
            return true
        end
    end

    return false
end

local function lineOf(shop, categoryId, itemIdx)
    if shop.exclusiveParachutes or not shopSellsCategory(shop, categoryId) then
        return nil, nil, E.NO_ACCESS
    end

    local category = nodeValues(categoryId, CATEGORY_TYPE)
    local item = category and type(category.items) == 'table' and category.items[tonumber(itemIdx) or -1]

    if not item or type(item.item) ~= 'string' or not tonumber(item.price) then
        return nil, nil, E.GENERIC
    end

    return category, item
end

local function methodAllowed(shop, method)
    method = tonumber(method) or PAY_CASH

    if shop.cashOnly then
        return method == PAY_CASH or method == PAY_DIRTY
    end

    return true
end

local function pay(player, amount, method, reason)
    amount = math.floor(amount or 0)

    if amount <= 0 then
        return true
    end

    local payment = Modules.Get('payment-gateway-gta5')

    if payment and payment.Charge then
        return payment.Charge(player, amount, tonumber(method) or PAY_CASH, { reason = reason }) == true
    end

    if not player:HasEnoughCurrency('cash', amount) then
        return false
    end

    return player:RemoveCurrency('cash', amount, reason) == true
end

local function canPay(player, amount, method)
    local payment = Modules.Get('payment-gateway-gta5')

    if payment and payment.CanPay then
        return payment.CanPay(player, math.floor(amount), tonumber(method) or PAY_CASH) ~= false
    end

    return true
end

local function characterInventory(player)
    local S = inventoryInternals()
    return S, S and S.characterInventory(player) or nil
end

local function hasItem(inv, name)
    for _, record in ipairs(inv and inv.items or {}) do
        if record.name == name and (record.amount or 1) > 0 then
            return true
        end
    end

    return false
end

local function findWeaponRecord(inv, name, uniqueId)
    local first

    for _, record in ipairs(inv and inv.items or {}) do
        if record.name == name then
            if uniqueId == nil or uniqueId == '' then
                return record
            end

            if tostring(record.uniqueId) == tostring(uniqueId) then
                return record
            end

            first = first or record
        end
    end

    return uniqueId == nil and first or nil
end

local function licenseMissing(inv, action)
    local requiredFor = CFG.WeaponLicenseRequiredFor
    return requiredFor ~= nil and requiredFor[action] == true and not hasItem(inv, 'weapon_license')
end

local function updateExtra(S, inv, record, fn)
    record.extra = record.extra or {}
    fn(record.extra)

    if S.syncExtraChanges then
        S.syncExtraChanges(inv)
    end

    S.save(inv)
end

local function give(S, inv, name, amount, extra)
    if not SEED.GetItem(name) then
        IO.Warn(('armories-gta5: unknown item "%s"'):format(tostring(name)))
        return false, E.GENERIC
    end

    local ok = S.canHold(inv, name, amount, extra, nil, nil)

    if not ok then
        return false, E.INVENTORY_FULL
    end

    local record = S.addItem(inv, name, amount, extra, nil, nil)
    return record ~= nil, record == nil and E.INVENTORY_FULL or nil
end

local function playerRank(player, rank)
    if not rank or rank == 'none' then
        return true
    end

    if type(player.IsRank) == 'function' then
        local ok, result = pcall(player.IsRank, player, rank)
        return not ok or result ~= false
    end

    return true
end

local function purchase(playerId, reply, method, shopId, prepare)
    local player = getPlayer(playerId)

    if not player then
        return reply(E.GENERIC)
    end

    if throttled(playerId) then
        return reply(E.GENERIC)
    end

    local shop, err = shopFor(playerId, shopId)

    if not shop then
        return reply(err)
    end

    if not methodAllowed(shop, method) then
        return reply(E.NO_ACCESS)
    end

    local S, inv = characterInventory(player)

    if not S or not inv then
        return reply(E.GENERIC)
    end

    local ok, price, deliver, reason = pcall(prepare, player, shop, S, inv)

    if not ok then
        IO.Error(('armories-gta5: purchase failed: %s'):format(tostring(price)))
        return reply(E.GENERIC)
    end

    if not deliver then
        return reply(price or E.GENERIC)
    end

    if price > 0 and not canPay(player, price, method) then
        return reply(E.NOT_ENOUGH_MONEY)
    end

    if not pay(player, price, method, reason or 'armory') then
        return reply(E.NOT_ENOUGH_MONEY)
    end

    local delivered, deliverErr = deliver()

    if delivered == false then
        IO.Warn(('armories-gta5: player %s paid %d$ for nothing (%s)'):format(tostring(playerId), price, tostring(deliverErr)))
        return reply(deliverErr or E.GENERIC)
    end

    reply(nil)
end

m:OnNetCb('pay', function(playerId, reply, method, shopId, categoryId, itemIdx)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        local category, item, err = lineOf(shop, categoryId, itemIdx)

        if not category then
            return err
        end

        if (category.licenseRequired or shop.licenseRequired) and not hasItem(inv, 'weapon_license') then
            return E.LICENSE_REQUIRED
        end

        if not S.canHold(inv, item.item, 1, {}, nil, nil) then
            return E.INVENTORY_FULL
        end

        return scaled(item.price), function()
            return give(S, inv, item.item, 1, {})
        end, ('armory: %s'):format(item.item)
    end)
end)

m:OnNetCb('payAmmoClip', function(playerId, reply, method, shopId, categoryId, itemIdx, clipName, amount)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        local category, item, err = lineOf(shop, categoryId, itemIdx)

        if not category then
            return err
        end

        amount = math.floor(tonumber(amount) or 0)

        if amount < 1 or amount > MAX_CLIPS or type(clipName) ~= 'string' or not (GlobalCFG.WeaponsClips or {})[clipName] then
            return E.GENERIC
        end

        local unitPrice

        if category.isAmmoCategory then
            if item.item ~= clipName then
                return E.GENERIC
            end

            unitPrice = item.price
        else
            local weapon = weaponsMod() and weaponsMod().GetWeapon(item.item)

            if not weapon or m.GetWeaponClipNameFromAmmoType(weapon.ammo) ~= clipName then
                return E.GENERIC
            end

            unitPrice = m.GetClipPrice(clipName)
        end

        if not unitPrice then
            return E.GENERIC
        end

        if not S.canHold(inv, clipName, amount, nil, nil, nil) then
            return E.INVENTORY_FULL
        end

        return scaled(unitPrice * amount), function()
            return give(S, inv, clipName, amount, nil)
        end, ('armory: %dx %s'):format(amount, clipName)
    end)
end)

m:OnNetCb('payAccessory', function(playerId, reply, method, shopId, categoryId, itemIdx, componentKey, uniqueId)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        local category, item, err = lineOf(shop, categoryId, itemIdx)

        if not category then
            return err
        end

        if licenseMissing(inv, 'customization') then
            return E.LICENSE_REQUIRED_CUSTOM
        end

        local weapon = weaponsMod() and weaponsMod().GetWeapon(item.item)
        local component = weapon and type(componentKey) == 'string' and weapon:GetComponent(componentKey)

        if not component then
            return E.GENERIC
        end

        for _, blocked in ipairs(shop.blockedComponents or {}) do
            if blocked == componentKey then
                return E.NO_ACCESS
            end
        end

        if m.GetWeaponComponentAttachBoneType(component.attachBone) == 'suppressor' and not shop.sellsSuppressors then
            return E.NO_ACCESS
        end

        local price = m.GetWeaponComponentPrice(component.hash or GetHashKey(componentKey), weapon.hash)
        local record = findWeaponRecord(inv, item.item, uniqueId)

        if not price then
            return E.GENERIC
        end

        if not record then
            return E.NOTHING_TO_REPAIR
        end

        return scaled(price), function()
            updateExtra(S, inv, record, function(extra)
                for key in pairs(extra) do
                    if key:sub(1, 3) == 'cs:' then
                        local other = weapon:GetComponent(key:sub(4))

                        if other and other.attachBone == component.attachBone then
                            extra[key] = nil
                        end
                    end
                end

                extra['cs:' .. componentKey] = true
            end)
        end, ('armory: %s on %s'):format(componentKey, item.item)
    end)
end)

m:OnNetCb('payTint', function(playerId, reply, method, shopId, categoryId, itemIdx, tintPosition, uniqueId)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        local category, item, err = lineOf(shop, categoryId, itemIdx)

        if not category then
            return err
        end

        if licenseMissing(inv, 'customization') then
            return E.LICENSE_REQUIRED_CUSTOM
        end

        local weapon = weaponsMod() and weaponsMod().GetWeapon(item.item)
        local tints = weapon and m.GetWeaponTintData(weapon.hash)
        local tint = tints and tints[tonumber(tintPosition) or -1]

        if not tint then
            return E.GENERIC
        end

        for _, blocked in ipairs(shop.blockedTints or {}) do
            if blocked == tint.nameLabel then
                return E.NO_ACCESS
            end
        end

        local record = findWeaponRecord(inv, item.item, uniqueId)

        if not record then
            return E.NOTHING_TO_REPAIR
        end

        return scaled(tint.price), function()
            updateExtra(S, inv, record, function(extra)
                extra.tintIdx = tint.index
            end)
        end, ('armory: tint on %s'):format(item.item)
    end)
end)

local function repairPurchase(inv, S, weapon, record, weaponPrice)
    local durability, maxDurability = m.GetWeaponDurability(weapon, record.extra or {})
    local price = m.GetWeaponRepairPrice(weapon, record.extra or {}, weaponPrice)

    if not durability or not price then
        return E.NOT_DAMAGED
    end

    return scaled(price), function()
        updateExtra(S, inv, record, function(extra)
            extra.durability = maxDurability
        end)
    end, ('armory: repair %s'):format(record.name)
end

m:OnNetCb('payRepair', function(playerId, reply, method, shopId, categoryId, itemIdx, uniqueId)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        local category, item, err = lineOf(shop, categoryId, itemIdx)

        if not category then
            return err
        end

        if not m.GetRepairOptions() then
            return E.NO_ACCESS
        end

        if licenseMissing(inv, 'repair') then
            return E.LICENSE_REQUIRED_REPAIR
        end

        local weapon = weaponsMod() and weaponsMod().GetWeapon(item.item)
        local record = weapon and findWeaponRecord(inv, item.item, uniqueId)

        if not record then
            return E.NOTHING_TO_REPAIR
        end

        return repairPurchase(inv, S, weapon, record, item.price)
    end)
end)

local function categoryPriceOf(itemName)
    local store = editorStore()

    for _, record in ipairs(store and store.GetNodesOfType(CATEGORY_TYPE) or {}) do
        for _, item in ipairs(record.values and record.values.items or {}) do
            if item.item == itemName and tonumber(item.price) then
                return tonumber(item.price)
            end
        end
    end

    return nil
end

m:OnNetCb('payOwnedRepair', function(playerId, reply, method, shopId, itemName, uniqueId)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        local enabled, soldWeaponsOnly = m.GetRepairOptions()

        if not enabled or soldWeaponsOnly or shop.exclusiveParachutes then
            return E.NO_ACCESS
        end

        if licenseMissing(inv, 'repair') then
            return E.LICENSE_REQUIRED_REPAIR
        end

        local weapon = type(itemName) == 'string' and weaponsMod() and weaponsMod().GetWeapon(itemName)
        local record = weapon and findWeaponRecord(inv, itemName, uniqueId)

        if not record then
            return E.NOTHING_TO_REPAIR
        end

        return repairPurchase(inv, S, weapon, record, categoryPriceOf(itemName))
    end)
end)

local function tintPrice(list, index)
    for _, entry in ipairs(list or {}) do
        if entry.index == index then
            return entry.price
        end
    end

    return nil
end

m:OnNetCb('payParachute', function(playerId, reply, method, shopId, hash, fakeHash, bagTint, sailTint, smokeRgb)
    purchase(playerId, reply, method, shopId, function(player, shop, S, inv)
        if not shop.canSellParachutes and not shop.exclusiveParachutes then
            return E.NO_ACCESS
        end

        local ranks = (CFG.PlayerRankFor or {}).parachute or {}
        local default = (CFG.Parachute or {}).default or {}
        local item = (CFG.Parachute or {}).item or { name = 'gadget_parachute', price = 0 }

        bagTint = math.floor(tonumber(bagTint) or default.bagTint or 0)
        sailTint = math.floor(tonumber(sailTint) or default.sailTint or 0)

        if not playerRank(player, ranks.buy) then
            return E.RANK_REQUIRED_BUY
        end

        local custom = bagTint ~= (default.bagTint or 0) or sailTint ~= (default.sailTint or 0) or smokeRgb ~= nil
        if custom and not playerRank(player, ranks.custom) then
            return E.RANK_REQUIRED_CUSTOM
        end

        local bagPrice = tintPrice(m.GetParachuteBags(), bagTint)
        local sailPrice = tintPrice(m.GetParachuteSails(), sailTint)

        if not bagPrice or not sailPrice then
            return E.GENERIC
        end

        local smoke = nil
        if type(smokeRgb) == 'table' and #smokeRgb == 3 then
            smoke = {}

            for i = 1, 3 do
                smoke[i] = math.max(0, math.min(255, math.floor(tonumber(smokeRgb[i]) or 0)))
            end
        end

        local character = player:GetCharacter()
        local extra = {
            h = tonumber(hash) ~= 0 and tonumber(hash) or nil,
            fh = (tonumber(hash) or 0) == 0 and tonumber(fakeHash) or nil,
            p = type(character.skin) == 'table' and character.skin.model or nil,
            bagTint = bagTint,
            sailTint = sailTint,
            smokeRgb = smoke,
        }

        if not S.canHold(inv, item.name, 1, extra, nil, nil) then
            return E.INVENTORY_FULL
        end

        return scaled(item.price + bagPrice + sailPrice), function()
            return give(S, inv, item.name, 1, extra)
        end, 'armory: parachute'
    end)
end)

local FOLDER_LABEL <const> = 'Armureries'
local SEEDED_FLAG <const> = { collection = 'armories', id = 'defaultShopsSeeded' }
local SAME_SPOT_DISTANCE <const> = 3.0

local BRAND_NAMES <const> = {
    [m.ShopBrands.AMMUNATION] = 'Ammu-Nation',
    [m.ShopBrands.POLICE] = 'Police',
    [m.ShopBrands.BLACKMARKET] = 'Marché noir',
    [m.ShopBrands.CAYO_PERICO] = 'Cayo Perico',
    [m.ShopBrands.CAYO_PERICO_POLICE] = 'Police de Cayo Perico',
    [m.ShopBrands.AMMO_BLACKMARKET] = 'Munitions (marché noir)',
}

local function xyz(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 }
end

local function sellsTo(item, brand)
    for _, b in ipairs(item.brands or {}) do
        if b == brand then
            return true
        end
    end

    return false
end

local function ensureFolder(store)
    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    local record = {
        id = DB.GenerateId(),
        name = FOLDER_LABEL,
        parentId = nil,
        permissions = {},
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
    }

    store.SaveFolderRecord(record)
    return record.id
end

local function saveNode(store, nodeType, folderId, label, values)
    local record = {
        id = DB.GenerateId(),
        nodeType = nodeType,
        folderId = folderId,
        label = label,
        disabled = false,
        version = 1,
        values = values,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
        lastActor = 'system',
    }

    store.SaveNode(record)
    return record.id
end

local function seedCategories(store, folderId, brand, made)
    if made[brand] then
        return made[brand]
    end

    local ids = {}
    local brandName = BRAND_NAMES[brand] or tostring(brand)

    for _, category in ipairs(CFG.Categories or {}) do
        local items = {}

        for _, line in ipairs(category.items or {}) do
            if line.name and sellsTo(line, brand) and SEED.GetItem(line.name) then
                items[#items + 1] = { item = line.name, price = line.price or 0, fov = line.fov }
            end
        end

        if #items > 0 then
            ids[#ids + 1] = saveNode(store, CATEGORY_TYPE, folderId, ('%s - %s'):format(category.label, brandName), {
                label = category.label,
                brand = brandName,
                isWeaponCategory = category.isWeaponCategory ~= false and not category.isAmmoCategory,
                isAmmoCategory = category.isAmmoCategory == true,
                licenseRequired = category.licenseRequired == true,
                items = items,
            })
        end
    end

    made[brand] = ids
    return ids
end

local function seedShops()
    local store = editorStore()

    if not store or not store.ready or not DB or not DB.IsReady() then
        return false
    end

    if DB.Get(SEEDED_FLAG.collection, SEEDED_FLAG.id) then
        return true
    end

    local taken = {}
    for _, record in ipairs(store.GetNodesOfType(SHOP_TYPE) or {}) do
        local coords = vec(record.values and record.values.coords)

        if coords then
            taken[#taken + 1] = coords
        end
    end

    local folderId, made, added = nil, {}, 0

    for _, spot in ipairs(CFG.ShopSpots or {}) do
        local free = spot.coords and spot.npcCoords and spot.gunPreviewCoords

        for i = 1, #taken do
            if free and #(taken[i] - spot.coords) < SAME_SPOT_DISTANCE then
                free = false
            end
        end

        if free then
            folderId = folderId or ensureFolder(store)

            local brandInfo = CFG.ShopBrandsInfo and CFG.ShopBrandsInfo[spot.brand] or {}
            local sellerModel = brandInfo.sellerNpcModels and brandInfo.sellerNpcModels[1] or GetHashKey('s_m_m_ammucountry')
            local name = BRAND_NAMES[spot.brand] or 'Armurerie'

            local values = {
                npc = {
                    model = sellerModel & 0xFFFFFFFF,
                    coords = { x = spot.npcCoords.x + 0.0, y = spot.npcCoords.y + 0.0, z = spot.npcCoords.z + 0.0, w = (spot.npcCoords.w or 0.0) + 0.0 },
                    name = name,
                },
                categories = seedCategories(store, folderId, spot.brand, made),
                coords = xyz(spot.coords),
                gunPreviewCoords = xyz(spot.gunPreviewCoords),
                canSellParachutes = spot.canSellParachutes == true,
                exclusiveParachutes = spot.exclusiveParachutes == true,
                cashOnly = spot.brand == m.ShopBrands.BLACKMARKET or spot.brand == m.ShopBrands.AMMO_BLACKMARKET,
                sellsSuppressors = false,
                blockedComponents = {},
                blockedTints = {},
            }

            if brandInfo.blip then
                values.blip = {
                    coords = xyz(spot.coords),
                    sprite = brandInfo.blip.sprite or 110,
                    label = 'Armurerie',
                    scale = 0.7,
                    colour = 0,
                    alpha = 255,
                    display = 4,
                    shortRange = true,
                }
            end

            saveNode(store, SHOP_TYPE, folderId, name, values)
            taken[#taken + 1] = spot.coords
            added = added + 1
        end
    end

    DB.Set(SEEDED_FLAG.collection, SEEDED_FLAG.id, { id = SEEDED_FLAG.id, at = os.time(), added = added })

    if added > 0 then
        local editor = Modules.Get('world-editor')

        if editor.Init and editor.Init.Invalidate then
            editor.Init.Invalidate(CATEGORY_TYPE)
            editor.Init.Invalidate(SHOP_TYPE)
        end

        IO.Info(('armories-gta5: %d default gun shop(s) added to the world editor'):format(added))
    end

    return true
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000

    while GetGameTimer() < deadline do
        local ok, done = pcall(seedShops)

        if not ok then
            IO.Warn(('armories-gta5: default gun shops not added: %s'):format(tostring(done)))
            return
        end

        if done then
            return
        end

        Wait(500)
    end
end)

m:OnStart(function()
    IO.Debug('armories-gta5: server ready')
end)
