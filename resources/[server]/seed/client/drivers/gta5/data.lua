--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

do
    local SHOP_FORCED <const> = 1
    local SHOP_VARIANTS <const> = 2

    local function getGlobalIndex(model, slot, isProp, dlcName, localIndex)
        local ped = PlayerPedId()
        if Spak.I32(GetEntityModel(ped)) ~= model then
            return nil
        end

        local globalIndex
        if isProp then
            globalIndex = GetPedPropGlobalIndexFromCollection(ped, slot, dlcName, localIndex)
        else
            globalIndex = GetPedDrawableGlobalIndexFromCollection(ped, slot, dlcName, localIndex)
        end

        return globalIndex and globalIndex >= 0 and globalIndex or nil
    end

    local function getCollectionVariation(ped, slot, isProp, globalIndex)
        local dlcName, localIndex
        if isProp then
            dlcName = GetPedCollectionNameFromProp(ped, slot, globalIndex)
            localIndex = GetPedCollectionLocalIndexFromProp(ped, slot, globalIndex)
        else
            dlcName = GetPedCollectionNameFromDrawable(ped, slot, globalIndex)
            localIndex = GetPedCollectionLocalIndexFromDrawable(ped, slot, globalIndex)
        end

        if not dlcName or not localIndex or localIndex < 0 then
            return nil, nil
        end

        return dlcName, localIndex
    end

    local otherModelsLoaded = false

    local function loadOtherModels()
        if otherModelsLoaded then
            return false
        end

        otherModelsLoaded = true

        local generation = ShopApparel.generation
        ShopApparel.LoadAllModels()

        return generation ~= ShopApparel.generation
    end

    local function findApparel(hash)
        local file, index = ShopApparel.FindApparel(hash, CPlayer.GetModel())
        if not file then
            file, index = ShopApparel.FindApparel(hash)
        end

        return file, index
    end

    local function getPackShopApparel(hash, wantProp)
        local file, index = findApparel(hash)
        if not file or file.dlc == '' then
            return nil
        end

        local _, slot, isProp, localDrawable, texture, _, label, cost = file.reader.ApparelAt(index)
        if isProp ~= wantProp then
            return nil
        end

        local drawable = getGlobalIndex(file.model, slot, isProp, file.dlc, localDrawable)
        if not drawable then
            return nil
        end

        return {
            lockHash = 0,
            hash = Spak.U32(hash),
            locate = 0,
            drawable = drawable,
            texture = texture,
            cost = cost,
            componentType = slot,
            shopEnum = 0,
            character = 0,
            textLabel = label or ''
        }
    end

    local function getEngineShopApparel(hash, nativeHash)
        local view = Structs.New("ShopPedComponent")
        Citizen.InvokeNative(nativeHash, hash, view:Buffer(), Citizen.ReturnResultAnyway())
        return view:Parse()
    end

    local function getShopApparel(hash, wantProp, nativeHash)
        local packApparel = getPackShopApparel(hash, wantProp)
        if packApparel then
            return packApparel
        end

        local shopApparel = getEngineShopApparel(hash, nativeHash)
        if shopApparel.hash == 0 and loadOtherModels() then
            return getPackShopApparel(hash, wantProp) or shopApparel
        end

        return shopApparel
    end

    function GTA5.GetShopPedComponent(componentHash)
        return getShopApparel(componentHash, false, 0x74C0E2A57EC66760)
    end

    function GTA5.GetShopPedProp(componentHash)
        return getShopApparel(componentHash, true, 0x5D5CAFF661DDF6FC)
    end

    local function getFakeShopApparel(hashName, wantProp)
        local file, index = ShopApparel.FindApparel(hashName)
        if not file and loadOtherModels() then
            file, index = ShopApparel.FindApparel(hashName)
        end

        if not file or file.dlc ~= '' then
            return nil
        end

        local _, slot, isProp, drawable, texture, _, label, cost = file.reader.ApparelAt(index)
        if isProp ~= wantProp then
            return nil
        end

        return {
            drawable = drawable,
            texture = texture,
            cost = cost,
            componentType = slot,
            gxt = label
        }
    end

    function GTA5.GetFakeShopPedComponent(hashName)
        return getFakeShopApparel(hashName, false)
    end

    function GTA5.GetFakeShopPedProp(hashName)
        return getFakeShopApparel(hashName, true)
    end

    local function getFakeHashName(ped, slot, isProp, drawableId, textureId)
        local model = Spak.I32(GetEntityModel(ped))
        if not ShopApparel.LoadModel(model) then
            return 0
        end

        return ShopApparel.FindHashForVariation(model, '', slot, isProp, drawableId, textureId) or 0
    end

    function GTA5.GetFakeHashNameForComponent(ped, componentId, drawableId, textureId)
        return getFakeHashName(ped, componentId, false, drawableId, textureId)
    end

    function GTA5.GetFakeHashNameForProp(ped, propId, drawableId, textureId)
        return getFakeHashName(ped, propId, true, drawableId, textureId)
    end

    local function getFakeHashNameForEnumValue(ped, slot, isProp, enumValue)
        local model = Spak.I32(GetEntityModel(ped))
        if not ShopApparel.LoadModel(model) then
            return 0
        end

        local hash = ShopApparel.FindFakeHashByEnum(model, slot, isProp, enumValue)
        return hash and Spak.U32(hash) or 0
    end

    function GTA5.GetFakeHashNameForComponentEnumValue(ped, componentId, enumValue)
        return getFakeHashNameForEnumValue(ped, componentId, false, enumValue)
    end

    function GTA5.GetFakeHashNameForPropEnumValue(ped, propId, enumValue)
        return getFakeHashNameForEnumValue(ped, propId, true, enumValue)
    end

    local function getHashNameForVariation(ped, slot, isProp, globalIndex, textureId)
        local model = Spak.I32(GetEntityModel(ped))
        if ShopApparel.LoadModel(model) then
            local dlcName, localIndex = getCollectionVariation(ped, slot, isProp, globalIndex)
            if dlcName and dlcName ~= '' then
                return ShopApparel.FindHashForVariation(model, dlcName, slot, isProp, localIndex, textureId)
            end
        end

        return nil
    end

    function GTA5.GetHashNameForComponent(ped, componentId, drawableId, textureId)
        return getHashNameForVariation(ped, componentId, false, drawableId, textureId)
            or GetHashNameForComponent(ped, componentId, drawableId, textureId)
    end

    function GTA5.GetHashNameForProp(ped, propId, drawableId, textureId)
        return getHashNameForVariation(ped, propId, true, drawableId, textureId)
            or GetHashNameForProp(ped, propId, drawableId, textureId)
    end

    function GTA5.DoesShopPedApparelHaveRestrictionTag(nameHash, tagHash, apparelType)
        local file, index = findApparel(nameHash)
        if file then
            local _, _, isProp, _, _, ext = file.reader.ApparelAt(index)
            return isProp == (apparelType == rageE.ShopPedApparel.PROP) and file.reader.HasTag(ext, tagHash)
        end

        return DoesShopPedApparelHaveRestrictionTag(nameHash, tagHash, apparelType)
    end

    local function getRefCount(hash, wantProp, list)
        local file, index = findApparel(hash)
        if not file then
            return nil
        end

        local _, _, isProp, _, _, ext = file.reader.ApparelAt(index)
        if isProp ~= wantProp then
            return 0
        end

        return file.reader.RefCount(ext, list)
    end

    local function getRef(hash, wantProp, list, refIndex)
        local file, index = findApparel(hash)
        if not file then
            return nil
        end

        local _, _, isProp, _, _, ext = file.reader.ApparelAt(index)
        if isProp == wantProp then
            local refHash, refEnum, refSlot = file.reader.RefAt(ext, list, refIndex)
            if refHash then
                return refHash, refEnum, refSlot
            end
        end

        return 0, 0, 0
    end

    function GTA5.GetShopPedApparelForcedComponentCount(componentHash)
        return getRefCount(componentHash, false, SHOP_FORCED) or GetShopPedApparelForcedComponentCount(componentHash)
    end

    function GTA5.GetShopPedApparelForcedPropCount(componentHash)
        return getRefCount(componentHash, true, SHOP_FORCED) or GetShopPedApparelForcedPropCount(componentHash)
    end

    function GTA5.GetShopPedApparelVariantComponentCount(componentHash)
        return getRefCount(componentHash, false, SHOP_VARIANTS) or GetShopPedApparelVariantComponentCount(componentHash)
    end

    function GTA5.GetShopPedApparelVariantPropCount(componentHash)
        return getRefCount(componentHash, true, SHOP_VARIANTS) or GetShopPedApparelVariantPropCount(componentHash)
    end

    function GTA5.GetForcedComponent(componentHash, forcedComponentIndex)
        local nameHash, enumValue, componentType = getRef(componentHash, false, SHOP_FORCED, forcedComponentIndex)
        if nameHash then
            return nameHash, enumValue, componentType
        end

        return GetForcedComponent(componentHash, forcedComponentIndex)
    end

    function GTA5.GetForcedProp(componentHash, forcedPropIndex)
        local nameHash, enumValue, anchorPoint = getRef(componentHash, true, SHOP_FORCED, forcedPropIndex)
        if nameHash then
            return nameHash, enumValue, anchorPoint
        end

        return GetForcedProp(componentHash, forcedPropIndex)
    end

    function GTA5.GetVariantComponent(componentHash, variantComponentIndex)
        local nameHash, enumValue, componentType = getRef(componentHash, false, SHOP_VARIANTS, variantComponentIndex)
        if nameHash then
            return nameHash, enumValue, componentType
        end

        return GetVariantComponent(componentHash, variantComponentIndex)
    end

    function GTA5.GetVariantProp(componentHash, variantPropIndex)
        local nameHash, enumValue, anchorPoint = getRef(componentHash, true, SHOP_VARIANTS, variantPropIndex)
        if nameHash then
            return nameHash, enumValue, anchorPoint
        end

        return GetVariantProp(componentHash, variantPropIndex)
    end
