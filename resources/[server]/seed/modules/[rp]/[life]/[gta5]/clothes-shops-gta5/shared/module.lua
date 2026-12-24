--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')

local brandAccessChecks = {}

local PComp <const> = rageE.PedComponent
local PProp <const> = rageE.PedProp

m.ClothesCategories = {
    Components = {
        [PComp.Mask] = { name = 'Masque', label = 'mask', zIndex = 1, item = 'mask', boneId = rageE.PedBoneTag.SKEL_Head, dist = 0.6 },
        [PComp.Torso] = { name = 'Gants', label = 'gloves', zIndex = 6, item = 'gloves', boneId = rageE.PedBoneTag.SKEL_R_Hand, dist = 0.6 },
        [PComp.Legs] = { name = 'Bas', label = 'pants', zIndex = 9, item = 'bottom', zOffset = -0.5, dist = 1.0 },
        [PComp.Bag] = { name = 'Sac', label = 'bag', zIndex = 8, item = 'bag', zOffset = 0.2, dist = 1.1 },
        [PComp.Shoes] = { name = 'Chaussures', label = 'shoes', zIndex = 10, item = 'shoes', zOffset = -0.75, dist = 0.7 },
        [PComp.Accessory] = { name = 'Accessoire', label = 'accessory', zIndex = 7, item = 'accessory', zOffset = 0.2, dist = 0.7 },
        [PComp.Undershirt] = { name = 'Sous-vêtement', label = 'layouts.words.undershirt', zIndex = 4, zOffset = 0.2, dist = 0.9 },
        [PComp.Kevlar] = { name = 'Kevlar', label = 'kevlar', zIndex = 3, item = 'kevlar', zOffset = 0.2, dist = 0.9 },
        [PComp.Decal] = { name = 'Calque', label = 'clothes_shops_category_decal', zIndex = 5, zOffset = 0.2, dist = 0.9 },
        [PComp.Torso2] = { name = 'Haut', label = 'top', zIndex = 2, item = 'top', zOffset = 0.2, dist = 0.9 },
    },
    Props = {
        [PProp.Head] = { name = 'Chapeau', label = 'hat', zIndex = 1, item = 'hat', boneId = rageE.PedBoneTag.SKEL_Head, zOffset = 0.08, dist = 0.5 },
        [PProp.Eyes] = { name = 'Lunettes', label = 'glasses', zIndex = 2, item = 'glasses', boneId = rageE.PedBoneTag.SKEL_Head, dist = 0.5 },
        [PProp.Ears] = { name = 'Oreilles', label = 'ears', zIndex = 3, item = 'ears', boneId = rageE.PedBoneTag.SKEL_Head, dist = 0.5 },
        [PProp.Mouth] = { name = 'Mouth', label = 'layouts.words.mouth', zIndex = 4 },
        [PProp.LeftHand] = { name = 'LeftHand', label = 'layouts.words.left_hand', zIndex = 5 },
        [PProp.RightHand] = { name = 'RightHand', label = 'layouts.words.right_hand', zIndex = 6 },
        [PProp.LeftWrist] = { name = 'Montre', label = 'layouts.words.watch', zIndex = 7, item = 'left_wrist', boneId = rageE.PedBoneTag.SKEL_L_Hand, dist = 0.4 },
        [PProp.RightWrist] = { name = 'Bracelet', label = 'bracelet', zIndex = 8, item = 'right_wrist', boneId = rageE.PedBoneTag.SKEL_R_Hand, dist = 0.4 },
        [PProp.Hip] = { name = 'Hip', label = 'layouts.words.hip', zIndex = 9 }
    }
}

m.ClothesCategoriesByItems = {}

for componentId, clothCategory in pairs(m.ClothesCategories.Components) do
    if clothCategory.item then
        m.ClothesCategoriesByItems[clothCategory.item] = { component = true, componentId = componentId }
    end
end

for propId, clothCategory in pairs(m.ClothesCategories.Props) do
    if clothCategory.item then
        m.ClothesCategoriesByItems[clothCategory.item] = { prop = true, componentId = propId }
    end
end

m.ClothesCategoriesByItems['outfit'] = { outfit = true }

m.AllowedItemsForOutfit = {
    ['top'] = true,
    ['bottom'] = true,
    ['shoes'] = true,
    ['gloves'] = true,
    ['accessory'] = true,
}

function m.IsClothComponent(id)
    local clothComponents = {
        [PComp.Mask] = true,
        [PComp.Torso] = true,
        [PComp.Legs] = true,
        [PComp.Bag] = true,
        [PComp.Shoes] = true,
        [PComp.Accessory] = true,
        [PComp.Undershirt] = true,
        [PComp.Kevlar] = true,
        [PComp.Decal] = true,
        [PComp.Torso2] = true,
    }

    return clothComponents[id] ~= nil
end

function m.RegisterBrandAccessCheck(brand, checkFn)
    brandAccessChecks[brand] = checkFn
end

function m.CanInteractWithBrand(brand, ...)
    local checkFn = brandAccessChecks[brand]
    if not checkFn then
        return true
    end

    return checkFn(...) or false
end

function m.IsBrandAccessRestricted(brand)
    return brandAccessChecks[brand] ~= nil
end

function m.GetUnrestrictedBrands()
    local brands = {}

    for brand, brandInfo in pairs(m.GetShopBrandsInfo()) do
        if not brandInfo.restricted then
            brands[#brands + 1] = brand
        end
    end

    return brands
end

function m.IsBrandRestricted(brands)
    if not next(brands) then
        return true
    end

    for brand in pairs(brands) do
        local brandInfo = m.GetShopBrandInfo(brand)

        if brandInfo and brandInfo.restricted then
            return true
        end
    end

    return false
end

local COLLECTION_GATES <const> = {
    exclu_unity = { 'unity' },
    exclu_legacy = { 'unity_legacy' },
    sasp_legacy = { 'unity_legacy', 'hurricane_fa' },
    lspd_unity = { 'unity' },
    lspd_hurricane = { 'hurricane', 'hurricane_fa' },
    lsmc_hurricane = { 'hurricane', 'hurricane_fa' },
}

function m.IsShopCollectionAllowed(gate)
    local serverIds = COLLECTION_GATES[gate]
    if not serverIds then
        return true
    end

    for i = 1, #serverIds do
        if CHECK_SERVER_ID(serverIds[i]) then
            return true
        end
    end

    return false
end

ShopApparel.SetCollectionGateFilter(m.IsShopCollectionAllowed)

function m.GetBrandsFromMask(brandMask)
    local brands = {}
    for brand = 0, 62 do
        if brandMask & (1 << brand) ~= 0 then
            brands[brand] = true
        end
    end

    return brands
end
