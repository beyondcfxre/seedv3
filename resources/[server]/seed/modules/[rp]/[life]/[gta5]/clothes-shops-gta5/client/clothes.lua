--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')
local CFG = m:CFG()

local items = Modules.Get('items')

local eco = Modules.Get('economy')

function m.GetScaledClothePrice(price)
    local scaledPrice = eco.SA(price or CFG.DefaultPrice, eco.AT.LIFE_COSTS)
    return math.ceil(scaledPrice * CFG.Multiplier)
end

function m.GetShopApparel(hash, isProp, isFake)
    if isFake then
        return isProp and GAME.GetFakeShopPedProp(hash) or GAME.GetFakeShopPedComponent(hash)
    end

    local shopApparel = isProp and GAME.GetShopPedProp(hash) or GAME.GetShopPedComponent(hash)
    return shopApparel.hash ~= 0 and shopApparel or nil
end

function m.GetClotheInfo(hash)
    local found, slot, isProp, isFake, _, _, brandMask = ShopApparel.GetCatalogInfo(hash, CPlayer.GetModel())
    if not found then
        return false, nil, false, false, 0
    end

    if slot == nil then
        local shopApparel = m.GetShopApparel(hash, isProp, isFake)
        slot = shopApparel and shopApparel.componentType
    end

    return true, slot, isProp, isFake, brandMask
end

function m.GetClotheVariation(hash, isProp, isFake)
    local shopApparel = m.GetShopApparel(hash, isProp, isFake)
    if not shopApparel then
        return nil, nil
    end

    return shopApparel.drawable, shopApparel.texture
end

function m.GetClotheLabel(hash, isProp, isFake)
    local name = ShopApparel.GetCatalogName(hash, CPlayer.GetModel())
    if name or isFake then
        return name
    end

    local shopApparel = m.GetShopApparel(hash, isProp, false)
    if not shopApparel or shopApparel.textLabel == '' then
        return nil
    end

    local labelText = GetLabelText(shopApparel.textLabel)
    return labelText ~= 'NULL' and labelText or nil
end

function m.GetClotheBrands(hash)
    local _, _, _, _, brandMask = m.GetClotheInfo(hash)
    return m.GetBrandsFromMask(brandMask)
end

local clothesPreviewed = {}
local hiddenTopSkin = nil

function m.SetShopTopHidden(hidden)
    if hidden then
        if hiddenTopSkin then
            return
        end

        local skinIds = {}
        for _, componentId in ipairs({ rageE.PedComponent.Torso2, rageE.PedComponent.Undershirt, rageE.PedComponent.Decal, rageE.PedComponent.Torso }) do
            for _, skinId in ipairs(CPlayer.GetPartialSkinIdsFromComponentId(componentId)) do
                skinIds[#skinIds + 1] = skinId
            end
        end

        hiddenTopSkin = CPlayer.GetPartialSkin(skinIds, true)

        for _, componentId in ipairs({ rageE.PedComponent.Torso2, rageE.PedComponent.Undershirt }) do
            local component = items.GetUnequippedPedComponent(CPlayer.GetModel(), componentId)
            CPlayer.SetPedComponentVariation(componentId, component[1], component[2] or 0, nil, true)
        end

        CPlayer.SetPedComponentVariation(rageE.PedComponent.Decal, 0, 0, nil, true)
        items.TryRefreshClothGlovesFromSkin()

    elseif hiddenTopSkin then
        CPlayer.ApplyPartialSkin(hiddenTopSkin, true)
        hiddenTopSkin = nil
    end
end

local function processComponentSet(componentId, category)
    if componentId == rageE.PedComponent.Torso2 then
        local unequippedUndershirtComponent = items.GetUnequippedPedComponent(CPlayer.GetModel(), rageE.PedComponent.Undershirt)
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Undershirt, unequippedUndershirtComponent[1], unequippedUndershirtComponent[2] or 0, nil)
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Decal, 0, 0, nil)
        items.TryRefreshClothGlovesFromSkin()
    elseif componentId == rageE.PedComponent.Undershirt and category.item and category.item == 'top' then
        local unequippedTorso2Component = items.GetUnequippedPedComponent(CPlayer.GetModel(), rageE.PedComponent.Torso2)
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Torso2, unequippedTorso2Component[1], unequippedTorso2Component[2] or 0, nil)
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Decal, 0, 0, nil)
        items.TryRefreshClothGlovesFromSkin()
    end