end

do
    function GTA5.GetPedHeadBlendData(ped)
        local view = Structs.New("PedHeadBlendData")
        local success = Citizen.InvokeNative(0x2746BD9D88C5C5D0, ped, view:Buffer(), Citizen.ReturnResultAnyway())
        return success, success and view:Parse() or { }
    end

    function GTA5.GetDlcWeaponData(dlcWeaponIndex)
        local view = Structs.New("ShopWeaponData")
        local success = Citizen.InvokeNative(0x79923CD21BECE14E, dlcWeaponIndex, view:Buffer(), Citizen.ReturnResultAnyway())
        return success, success and view:Parse() or { }
    end

    function GTA5.GetDlcWeaponDataSp(dlcWeaponIndex)
        local view = Structs.New("ShopWeaponData")
        local success = Citizen.InvokeNative(0x4160B65AE085B5A9, dlcWeaponIndex, view:Buffer(), Citizen.ReturnResultAnyway())
        return success, success and view:Parse() or { }
    end

    function GTA5.GetDlcWeaponComponentData(dlcWeaponIndex, dlcWeapCompIndex)
        local view = Structs.New("ShopWeaponComponentData")
        local success = Citizen.InvokeNative(0x6CF598A2957C2BF8, dlcWeaponIndex, dlcWeapCompIndex, view:Buffer(), Citizen.ReturnResultAnyway())
        return success, success and view:Parse() or { }
    end

    function GTA5.GetDlcWeaponComponentDataSp(dlcWeaponIndex, dlcWeapCompIndex)
        local view = Structs.New("ShopWeaponComponentData")
        local success = Citizen.InvokeNative(0xAD2A7A6DFF55841B, dlcWeaponIndex, dlcWeapCompIndex, view:Buffer(), Citizen.ReturnResultAnyway())
        return success, success and view:Parse() or { }
    end

    function GTA5.GetTattooShopDlcItemData(pedDecorationFaction, decorationIndex)
        local view = Structs.New("TattooShopItem")
        local success = Citizen.InvokeNative(0xFF56381874F82086, pedDecorationFaction, decorationIndex, view:Buffer(), Citizen.ReturnResultAnyway())
        return success, success and view:Parse() or { }
    end

    function GTA5.GetPedsFreemodeParents(mergeParents)
        local maleParents, femaleParents = { }, { }

        local firstMaleIndex, numMale = GetPedHeadBlendFirstIndex(0), GetPedHeadBlendNumHeads(0)
        for i = 0, numMale - 1 do
            maleParents[#maleParents + 1] = { id = firstMaleIndex + i, gxtName = ("Male_%u"):format(i) }
        end

        local firstFemaleIndex, numFemale = GetPedHeadBlendFirstIndex(1), GetPedHeadBlendNumHeads(1)
        for i = 0, numFemale - 1 do
            femaleParents[#femaleParents + 1] = { id = firstFemaleIndex + i, gxtName = ("Female_%u"):format(i) }
        end

        local firstMaleDLCIndex, numMaleDLC = GetPedHeadBlendFirstIndex(2), GetPedHeadBlendNumHeads(2)
        for i = 0, numMaleDLC - 1 do
            maleParents[#maleParents + 1] = { id = firstMaleDLCIndex + i, gxtName = ("Special_Male_%u"):format(i) }
        end

        local firstFemaleDLCIndex, numFemaleDLC = GetPedHeadBlendFirstIndex(3), GetPedHeadBlendNumHeads(3)
        for i = 0, numFemaleDLC - 1 do
            femaleParents[#femaleParents + 1] = { id = firstFemaleDLCIndex + i, gxtName = ("Special_Female_%u"):format(i) }
        end

        if mergeParents then
            for i = 1, #femaleParents do
                maleParents[#maleParents + 1] = femaleParents[i]
            end

            femaleParents = maleParents
        end

        return maleParents, femaleParents
    end

    function GTA5.GetDlcDrawTag(nameHash)
        if nameHash == 0 then
            return -1
        end

        for i = 0, 15 do
            if GTA5.DoesShopPedApparelHaveRestrictionTag(nameHash, GetHashKey(('DRAW_%u'):format(i)), rageE.ShopPedApparel.COMPONENT) then
                return i
            end
        end

        return -1
    end

    local BASE_JBIBS_TORSO_IDS_M = {
        [0] = 0,
        [1] = 0,
        [2] = 2,
        [3] = 1,
        [4] = 1,
        [5] = 5,
        [6] = 12,
        [7] = 1,
        [8] = 8,
        [9] = 0,
        [10] = 1,
        [11] = 11,
        [12] = 12,
        [13] = 11,
        [14] = 14,
        [15] = 15
    }

    local BASE_JBIBS_TORSO_IDS_F = {
        [0] = 0,
        [1] = 5,
        [2] = 2,
        [3] = 3,
        [4] = 4,
        [5] = 4,
        [6] = 5,
        [7] = 6,
        [8] = 5,
        [9] = 9,
        [10] = 7,
        [11] = 11,
        [12] = 12,
        [13] = 4,
        [14] = 14,
        [15] = 15
    }

    function GTA5.GetProperTorso(ped, drawable, texture)
        local model = GetEntityModel(ped)

        if model ~= `mp_m_freemode_01` and model ~= `mp_f_freemode_01` then
            return -1, -1
        end

        if drawable <= 15 then
            local baseJbibTorsoId = model == `mp_m_freemode_01` and BASE_JBIBS_TORSO_IDS_M[drawable] or BASE_JBIBS_TORSO_IDS_F[drawable]
            return baseJbibTorsoId, 0
        end

        local topHash = GTA5.GetHashNameForComponent(ped, rageE.PedComponent.Torso2, drawable, texture)

        if model == `mp_m_freemode_01` then
            if GTA5.DoesShopPedApparelHaveRestrictionTag(topHash, `TUX_JACKET`, rageE.ShopPedApparel.COMPONENT) then
                return 12, 0
            end
        end

        for i = 0, (GTA5.GetShopPedApparelForcedComponentCount(topHash) - 1), 1 do
            local fcNameHash, fcEnumValue, fcType = GTA5.GetForcedComponent(topHash, i)

            if fcType == rageE.PedComponent.Torso then
                if fcNameHash == 0 or fcNameHash == `0` then
                    local hashName = GTA5.GetFakeHashNameForComponentEnumValue(ped, fcType, fcEnumValue)
                    if hashName ~= 0 then
                        local gtaFakeShopComponent = GTA5.GetFakeShopPedComponent(hashName)
                        return gtaFakeShopComponent.drawable, gtaFakeShopComponent.texture
                    else
                        return fcEnumValue, 0
                    end
                else
                    local gtaShopComponent = GTA5.GetShopPedComponent(fcNameHash)
                    return gtaShopComponent.drawable, gtaShopComponent.texture
                end
            end
        end

        return -1, -1
    end

    local STOCK_MALE_HAIR_START <const> = {
        [""] = 0, Male_freemode_beach = 16, Male_freemode_business = 18, Male_freemode_hipster = 20, Male_freemode_independence = 22,
        Male_Heist = 23, mp_m_lowrider_01 = 24, mp_m_lowrider_02 = 28, mp_m_bikerdlc_01 = 31, mp_m_gunrunning_hair_01 = 37, mp_m_vinewood = 74
    }

    local function getStockMaleHairName(drawableId)
        if drawableId <= 22 then
            return GetLabelText(('CC_M_HS_%u'):format(drawableId))
        elseif drawableId == 23 then
            return 'NULL'
        elseif drawableId <= 27 then
            return GetLabelText(('CLO_S1M_H_%u_0'):format(drawableId - 24))
        elseif drawableId <= 30 then
            return GetLabelText(('CLO_S2M_H_%u_0'):format(drawableId - 28))
        elseif drawableId <= 36 then
            return GetLabelText(('CLO_BIM_H_%u_0'):format(drawableId - 31))
        elseif drawableId <= 58 then
            return getStockMaleHairName(drawableId - (58 - 22))
        elseif drawableId <= 71 then
            return getStockMaleHairName(drawableId - (71 - 36))
        elseif drawableId <= 73 then
            return GetLabelText(('CLO_GRM_H_%u_0'):format(drawableId - 72))
        elseif drawableId == 74 then
            return GetLabelText(('CLO_VWM_H_%u_0'):format(drawableId - 74))
        end

        return 'NULL'
    end

    function GTA5.GetComponentVariationName(model, componentId, drawableId, ped)
        if model == `mp_m_freemode_01` and componentId == rageE.PedComponent.Hair then
            ped = ped or PlayerPedId()

            if GetEntityModel(ped) == model then
                local start <const> = STOCK_MALE_HAIR_START[GetPedCollectionNameFromDrawable(ped, componentId, drawableId)]
                if not start then
                    return 'NULL'
                end

                drawableId = start + GetPedCollectionLocalIndexFromDrawable(ped, componentId, drawableId)
            end

            return getStockMaleHairName(drawableId)
        end

        return 'NULL'
    end
end
