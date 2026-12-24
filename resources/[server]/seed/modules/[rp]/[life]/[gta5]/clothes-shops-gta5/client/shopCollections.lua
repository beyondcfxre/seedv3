--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')
local CFG = m:CFG()

local ui = Modules.Get('ui')

m.categoriesOrder = {}

m.categoriesUtils = {}

m.catalogReady = false

local function initCategoriesOrderAndUtils()
    if #m.categoriesOrder > 0 then return end

    local zIndexesByIds = {}

    for componentId = 0, (rageE.PedComponentNUM - 1) do
        local clothCategoryComponentCfg = m.ClothesCategories.Components[componentId]

        if clothCategoryComponentCfg then
            local id = m.GetUniqueCIdFromCategoryId(componentId, false)
            m.categoriesOrder[#m.categoriesOrder + 1] = id
            zIndexesByIds[id] = clothCategoryComponentCfg.zIndex
            m.categoriesUtils[id] = { componentId = componentId }
        end
    end

    for propId = 0, (rageE.PedPropNUM - 1) do
        local clothCategoryPropCfg = m.ClothesCategories.Props[propId]

        if clothCategoryPropCfg then
            local id = m.GetUniqueCIdFromCategoryId(propId, true)
            m.categoriesOrder[#m.categoriesOrder + 1] = id
            zIndexesByIds[id] = clothCategoryPropCfg.zIndex + 100
            m.categoriesUtils[id] = { componentId = propId }
        end
    end

    table.sort(m.categoriesOrder, function(a, b)
        return zIndexesByIds[a] < zIndexesByIds[b]
    end)
end

function m.IsUndershirtRequired(colComponent)
    if colComponent.ur ~= nil then
        return colComponent.ur
    end

    local texs = colComponent.texs
    for i = 1, #texs do
        local hash = texs[i].h
        if hash then
            return DoesShopPedApparelHaveRestrictionTag(hash, `OPEN_JACKET`, rageE.ShopPedApparel.COMPONENT)
        end
    end

    return false
end

local DECAL_OPTIONAL_COMPONENT <const> = { cid = m.GetUniqueCIdFromCategoryId(rageE.PedComponent.Decal, false) }
local UNDERSHIRT_CID <const> = m.GetUniqueCIdFromCategoryId(rageE.PedComponent.Undershirt, false)
local TOP_OPTIONAL_COMPONENTS <const> = { { cid = UNDERSHIRT_CID, required = false }, DECAL_OPTIONAL_COMPONENT }
local TOP_REQUIRING_UNDERSHIRT_COMPONENTS <const> = { { cid = UNDERSHIRT_CID, required = true }, DECAL_OPTIONAL_COMPONENT }
local UNDERSHIRT_OPTIONAL_COMPONENTS <const> = { DECAL_OPTIONAL_COMPONENT }

local function createCategoryInChunk(chunk, uniqueCategoryId, componentId, isProp)
    local cfg
    if isProp then
        cfg = m.ClothesCategories.Props[componentId]
    else
        cfg = m.ClothesCategories.Components[componentId]
    end
    if not cfg then return nil end

    local key = tostring(uniqueCategoryId)
    local existing = chunk.categories[key]
    if existing then return existing end

    local nuiCategory = {
        name = cfg.item or cfg.name,
        label = i18n(cfg.label),
        components = {}
    }
    if not isProp then
        nuiCategory.isComponent = true
        nuiCategory.display = cfg.item ~= nil
    else
        nuiCategory.display = cfg.item and true or false
    end

    chunk.categories[key] = nuiCategory
    return nuiCategory
end

local function getTextureGameData(hash, isProp, isFake)
    local shopApparel = not isFake and m.GetShopApparel(hash, isProp, false)
    if not shopApparel then
        return nil, 0
    end

    local labelText = shopApparel.textLabel ~= '' and GetLabelText(shopApparel.textLabel) or 'NULL'
    return labelText ~= 'NULL' and labelText or nil, shopApparel.cost
end

local function ingestDrawable(chunk, file, drawIdx, displayedIdxByCategory)
    local reader = file.reader
    local refStart, refCount, slot, _, flags, drawPriceIdx = reader.Drawable(drawIdx)
    if refCount == 0 then
        return
    end

    local isProp = flags & Spak.DRAW_PROP ~= 0
    local isFake = flags & Spak.DRAW_FAKE ~= 0
    local hasNames = flags & Spak.DRAW_HAS_NAMES ~= 0

    local shopApparel = m.GetShopApparel(reader.CatalogHashAt(reader.Ref(refStart)), isProp, isFake)
    if not shopApparel then
        IO.Debug(('clothes-shops-gta5: no game data for catalog drawable %d of %s (%s)'):format(drawIdx, file.path, file.resource))
        return
    end

    local componentId = slot ~= Spak.SLOT_UNKNOWN and slot or shopApparel.componentType
    local uniqueCategoryId = m.GetUniqueCIdFromCategoryId(componentId, isProp)
    local nuiCategory = createCategoryInChunk(chunk, uniqueCategoryId, componentId, isProp)
    if not nuiCategory then
        return
    end

    local nextIdx = (displayedIdxByCategory[uniqueCategoryId] or 0) + 1
    displayedIdxByCategory[uniqueCategoryId] = nextIdx
    local fallbackName = string.format('%s #%d', nuiCategory.label, nextIdx)

    local clothCategoryComponentCfg = not isProp and m.ClothesCategories.Components[componentId] or nil
    local optionalComponents
    if clothCategoryComponentCfg and clothCategoryComponentCfg.item == 'top' then
        if componentId == rageE.PedComponent.Undershirt then
            optionalComponents = UNDERSHIRT_OPTIONAL_COMPONENTS
        else
            local required = Spak.UndershirtOf(flags)
            if required == nil and componentId == rageE.PedComponent.Torso2 and not isFake then
                required = DoesShopPedApparelHaveRestrictionTag(reader.CatalogHashAt(reader.Ref(refStart)), `OPEN_JACKET`, rageE.ShopPedApparel.COMPONENT)
            end

            optionalComponents = required and componentId == rageE.PedComponent.Torso2 and TOP_REQUIRING_UNDERSHIRT_COMPONENTS or TOP_OPTIONAL_COMPONENTS
        end
    end
    local nuiTexs = {}

    for r = refStart, refStart + refCount - 1 do
        local hashIdx = reader.Ref(r)
        local hash, hashDrawIdx, _, priceIdx, order = reader.CatalogAt(hashIdx)

        local price
        if priceIdx ~= 0 then
            price = reader.Price(priceIdx)
        elseif hashDrawIdx == drawIdx and order ~= Spak.ORDER_NONE and not ShopApparel.HasGateOverride(hash) then
            price = reader.Price(drawPriceIdx)
        else
            local _
            _, _, _, _, price = ShopApparel.GetCatalogInfo(hash, file.model)
        end
        local name = hasNames and reader.Name(hashIdx) or nil

        local gameLabel, cost = nil, 0
        if file.dlc == '' and (not name or not price) then
            gameLabel, cost = getTextureGameData(hash, isProp, isFake)
        end

        nuiTexs[#nuiTexs + 1] = {
            l = tostring(name or gameLabel or fallbackName),
            p = m.GetScaledClothePrice(price or (cost ~= 0 and cost or nil)),
            h = hash,
            oc = optionalComponents
        }
    end

    nuiCategory.components[#nuiCategory.components + 1] = {
        d = shopApparel.drawable,
        ts = nuiTexs
    }
end

function m.GetCollectionShops(shops)
    local shopsSet, visualShops = {}, {}
    local shouldEnsureCitizenBrands = false

    for i = 1, #shops do
        local shopBrand = shops[i]
        local shopBrandInfo = m.GetShopBrandInfo(shopBrand)
        shopsSet[shopBrand] = true

        local visualBrand = shopBrandInfo and shopBrandInfo.visualRedirectToBrand or shopBrand
        local visualBrandInfo = m.GetShopBrandInfo(visualBrand)
        visualShops[visualBrand] = true

        if CFG.SimpleCitizenBrands and visualBrandInfo and visualBrandInfo.citizen then
            shouldEnsureCitizenBrands = true
        end
    end

    if shouldEnsureCitizenBrands then
        for shopBrand, shopBrandInfo in pairs(m.GetShopBrandsInfo()) do
            local visualBrand = shopBrandInfo.visualRedirectToBrand or shopBrand
            local visualBrandInfo = m.GetShopBrandInfo(visualBrand)

            if visualBrandInfo and visualBrandInfo.citizen then
                visualShops[visualBrand] = true
            end
        end
    end

    return shopsSet, visualShops
end

local streamedModels = {}
local streamedOrder = {}
local pendingModels = {}

local chunkIndexes = {}
local sentCount = 0
local isStreaming = false

local STREAMING_SCOPE <const> = setmetatable({}, {
    __close = function()
        isStreaming = false
        collectgarbage('collect')
    end
})

local function streamModel(model)
    ShopApparel.LoadModel(model)

    local displayedIdxByCategory = {}
    local collections = ShopApparel.GetCollections(model)
    if #collections == 0 then
        return
    end

    GAME.RequestModel(model)

    for i = 1, #collections do
        local collection = collections[i]

        if ShopApparel.IsGateAllowed(collection.gate) then
            local shops = {}
            for brand in pairs(m.GetBrandsFromMask(collection.brandMask)) do
                shops[#shops + 1] = brand
            end

            local visualShops = {}
            for brand in pairs(select(2, m.GetCollectionShops(shops))) do
                visualShops[#visualShops + 1] = brand
            end

            local key = model .. ':' .. collection.name
            local index = chunkIndexes[key]
            if not index then
                sentCount = sentCount + 1
                index = sentCount
                chunkIndexes[key] = index
            end

            local chunk = {
                index = index,
                label = collection.name,
                ped = model,
                visualShops = visualShops,
                categories = {}
            }

            ShopApparel.ForEachCollectionDrawable(collection, function(file, drawIdx)
                ingestDrawable(chunk, file, drawIdx, displayedIdxByCategory)
            end)

            ui.vueUi:SendMessage({
                action = 'clothingShop_cacheCatalogChunk',
                chunk = chunk
            })

            Wait(0)
        end
    end

    SetModelAsNoLongerNeeded(model)
end

local function drainPasses()
    if isStreaming then return end
    isStreaming = true

    local _ <close> = STREAMING_SCOPE

    while not (ui and ui.vueUi and ui.vueUi.loaded) or not m.AreSettingsReady() do
        Wait(50)
    end

    initCategoriesOrderAndUtils()

    while #pendingModels > 0 do
        local model = table.remove(pendingModels, 1)

        streamModel(model)

        if not streamedModels[model] then
            streamedModels[model] = true
            streamedOrder[#streamedOrder + 1] = model
        end

        ui.vueUi:SendMessage({
            action = 'clothingShop_catalogLoaded',
            total = sentCount
        })

        m.catalogReady = true
    end

    IO.Debug(('clothes-shops-gta5: catalog streamed (%d collections, Lua heap %.1f KB)'):format(sentCount, collectgarbage('count')))
end

function m.RequestCatalogPass(model)
    model = Spak.I32(model or CPlayer.GetModel())

    local queued = false
    for i = 1, #pendingModels do
        queued = queued or pendingModels[i] == model
    end

    if not queued then
        pendingModels[#pendingModels + 1] = model
    end

    m:Thread(drainPasses)
end

function m.EnsureCatalogStreamed(model)
    model = Spak.I32(model)
    if streamedModels[model] then
        return
    end

    m.RequestCatalogPass(model)

    if not coroutine.isyieldable() then
        return
    end

    while not streamedModels[model] do
        Wait(50)
    end
end

function m.StreamLoadCatalog()
    if #streamedOrder == 0 then
        m.RequestCatalogPass()
        return
    end

    for i = 1, #streamedOrder do
        m.RequestCatalogPass(streamedOrder[i])
    end
end

SEED.On('modelUpdated', function(model)
    if not streamedModels[Spak.I32(model)] then
        m.RequestCatalogPass(model)
    end
end)

SEED.On('shopApparelChanged', function(model)
    if streamedModels[Spak.I32(model)] then
        m.RequestCatalogPass(model)
    end
end)

m:Thread(function()
    m.RequestCatalogPass()
end)