end

function m.GetUniqueCIdFromCategoryId(id, isProp)
    id = id + 1
    return isProp and id << 8 or id
end

function m.GetCategoryIdFromUniqueCId(id)
    local isProp = id & (0xFF << 8) ~= 0
    if isProp then
        return (id >> 8) - 1, true
    end

    return id - 1, false
end

local function getPartialSkinToRestore(partialSkinIds)
    local partialSkin = m.PartialSkin
    local partialSkinToRestore = {}

    for i = 1, #partialSkinIds do
        local partialSkinId = partialSkinIds[i]
        local partialSkinItem = partialSkin[partialSkinId]

        if partialSkinItem then
            partialSkinToRestore[partialSkinId] = partialSkinItem
        end
    end

    return partialSkinToRestore
end

function m.GetCategoriesOfWornComponent()
    local playerInventory = CPlayer.GetCharacterInventory()

    while not playerInventory do
        Wait(0)
        playerInventory = CPlayer.GetCharacterInventory()
    end

    local invItems = playerInventory.items
    local wornCategories = {}

    for i = 1, #invItems do
        local invItem = invItems[i]
        local itemName = invItem.name
        if invItem.extra?.e and m.AllowedItemsForOutfit[itemName] then
            wornCategories[itemName] = m.ClothesCategoriesByItems[itemName].componentId
        end
    end

    return wornCategories
end

function m.BuildClothesOverrides(clothesInfos)
    local clothesHash = clothesInfos.hash
    local popularities = clothesInfos.popularity
    local priceOverrides = clothesInfos.priceOverride

    local entries = {}
    for i = 1, #clothesHash do
        local popularity = popularities and popularities[i]
        local priceOverride = priceOverrides and priceOverrides[i]

        if popularity or priceOverride then
            local entry = {}
            if popularity then
                entry.popularity = popularity
            end
            if priceOverride then
                entry.p = m.GetScaledClothePrice(priceOverride)
            end
            entries[clothesHash[i]] = entry
        end
    end

    local overrides = {}
    ShopApparel.ForEachCatalogHash(CPlayer.GetModel(), function(hash)
        local entry = entries[hash]
        if entry then
            overrides[hash] = entry
        end
    end)

    return overrides
end

function m.PreviewClothe(uniqueCategoryId, drawableId, hash, fromBasket, ignoreProcess)
    local found, componentId, isProp, isFake = m.GetClotheInfo(hash)
    if not found then
        return false
    end

    local unknownToGame = false
    if not isProp and not (componentId and m.ClothesCategories.Components[componentId]) then
        local askedComponentId, askedIsProp = m.GetCategoryIdFromUniqueCId(uniqueCategoryId)

        if not askedIsProp and m.ClothesCategories.Components[askedComponentId] then
            componentId = askedComponentId
            unknownToGame = true
        end
    end

    if not componentId then
        return false
    end

    if not isProp and componentId == rageE.PedComponent.Torso then
        items.TryRefreshClothGloves(not isFake and hash or nil)
        return true
    end

    local variationDrawable, textureIdx = m.GetClotheVariation(hash, isProp, isFake)
    if not variationDrawable then
        if not unknownToGame then
            return false
        end

        variationDrawable, textureIdx = 0, 0
    end

    local clothCategoryComponentCfg = m.ClothesCategories.Components[componentId]

    if not isProp and clothCategoryComponentCfg then
        IO.Debug("Setting component variation", componentId, variationDrawable, textureIdx)
        if componentId == rageE.PedComponent.Mask then
            CPlayer.AdaptFaceToMask(variationDrawable)
        end
        CPlayer.SetPedComponentVariation(componentId, variationDrawable, textureIdx, nil, true)
        if not ignoreProcess then
            processComponentSet(componentId, clothCategoryComponentCfg)
        end
    elseif isProp and m.ClothesCategories.Props[componentId] then
        CPlayer.SetPedPropIndex(componentId, variationDrawable, textureIdx, true, true)
    else
        IO.Debug("No category cfg found")
        return false
    end

    if fromBasket then
        clothesPreviewed[uniqueCategoryId] = { d = drawableId, h = hash, ignoreProcess = ignoreProcess }
    end

    return true
