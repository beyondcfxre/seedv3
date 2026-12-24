--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('clothes-shops-gta5')

if not m then
    return
end

local CFG = m:CFG()

local Wardrobe = m.Wardrobe
local PE <const> = m.PAY_ERRORS
local HASH_TYPES <const> = Wardrobe.HASH_TYPES

local COL_OUTFITS <const> = 'clothes_outfits'
local COL_CATALOG <const> = 'clothes_catalog'
local CATALOG_DOC <const> = 'catalog'

local KIND_PERSONAL <const> = 'personal'
local KIND_SHOP <const> = 'shop'
local KIND_JOB <const> = 'job'
local CIVIL_SCOPE <const> = 'civil'

local PAGE_SIZE <const> = 20
local LABEL_MAX <const> = 30
local PAY_COOLDOWN_MS <const> = 750

local function inventoryMod() return Modules.Get('inventory') end
local function societyMod() return Modules.Get('society') end
local function paymentMod() return Modules.Get('payment-gateway-gta5') end
local function economyMod() return Modules.Get('economy') end

local outfits = {}
local catalog = { prices = {}, popularity = {} }
local loaded = false

local function ensureLoaded()
    if loaded or not DB or not DB.IsReady() then
        return loaded
    end

    for id, document in pairs(DB.All(COL_OUTFITS) or {}) do
        document.id = document.id or id
        outfits[document.id] = document
    end

    local stored = DB.Get(COL_CATALOG, CATALOG_DOC)
    if type(stored) == 'table' then
        catalog.prices = type(stored.prices) == 'table' and stored.prices or {}
        catalog.popularity = type(stored.popularity) == 'table' and stored.popularity or {}
    end

    loaded = true
    return true
end

local function saveOutfit(outfit)
    outfits[outfit.id] = outfit
    DB.Set(COL_OUTFITS, outfit.id, outfit)
end

local function deleteOutfit(outfit)
    outfits[outfit.id] = nil
    DB.Delete(COL_OUTFITS, outfit.id)
end

local catalogDirty = false

local function saveCatalog()
    catalogDirty = true
end

CreateThread(function()
    while true do
        Wait(30000)

        if catalogDirty and DB and DB.IsReady() then
            catalogDirty = false
            DB.Set(COL_CATALOG, CATALOG_DOC, { prices = catalog.prices, popularity = catalog.popularity })
        end
    end
end)

local function getPlayer(playerId)
    local player = SEED.GetPlayer(playerId)

    if player and player:GetCharacter() and ensureLoaded() then
        return player
    end

    return nil
end

local function characterIdOf(player)
    return player:GetCharacter().id
end

local function pedModelOf(player)
    local skin = player:GetCharacter().skin
    return type(skin) == 'table' and skin.model or nil
end

local function bankAmountOf(player)
    local character = player:GetCharacter()
    local bank = character.bank

    if type(bank) == 'table' then
        bank = bank.amount or bank.balance
    end

    return math.floor(tonumber(bank) or player:GetCurrency('bank') or 0)
end

local function maxOutfitsOf(player)
    local limits = CFG.MaxPersonalOutfits or {}
    local rank = player.GetRank and player:GetRank() or nil

    return (rank and limits[rank]) or limits.default or 20
end

local function trimLabel(label)
    if type(label) ~= 'string' then
        return nil
    end

    label = label:gsub('^%s+', ''):gsub('%s+$', '')
    return label ~= '' and label or nil
end

local function toHash(value)
    if math.type(value) == 'integer' then
        return value
    end

    return type(value) == 'number' and math.tointeger(value) or nil
end

local lastPayAt = {}

local function throttled(playerId)
    local now = GetGameTimer()

    if lastPayAt[playerId] and now - lastPayAt[playerId] < PAY_COOLDOWN_MS then
        return true
    end

    lastPayAt[playerId] = now
    return false
end

AddEventHandler('playerDropped', function()
    lastPayAt[source] = nil
end)

local function scaledClothePrice(unscaled)
    local eco = economyMod()
    local base = unscaled or CFG.DefaultPrice
    local scaled = eco and eco.SA(base, eco.AT.LIFE_COSTS) or base

    return math.ceil(scaled * (CFG.Multiplier or 1.0))
end

local function baseCatalogPrice(hash, model)
    if not ShopApparel then
        return nil
    end

    local found, _, _, _, price = ShopApparel.GetCatalogInfo(hash, model)
    return found and price or nil
end

local function priceOfHash(hash, model)
    local override = catalog.prices[tostring(hash)]

    if override then
        return scaledClothePrice(override)
    end

    return scaledClothePrice(baseCatalogPrice(hash, model))
end

local function addPopularity(hash, amount)
    local key = tostring(hash)
    catalog.popularity[key] = (catalog.popularity[key] or 0) + (amount or 1)
    saveCatalog()
end

local function clothesInfos()
    local keys = {}

    for key in pairs(catalog.prices) do keys[key] = true end
    for key in pairs(catalog.popularity) do keys[key] = true end

    local infos = { hash = {}, popularity = {}, priceOverride = {} }

    for key in pairs(keys) do
        local hash = math.tointeger(tonumber(key))

        if hash then
            local index = #infos.hash + 1
            infos.hash[index] = hash
            infos.popularity[index] = catalog.popularity[key] or false
            infos.priceOverride[index] = catalog.prices[key] or false
        end
    end

    for i = 1, #infos.hash do
        if infos.popularity[i] == false then infos.popularity[i] = nil end
        if infos.priceOverride[i] == false then infos.priceOverride[i] = nil end
    end

    return infos
end

local function internals()
    local inventory = inventoryMod()
    return inventory and inventory.Internal or nil
end

local function characterInventory(player)
    local S = internals()
    return S and S.characterInventory(player) or nil
end

local function giveItem(player, name, extra)
    local S = internals()
    local inv = characterInventory(player)

    if not S or not inv or not SEED.GetItem(name) then
        return nil
    end

    return S.addItem(inv, name, 1, extra, nil, nil)
end

local function takeRecord(player, record)
    local S = internals()
    local inv = characterInventory(player)

    if S and inv and record then
        S.removeAmount(inv, record, record.amount or 1, nil)
        S.save(inv)
    end
end

local function refOf(record)
    return { name = record.name, uniqueId = record.uniqueId }
end