end

function m.ClearBasket()
    m.UnpreviewAllClothesInBasket()
    m.outfitsInBasket = {}
end

function m.UnpreviewAllClothesInBasket()
    m.SetShopTopHidden(false)
    CPlayer.ApplyPartialSkin(m.PartialSkin)
    clothesPreviewed = {}
end

function m.UnpreviewClothe(uniqueCategoryId, fromBasket)
    if not fromBasket and clothesPreviewed[uniqueCategoryId] then
        local clothe = clothesPreviewed[uniqueCategoryId]

        m.PreviewClothe(uniqueCategoryId, clothe.d, clothe.h, true)

        if m.categoriesUtils[uniqueCategoryId].componentId == rageE.PedComponent.Torso2 then
            local undershirtUniqueCategoryId = m.GetUniqueCIdFromCategoryId(rageE.PedComponent.Undershirt, false)
            local undershirtClothe = clothesPreviewed[undershirtUniqueCategoryId]
            if undershirtClothe then
                m.PreviewClothe(undershirtUniqueCategoryId, undershirtClothe.d, undershirtClothe.h, true)
            end

            local decalUniqueCategoryId = m.GetUniqueCIdFromCategoryId(rageE.PedComponent.Decal, false)
            local decalClothe = clothesPreviewed[decalUniqueCategoryId]
            if decalClothe then
                m.PreviewClothe(decalUniqueCategoryId, decalClothe.d, decalClothe.h, true)
            end
        end

        return
    elseif fromBasket then
        clothesPreviewed[uniqueCategoryId] = nil
    end

    m.RestoreOwnedClothe(uniqueCategoryId)
end

function m.RestoreOwnedClothe(uniqueCategoryId, skipResolveCategory)
    local categoryId, isProp
    if not skipResolveCategory then
        categoryId, isProp = m.GetCategoryIdFromUniqueCId(uniqueCategoryId)
    else
        categoryId, isProp = uniqueCategoryId, false
    end

    local partialSkinIds = nil
    if isProp then
        partialSkinIds = CPlayer.GetPartialSkinIdsFromPropId(categoryId)
    else
        partialSkinIds = CPlayer.GetPartialSkinIdsFromComponentId(categoryId)
    end

    local partialSkinToRestore = getPartialSkinToRestore(partialSkinIds)
    CPlayer.ApplyPartialSkin(partialSkinToRestore, true)

    if not isProp and categoryId == rageE.PedComponent.Torso2 then
        items.TryRefreshClothGlovesFromSkin()

        m.RestoreOwnedClothe(rageE.PedComponent.Undershirt, true)
        m.RestoreOwnedClothe(rageE.PedComponent.Decal, true)
    end
end

for _, method in ipairs({ 'PreviewClothe', 'UnpreviewClothe' }) do
    local updatePreview = m[method]
    m[method] = function(...)
        local wasHidden = hiddenTopSkin ~= nil
        if wasHidden then m.SetShopTopHidden(false) end
        local result = updatePreview(...)
        if wasHidden then m.SetShopTopHidden(true) end
        return result
    end
end