local function heldPieces(player)
    local S = internals()
    local inv = characterInventory(player)
    local worn, lying, records = {}, {}, {}

    for _, record in ipairs(inv and inv.items or {}) do
        if m.AllowedItemsForOutfit[record.name] then
            local signature = Wardrobe.Signature(record.name, record.extra)

            if signature then
                local uid = S.recordUid(record)
                local held = { uid = uid, item = record.name, signature = signature }
                records[uid] = record

                if type(record.extra) == 'table' and record.extra.e then
                    worn[#worn + 1] = held
                else
                    lying[#lying + 1] = held
                end
            end
        end
    end

    return worn, lying, records
end

local function wearsOutfitItem(player)
    local inv = characterInventory(player)

    for _, record in ipairs(inv and inv.items or {}) do
        if record.name == 'outfit' and type(record.extra) == 'table' and record.extra.e then
            return true
        end
    end

    return false
end

local function garmentExtra(data, model)
    if type(data) ~= 'table' then
        return nil
    end

    local extra = {}

    for i = 1, #HASH_TYPES do
        local hash = toHash(data[HASH_TYPES[i]])

        if hash then
            extra[HASH_TYPES[i]] = hash
        end
    end

    if extra.h == nil and extra.fh == nil then
        return nil
    end

    if type(data.n) == 'string' and data.n ~= '' then
        extra.n = data.n:sub(1, 64)
    end

    extra.p = model

    return extra
end

local function piecesOf(outfit)
    return Wardrobe.Pieces(outfit.components, m.OutfitItemByComponent)
end

local function componentsFromWorn(worn, records, model)
    local components = { p = model }

    for i = 1, #worn do
        local record = records[worn[i].uid]
        local category = record and m.ClothesCategoriesByItems[record.name]

        if category and category.componentId and record.name ~= 'bag' then
            for j = 1, #HASH_TYPES do
                local hashType = HASH_TYPES[j]
                local hash = record.extra[hashType]

                if hash ~= nil then
                    components[('c:%d:%s'):format(category.componentId, hashType)] = hash
                end
            end
        end
    end

    return components
end

local function outfitPrice(outfit, model)
    local total = 0

    for _, piece in ipairs(piecesOf(outfit)) do
        total = total + Wardrobe.PiecePrice(piece, function(hash)
            return priceOfHash(hash, model)
        end)
    end

    return total
end

local function personalOutfits(characterId, scope)
    local list = {}

    for _, outfit in pairs(outfits) do
        if outfit.kind == KIND_PERSONAL and outfit.ownerId == characterId and outfit.scope == scope then
            list[#list + 1] = outfit
        end
    end

    table.sort(list, function(a, b)
        return (a.createdAt or 0) < (b.createdAt or 0)
    end)

    return list
end

local function publishedCopyOf(outfitId, kind)
    for _, outfit in pairs(outfits) do
        if outfit.sourceId == outfitId and (kind == nil or outfit.kind == kind) then
            return outfit
        end
    end

    return nil
end

local function personalView(outfit, worn)
    local pieces = piecesOf(outfit)
    local copy = publishedCopyOf(outfit.id)

    return {
        id = outfit.id,
        label = outfit.label,
        creatorName = outfit.creatorName,
        creatorDbId = outfit.creatorDbId,
        url = outfit.url,
        price = 0,
        popularity = 0,
        components = outfit.components,
        dead = outfit.dead,
        personal = true,
        pieces = #pieces,
        stocked = Wardrobe.StockCount(pieces, outfit.stock),
        worn = Wardrobe.IsWorn(pieces, worn),
        shared = copy ~= nil,
        sharedPopularity = copy and copy.popularity or 0,
    }
end

local function publicView(outfit, grade, society)
    local view = {
        id = outfit.id,
        label = outfit.label,
        creatorName = outfit.creatorName,
        creatorDbId = outfit.creatorDbId,
        url = outfit.url,
        price = outfit.price or 0,
        popularity = outfit.popularity or 0,
        components = outfit.components,
        societyId = outfit.societyId,
        minGradeId = outfit.minGradeId,
    }

    if outfit.minGradeId and society then
        for _, g in ipairs(society.grades or {}) do
            if g.id == outfit.minGradeId then
                view.minGradeLabel = g.label or g.name
                view.locked = grade == nil or (grade.position or 0) < (g.position or 0)
                break
            end
        end
    end

    return view
end

local function personalViews(player, scope)
    local worn = heldPieces(player)
    local list = {}

    for _, outfit in ipairs(personalOutfits(characterIdOf(player), scope)) do
        list[#list + 1] = personalView(outfit, worn)
    end

    return list
end

local function memberGrade(player, societyId)
    local society = societyMod()
    if not society or type(societyId) ~= 'string' then
        return nil, nil
    end

    return society.GetMemberGrade(player:GetCharacter(), societyId), society.GetSociety(societyId)
end

local function isStaff(player)
    return player:IsOwner() or player:HasPermission('societies.manage')
end

local function canManageJob(player, societyId)
    local society = societyMod()
    if not society or type(societyId) ~= 'string' then
        return false
    end

    local grade = society.GetMemberGrade(player:GetCharacter(), societyId)
    if grade and grade.type == 'boss' then
        return true
    end

    return society.Can(player, societyId, E.SGPermissions.MANAGE_OUTFITS)
end

local function scopeOf(player, ctx)
    if type(ctx) == 'table' and ctx.kind == 'job' then
        local grade = memberGrade(player, ctx.jobId)

        if not grade and not isStaff(player) then
            return nil, PE.NO_PERMISSION
        end

        return ctx.jobId, nil
    end

    return CIVIL_SCOPE, nil
end

local function ownPersonal(player, scope, outfitId)
    local outfit = type(outfitId) == 'string' and outfits[outfitId]

    if outfit and outfit.kind == KIND_PERSONAL and outfit.ownerId == characterIdOf(player) and outfit.scope == scope then
        return outfit
    end

    return nil
end

local function sameLookSaved(characterId, scope, look, exceptId)
    for _, outfit in ipairs(personalOutfits(characterId, scope)) do
        if outfit.id ~= exceptId and Wardrobe.Look(piecesOf(outfit)) == look then
            return outfit
        end
    end

    return nil
end

local function pay(player, amount, method, societyId, reason)
    amount = math.floor(amount or 0)

    if amount <= 0 then
        return true
    end

    local payment = paymentMod()

    if payment and payment.Charge then
        local ok = payment.Charge(player, amount, tonumber(method) or 1, { societyId = societyId, reason = reason })
        return ok == true, ok and nil or PE.NOT_ENOUGH_MONEY
    end

    if not player:HasEnoughCurrency('cash', amount) then
        return false, PE.NOT_ENOUGH_MONEY
    end

    return player:RemoveCurrency('cash', amount, reason) == true, nil
end

local function shopOutfitsPage(pageIndex, sortMethod, sortDirection, label, jobId, player)
    local list = {}
    local search = type(label) == 'string' and label ~= '' and label:lower() or nil
    local grade, society = nil, nil

    if jobId then
        grade, society = memberGrade(player, jobId)
    end

    for _, outfit in pairs(outfits) do
        local wanted = (jobId and outfit.kind == KIND_JOB and outfit.societyId == jobId)
            or (not jobId and outfit.kind == KIND_SHOP)

        if wanted and (not search or (outfit.label or ''):lower():find(search, 1, true)) then
            list[#list + 1] = outfit
        end
    end

    local key = (sortMethod == m.SORT_METHODS.PRICE and 'price')
        or (sortMethod == m.SORT_METHODS.DATE and 'createdAt')
        or 'popularity'
    local ascending = sortDirection == m.SORT_DIRECTION.ASC

    table.sort(list, function(a, b)
        local av, bv = tonumber(a[key]) or 0, tonumber(b[key]) or 0

        if av ~= bv then
            if ascending then
                return av < bv
            end

            return av > bv
        end

        return tostring(a.id) < tostring(b.id)
    end)

    local first = math.max(0, math.floor(tonumber(pageIndex) or 0)) * PAGE_SIZE + 1
    local page = {}

    for i = first, math.min(#list, first + PAGE_SIZE - 1) do
        page[#page + 1] = publicView(list[i], grade, society)
    end

    return page, #list
end

m:OnNetCb('getClothesOutfitsInfos', function(playerId, reply, brand)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = PE.UNKNOWN })
    end

    if brand and m.IsBrandAccessRestricted(brand) and not m.CanInteractWithBrand(brand, player:GetCharacter()) then
        return reply({ err = PE.NO_PERMISSION })
    end

    reply({
        bankAmount = bankAmountOf(player),
        clothes = clothesInfos(),
        outfits = (shopOutfitsPage(0, m.SORT_METHODS.POPULARITY, m.SORT_DIRECTION.DESC, nil, nil, player)),
        personalOutfits = personalViews(player, CIVIL_SCOPE),
        maxOutfits = maxOutfitsOf(player),
    })
end)

m:OnNetCb('getOutfits', function(playerId, reply, pageIndex, sortMethod, sortDirection, _forced, _blocked, label, jobId)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = PE.UNKNOWN })
    end

    if jobId and not memberGrade(player, jobId) and not isStaff(player) then
        return reply({ err = PE.NO_PERMISSION })
    end

    reply({ outfits = (shopOutfitsPage(pageIndex, sortMethod, sortDirection, label, jobId, player)) })
end)

local function grantOutfit(player, outfit, scope, model)
    local records = {}

    for _, piece in ipairs(piecesOf(outfit)) do
        local record = giveItem(player, piece.item, garmentExtra(piece.extra, model))

        if not record then
            for i = 1, #records do
                takeRecord(player, records[i])
            end

            return false
        end

        records[#records + 1] = record
    end

    local characterId = characterIdOf(player)

    if not sameLookSaved(characterId, scope, Wardrobe.Look(piecesOf(outfit))) and #personalOutfits(characterId, scope) < maxOutfitsOf(player) then
        saveOutfit({
            id = DB.GenerateId(),
            kind = KIND_PERSONAL,
            ownerId = characterId,
            scope = scope,
            label = outfit.label,
            creatorDbId = outfit.creatorDbId,
            creatorName = outfit.creatorName,
            url = outfit.url,
            components = outfit.components,
            stock = {},
            createdAt = os.time(),
        })
    end

    return true
end

m:OnNetCb('payClothesItems', function(playerId, reply, paymentMethod, clothesItems, outfitIds, jobId, selectedBankId)
    local player = getPlayer(playerId)
    if not player then
        return reply(PE.UNKNOWN)
    end

    if throttled(playerId) then
        return reply(PE.TOO_MUCH_REQUESTS)
    end

    if type(clothesItems) ~= 'table' or type(outfitIds) ~= 'table' or (#clothesItems == 0 and #outfitIds == 0) then
        return reply(PE.UNKNOWN)
    end

    if jobId and not memberGrade(player, jobId) and not isStaff(player) then
        return reply(PE.NO_PERMISSION)
    end

    local model = pedModelOf(player)
    local scope = jobId or CIVIL_SCOPE
    local total = 0
    local garments = {}
    local bags = player:GetItemCount('bag')

    for i = 1, #clothesItems do
        local entry = clothesItems[i]
        local name = type(entry) == 'table' and entry.name
        local category = name and m.ClothesCategoriesByItems[name]
        local extra = category and not category.outfit and garmentExtra(entry.data, model)

        if not extra or not SEED.GetItem(name) then
            return reply(PE.UNKNOWN)
        end

        if name == 'bag' then
            bags = bags + 1

            if bags > 1 then
                return reply(PE.ALREADY_HAS_BAG)
            end
        end

        for j = 1, #HASH_TYPES do
            local hash = extra[HASH_TYPES[j]]

            if hash ~= nil then
                total = total + priceOfHash(hash, model)
            end
        end

        garments[#garments + 1] = { name = name, extra = extra }
    end

    local bought = {}
    local eco = economyMod()

    for i = 1, #outfitIds do
        local outfit = outfits[outfitIds[i]]
        local sold = outfit and (outfit.kind == KIND_SHOP or (outfit.kind == KIND_JOB and outfit.societyId == jobId))

        if not sold then
            return reply(PE.UNKNOWN)
        end

        if outfit.kind == KIND_JOB and outfit.minGradeId then
            local view = publicView(outfit, memberGrade(player, jobId))

            if view.locked and not isStaff(player) then
                return reply(PE.NO_PERMISSION)
            end
        end

        local price = eco and eco.SA(outfit.price or 0, eco.AT.MIXED) or (outfit.price or 0)
        total = total + price
        bought[#bought + 1] = { outfit = outfit, price = price }
    end

    local payment = paymentMod()
    local societyId = selectedBankId ~= '' and selectedBankId or jobId

    if total > 0 and payment and payment.CanPay and not payment.CanPay(player, total, tonumber(paymentMethod) or 1) then
        return reply(PE.NOT_ENOUGH_MONEY)
    end

    local given = {}

    for i = 1, #garments do
        local record = giveItem(player, garments[i].name, garments[i].extra)

        if not record then
            for j = 1, #given do
                takeRecord(player, given[j])
            end

            return reply(PE.NOT_ENOUGH_SPACE)
        end

        given[#given + 1] = record
    end

    local paid, payError = pay(player, total, paymentMethod, societyId, 'clothes_shop')

    if not paid then
        for j = 1, #given do
            takeRecord(player, given[j])
        end

        return reply(payError or PE.NOT_ENOUGH_MONEY)
    end

    for i = 1, #garments do
        for j = 1, #HASH_TYPES do
            local hash = garments[i].extra[HASH_TYPES[j]]

            if hash ~= nil then
                addPopularity(hash, 1)
            end
        end
    end

    for i = 1, #bought do
        local outfit, price = bought[i].outfit, bought[i].price

        if not grantOutfit(player, outfit, scope, model) then
            player:AddCurrency('cash', price, 'clothes_shop_refund')
            player:Notify(i18n('bag_full'))
        else
            outfit.popularity = (outfit.popularity or 0) + 1
            saveOutfit(outfit)

            local creator = outfit.kind == KIND_SHOP and SEED.PlayersByCharacterId and SEED.PlayersByCharacterId[outfit.creatorDbId]
            local benefit = CFG.OutfitBenefitPercentage or 0
            local share = math.floor(price * benefit / (1 + benefit))

            if creator and creator ~= player and share > 0 then
                creator:AddCurrency('cash', share, 'clothes_outfit_benefit')
            end
        end
    end

    reply(nil)
end)

m:OnNetCb('removeOutfit', function(playerId, reply, outfitId)
    local player = getPlayer(playerId)
    local outfit = player and type(outfitId) == 'string' and outfits[outfitId]

    if not outfit or (outfit.kind ~= KIND_SHOP and outfit.kind ~= KIND_JOB) then
        return reply(PE.UNKNOWN)
    end

    local allowed = outfit.creatorDbId == characterIdOf(player)
        or player:HasPermission('remove_outfit')
        or (outfit.kind == KIND_JOB and canManageJob(player, outfit.societyId))

    if not allowed then
        return reply(PE.NO_PERMISSION)
    end

    deleteOutfit(outfit)
    reply(nil)
end)

local function setPrice(hash, unscaledPrice)
    hash = toHash(hash)
    if not hash then
        return nil
    end

    if unscaledPrice ~= nil then
        local price = math.floor(tonumber(unscaledPrice) or -1)

        if price < 0 then
            return nil
        end

        catalog.prices[tostring(hash)] = price
    else
        catalog.prices[tostring(hash)] = nil
    end

    saveCatalog()

    return scaledClothePrice(catalog.prices[tostring(hash)] or baseCatalogPrice(hash, nil))
end

m:OnNetCb('setTexturePrice', function(playerId, reply, hash, unscaledPrice)
    local player = getPlayer(playerId)

    if not player or not player:HasPermission('set_clothes_prices') then
        return reply(PE.NO_PERMISSION)
    end

    local shown = setPrice(hash, unscaledPrice)
    if not shown then
        return reply(PE.UNKNOWN)
    end

    reply(nil, shown)
end)

m:OnNetCb('setTexturesPrice', function(playerId, reply, hashes, unscaledPrice)
    local player = getPlayer(playerId)

    if not player or not player:HasPermission('set_clothes_prices') then
        return reply(PE.NO_PERMISSION)
    end

    if type(hashes) ~= 'table' then
        return reply(PE.UNKNOWN)
    end

    local shown = {}

    for i = 1, #hashes do
        shown[i] = setPrice(hashes[i], unscaledPrice) or scaledClothePrice(nil)
    end

    reply(nil, shown)
end)

local function sortedGrades(society)
    local grades = {}

    for _, grade in ipairs(society and society.grades or {}) do
        grades[#grades + 1] = { id = grade.id, label = grade.label or grade.name, position = grade.position }
    end

    table.sort(grades, function(a, b)
        return (a.position or 0) < (b.position or 0)
    end)

    return grades
end

m:OnNetCb('getJobWardrobeInfos', function(playerId, reply, jobId)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = PE.UNKNOWN })
    end

    local grade, society = memberGrade(player, jobId)

    if not society or (not grade and not isStaff(player)) then
        return reply({ err = PE.NO_PERMISSION })
    end

    local jobOutfits, count = shopOutfitsPage(0, m.SORT_METHODS.POPULARITY, m.SORT_DIRECTION.DESC, nil, jobId, player)

    reply({
        bankAmount = bankAmountOf(player),
        clothes = clothesInfos(),
        outfits = jobOutfits,
        outfitsCount = count,
        canManage = canManageJob(player, jobId),
        grades = sortedGrades(society),
        personalOutfits = personalViews(player, jobId),
        maxOutfits = maxOutfitsOf(player),
    })
end)

m:OnNetCb('getHomeWardrobeInfos', function(playerId, reply)
    local player = getPlayer(playerId)
    if not player then
        return reply({ err = PE.UNKNOWN })
    end

    reply({
        bankAmount = bankAmountOf(player),
        personalOutfits = personalViews(player, CIVIL_SCOPE),
        maxOutfits = maxOutfitsOf(player),
    })
end)

m:OnNetCb('setOutfitMinGrade', function(playerId, reply, jobId, outfitId, gradeId)
    local player = getPlayer(playerId)
    local outfit = player and type(outfitId) == 'string' and outfits[outfitId]

    if not outfit or outfit.kind ~= KIND_JOB or outfit.societyId ~= jobId then
        return reply(PE.UNKNOWN)
    end

    if not canManageJob(player, jobId) then
        return reply(PE.NO_PERMISSION)
    end

    if gradeId == nil or gradeId == '' then
        outfit.minGradeId = nil
        saveOutfit(outfit)
        return reply(nil, nil)
    end

    local society = societyMod() and societyMod().GetSociety(jobId)

    for _, grade in ipairs(society and society.grades or {}) do
        if grade.id == gradeId then
            outfit.minGradeId = gradeId
            saveOutfit(outfit)
            return reply(nil, grade.label or grade.name or gradeId)
        end
    end

    reply(PE.UNKNOWN)
end)

m:OnNetCb('tryGreenScreenShot', function(playerId, reply)
    reply(getPlayer(playerId) ~= nil)
end)

local function registerCheck(player, scope)
    if wearsOutfitItem(player) then
        return PE.OUTFIT_WORN
    end

    local worn, _, records = heldPieces(player)
    local components = componentsFromWorn(worn, records, pedModelOf(player))
    local pieces = Wardrobe.Pieces(components, m.OutfitItemByComponent)

    if #pieces < 2 then
        return PE.NOT_ENOUGH_PIECES
    end

    local characterId = characterIdOf(player)

    if sameLookSaved(characterId, scope, Wardrobe.Look(pieces)) then
        return PE.OUTFIT_ALREADY_SAVED
    end

    local max = maxOutfitsOf(player)
    if #personalOutfits(characterId, scope) >= max then
        return PE.TOO_MANY_OUTFITS, max
    end

    return nil, nil, components
end

local function onWardrobe(name, handler)
    m:OnNetCb('wardrobe:' .. name, function(playerId, reply, ctx, ...)
        local player = getPlayer(playerId)
        if not player then
            return reply({ err = PE.UNKNOWN })
        end

        local scope, scopeError = scopeOf(player, ctx)
        if not scope then
            return reply({ err = scopeError })
        end

        local ok, result = pcall(handler, player, scope, ctx, ...)

        if not ok then
            IO.Error(('clothes-shops-gta5: wardrobe:%s failed: %s'):format(name, tostring(result)))
            return reply({ err = PE.UNKNOWN })
        end

        reply(result or {})
    end)
end

onWardrobe('list', function(player, scope)
    return { outfits = personalViews(player, scope) }
end)

onWardrobe('checkRegister', function(player, scope)
    local err, param = registerCheck(player, scope)
    return err and { err = err, errorParam = param } or {}
end)

onWardrobe('register', function(player, scope, ctx, label, url)
    label = trimLabel(label)

    if not label then
        return { err = PE.UNKNOWN }
    end

    if #label > LABEL_MAX then
        return { err = PE.NAME_TOO_LONG, errorParam = LABEL_MAX }
    end

    local err, param, components = registerCheck(player, scope)
    if err then
        return { err = err, errorParam = param }
    end

    if ctx.kind == 'shop' and (CFG.RegisterOutfitPrice or 0) > 0 then
        local paid, payError = pay(player, CFG.RegisterOutfitPrice, 1, nil, 'clothes_outfit_register')

        if not paid then
            return { err = payError or PE.NOT_ENOUGH_MONEY }
        end
    end

    local outfit = {
        id = DB.GenerateId(),
        kind = KIND_PERSONAL,
        ownerId = characterIdOf(player),
        scope = scope,
        label = label,
        creatorDbId = characterIdOf(player),
        creatorName = player:GetFullName(),
        url = type(url) == 'string' and url ~= '' and #url <= 512 and url or nil,
        components = components,
        stock = {},
        createdAt = os.time(),
        lastWornAt = os.time(),
    }

    saveOutfit(outfit)

    return { outfit = personalView(outfit, (heldPieces(player))) }
end)

onWardrobe('rename', function(player, scope, _, outfitId, label)
    local outfit = ownPersonal(player, scope, outfitId)
    label = trimLabel(label)

    if not outfit or not label then
        return { err = PE.UNKNOWN }
    end

    if #label > LABEL_MAX then
        return { err = PE.NAME_TOO_LONG, errorParam = LABEL_MAX }
    end

    outfit.label = label
    saveOutfit(outfit)

    return {}
end)

onWardrobe('markDead', function(player, scope, _, outfitId, componentIds)
    local outfit = ownPersonal(player, scope, outfitId)

    if not outfit or type(componentIds) ~= 'table' then
        return { err = PE.UNKNOWN }
    end

    outfit.dead = outfit.dead or {}

    for i = 1, #componentIds do
        local componentId = math.tointeger(tonumber(componentIds[i]))

        if componentId then
            outfit.dead[tostring(componentId)] = true
        end
    end

    saveOutfit(outfit)
    return {}
end)

onWardrobe('worn', function(player, scope, _, outfitId)
    local outfit = ownPersonal(player, scope, outfitId)

    if outfit then
        outfit.lastWornAt = os.time()
        saveOutfit(outfit)
    end

    return {}
end)

local function planOutfits(player, scope)
    local list = {}

    for _, outfit in ipairs(personalOutfits(characterIdOf(player), scope)) do
        list[#list + 1] = { id = outfit.id, lastWornAt = outfit.lastWornAt, pieces = piecesOf(outfit), stock = outfit.stock }
    end

    return list
end

local function slotItems()
    local items = {}

    for item in pairs(m.AllowedItemsForOutfit) do
        items[item] = true
    end

    return items
end

local function stepsPrice(steps, model)
    local total = 0
    local missing = {}

    for i = 1, #steps do
        local step = steps[i]

        if step.source == 'buy' then
            local price = Wardrobe.PiecePrice(step.piece, function(hash)
                return priceOfHash(hash, model)
            end)

            total = total + price
            missing[#missing + 1] = { item = step.piece.item, componentId = step.piece.componentId, price = price }
        end
    end

    return total, missing
end

local function planOf(player, scope, outfit)
    local worn, lying, records = heldPieces(player)
    local swap = Wardrobe.PlanSwap(piecesOf(outfit), outfit.stock, worn, lying, planOutfits(player, scope), outfit.id, slotItems())

    return swap, worn, records
end

onWardrobe('prepareWear', function(player, scope, _, outfitId)
    local outfit = ownPersonal(player, scope, outfitId)
    if not outfit then
        return { err = PE.UNKNOWN }
    end

    if wearsOutfitItem(player) then
        return { err = PE.OUTFIT_WORN }
    end

    local model = pedModelOf(player)

    if outfit.components.p and model and outfit.components.p ~= model then
        return { err = PE.WRONG_MODEL }
    end

    local swap = planOf(player, scope, outfit)
    local totalPrice, missing = stepsPrice(swap.steps, model)
    local depositTotalPrice, depositMissing = stepsPrice(swap.depositSteps, model)

    local deposits = {}

    for i = 1, #swap.deposits do
        local deposit = swap.deposits[i]
        local target = outfits[deposit.outfitId]

        deposits[#deposits + 1] = {
            item = deposit.uid:match('^([^.]+)') or deposit.uid,
            outfitId = deposit.outfitId,
            outfitLabel = target and target.label,
            componentId = deposit.componentId,
            shared = deposit.shared == true,
        }
    end

    return {
        deposits = deposits,
        missing = missing,
        totalPrice = totalPrice,
        depositMissing = depositMissing,
        depositTotalPrice = depositTotalPrice,
    }
end)

onWardrobe('wear', function(player, scope, _, outfitId, options)
    local outfit = ownPersonal(player, scope, outfitId)
    if not outfit then
        return { err = PE.UNKNOWN }
    end

    if wearsOutfitItem(player) then
        return { err = PE.OUTFIT_WORN }
    end

    options = type(options) == 'table' and options or {}

    local model = pedModelOf(player)

    if outfit.components.p and model and outfit.components.p ~= model then
        return { err = PE.WRONG_MODEL }
    end

    local swap, worn, records = planOf(player, scope, outfit)
    local deposit = options.deposit == true
    local steps = deposit and swap.depositSteps or swap.steps
    local total = stepsPrice(steps, model)
    local payment = paymentMod()

    if total > 0 and payment and payment.CanPay and not payment.CanPay(player, total, tonumber(options.paymentMethod) or 1) then
        return { err = PE.NOT_ENOUGH_MONEY }
    end

    local deposited = {}

    if deposit then
        for i = 1, #swap.deposits do
            local entry = swap.deposits[i]
            local target = outfits[entry.outfitId]
            local record = records[entry.uid]

            if target and record then
                takeRecord(player, record)
                target.stock = target.stock or {}
                target.stock[tostring(entry.componentId)] = true
                saveOutfit(target)
                deposited[entry.uid] = true
            end
        end
    end

    local equip, created, fromStock = {}, {}, {}
    local keptUids = {}

    for i = 1, #steps do
        local step = steps[i]

        if step.source == 'worn' then
            keptUids[step.uid] = true
        elseif step.source == 'inventory' then
            local record = records[step.uid]

            if record then
                equip[#equip + 1] = refOf(record)
            end
        else
            local record = giveItem(player, step.piece.item, garmentExtra(step.piece.extra, model))

            if not record then
                for j = 1, #created do
                    takeRecord(player, created[j])
                end

                return { err = PE.NO_ROOM_FOR_GARMENTS }
            end

            created[#created + 1] = record
            equip[#equip + 1] = refOf(record)

            if step.source == 'stock' then
                fromStock[#fromStock + 1] = step.piece.componentId
            end
        end
    end

    local paid, payError = pay(player, total, options.paymentMethod, options.selectedBankId, 'clothes_outfit_wear')

    if not paid then
        for j = 1, #created do
            takeRecord(player, created[j])
        end

        return { err = payError or PE.NOT_ENOUGH_MONEY }
    end

    for i = 1, #fromStock do
        outfit.stock[tostring(fromStock[i])] = nil
    end

    outfit.lastWornAt = os.time()
    saveOutfit(outfit)

    local off, offUids = {}, {}
    local outfitItems = {}

    for _, piece in ipairs(piecesOf(outfit)) do
        outfitItems[piece.item] = true
    end

    local function takeOff(held)
        if not deposited[held.uid] and not keptUids[held.uid] and not offUids[held.uid] and records[held.uid] then
            offUids[held.uid] = true
            off[#off + 1] = refOf(records[held.uid])
        end
    end

    for i = 1, #swap.off do
        takeOff(swap.off[i])
    end

    for i = 1, #worn do
        if outfitItems[worn[i].item] then
            takeOff(worn[i])
        end
    end

    return { items = equip, off = off }
end)

onWardrobe('deposit', function(player, scope, _, outfitId)
    local outfit = ownPersonal(player, scope, outfitId)
    if not outfit then
        return { err = PE.UNKNOWN }
    end

    local worn, _, records = heldPieces(player)
    local wornBySignature = {}

    for i = 1, #worn do
        wornBySignature[worn[i].signature] = wornBySignature[worn[i].signature] or worn[i]
    end

    outfit.stock = outfit.stock or {}
    local count = 0

    for _, piece in ipairs(piecesOf(outfit)) do
        local held = wornBySignature[piece.signature]

        if held and not Wardrobe.InStock(outfit.stock, piece.componentId) and records[held.uid] then
            takeRecord(player, records[held.uid])
            outfit.stock[tostring(piece.componentId)] = true
            wornBySignature[piece.signature] = nil
            count = count + 1
        end
    end

    if count == 0 then
        return { err = PE.NOT_ENOUGH_PIECES }
    end

    saveOutfit(outfit)
    return {}
end)

onWardrobe('delete', function(player, scope, _, outfitId)
    local outfit = ownPersonal(player, scope, outfitId)
    if not outfit then
        return { err = PE.UNKNOWN }
    end

    local model = pedModelOf(player)
    local given = {}

    for _, piece in ipairs(piecesOf(outfit)) do
        if Wardrobe.InStock(outfit.stock, piece.componentId) then
            local record = giveItem(player, piece.item, garmentExtra(piece.extra, model))

            if not record then
                for i = 1, #given do
                    takeRecord(player, given[i])
                end

                return { err = PE.NO_ROOM_FOR_GARMENTS }
            end

            given[#given + 1] = record
        end
    end

    local copy = publishedCopyOf(outfit.id)
    while copy do
        deleteOutfit(copy)
        copy = publishedCopyOf(outfit.id)
    end

    deleteOutfit(outfit)
    return {}
end)

onWardrobe('publish', function(player, scope, ctx, outfitId)
    local outfit = ownPersonal(player, scope, outfitId)
    if not outfit then
        return { err = PE.UNKNOWN }
    end

    local isJob = ctx.kind == 'job'

    if isJob and not canManageJob(player, ctx.jobId) then
        return { err = PE.NO_PERMISSION }
    end

    local kind = isJob and KIND_JOB or KIND_SHOP

    if publishedCopyOf(outfit.id, kind) then
        return { err = PE.OUTFIT_ALREADY_ON_SALE }
    end

    if #piecesOf(outfit) < 2 then
        return { err = PE.NOT_ENOUGH_PIECES }
    end

    local price = 0

    if not isJob then
        local eco = economyMod()
        local scaled = outfitPrice(outfit, pedModelOf(player)) * (1 + (CFG.OutfitBenefitPercentage or 0))
        price = eco and eco.UnscaleAmount(scaled, eco.AT.MIXED) or math.ceil(scaled)
    end

    saveOutfit({
        id = DB.GenerateId(),
        kind = kind,
        sourceId = outfit.id,
        societyId = isJob and ctx.jobId or nil,
        label = outfit.label,
        creatorDbId = outfit.creatorDbId or characterIdOf(player),
        creatorName = outfit.creatorName or player:GetFullName(),
        url = outfit.url,
        components = outfit.components,
        price = price,
        popularity = 0,
        createdAt = os.time(),
    })

    return {}
end)

onWardrobe('unpublish', function(player, scope, ctx, outfitId)
    local outfit = ownPersonal(player, scope, outfitId)
    if not outfit then
        return { err = PE.UNKNOWN }
    end

    local copy = publishedCopyOf(outfit.id, ctx.kind == 'job' and KIND_JOB or KIND_SHOP)
    if not copy then
        return { err = PE.UNKNOWN }
    end

    deleteOutfit(copy)
    return {}
end)

m:OnStart(function()
    while not DB or not DB.IsReady() do
        Wait(250)
    end

    ensureLoaded()

    local count = 0
    for _ in pairs(outfits) do count = count + 1 end

    IO.Debug(('clothes-shops-gta5: server ready, %d outfit(s)'):format(count))
end)
