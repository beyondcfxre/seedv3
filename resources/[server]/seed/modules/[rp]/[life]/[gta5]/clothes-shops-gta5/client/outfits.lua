--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')

local items = Modules.Get('items')

local screenshot = Modules.Get('screenshot')

local eco = Modules.Get('economy')

m.outfitsInBasket = {
}

m.outfitPreviewedInBasket = nil

local outfitPreviewedCategories = {}

local lastSortMethod = m.SORT_METHODS.POPULARITY
local lastSortDirection = m.SORT_DIRECTION.DESC
local lastLabel = ""
local GREEN_SCREEN_WIDTH_AND_HEIGHT = 600

m.personalOutfits = {}
m.personalOutfitsById = {}

local function keepOnlyOutfitsComponents()
    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = playerInventory.items

    for i = 1, #invItems do
        local invItem = invItems[i]
        local itemName = invItem.name
        if itemName == "bag" then
            CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, 0, 0)
        elseif invItem.extra?.e and not m.AllowedItemsForOutfit[itemName] and not items.EQUIPPABLE[itemName] and itemName ~= "bag" then
            local clothItemData = items.ClothItems[itemName]
            if not clothItemData then
                return false
            end

            if clothItemData.componentId then
                CPlayer.SetPedComponentVariation(clothItemData.componentId, 0, 0, false)
            else
                CPlayer.SetPedPropIndex(clothItemData.propId, -1, -1, false)
            end

            :: continue ::
        end
    end

    return true
end

function m.UnpreviewOutfit(outfitId, fromBasket)
    local outfit = m.outfitsById[outfitId] or m.outfitsInBasket[outfitId] or m.personalOutfitsById[outfitId]
    if not outfit then
        IO.Debug("No outfit found for id: ", outfitId)
        return false
    end

    local touched = {}

    for i = 1, #outfit.content do
        local component = outfit.content[i]
        touched[component.categoryId] = true

        for j = 1, #(component.oc or {}) do
            touched[component.oc[j].categoryId] = true
        end
    end

    for uniqueCategoryId in pairs(outfitPreviewedCategories) do
        touched[uniqueCategoryId] = true
    end

    local armsCategoryId = m.GetUniqueCIdFromCategoryId(rageE.PedComponent.Torso, false)

    for uniqueCategoryId in pairs(touched) do
        if uniqueCategoryId ~= armsCategoryId then
            m.UnpreviewClothe(uniqueCategoryId, fromBasket)
        end
    end

    if touched[armsCategoryId] then
        m.UnpreviewClothe(armsCategoryId, fromBasket)
    end

    outfitPreviewedCategories = {}

    if fromBasket then
        m.outfitPreviewedInBasket = nil
    end

    return true
end

function m.PreviewOutfit(outfitId, fromBasket)
    local outfit = m.outfitsById[outfitId] or m.outfitsInBasket[outfitId] or m.personalOutfitsById[outfitId]
    if not outfit then
        IO.Debug("No outfit found for id: ", outfitId)
        return false
    end

    if CPlayer.GetModel() ~= outfit.p then
        IO.Debug("Outfit model doesn't match player model")
        return false
    end

    local oldPreviewedCategories = outfitPreviewedCategories
    outfitPreviewedCategories = {}

    local heldItems = {}

    for i = 1, #outfit.content do
        local component = outfit.content[i]
        local categoryUtils = m.categoriesUtils[component.categoryId]

        outfitPreviewedCategories[component.categoryId] = true

        if categoryUtils and m.OutfitItemByComponent[categoryUtils.componentId] then
            heldItems[m.OutfitItemByComponent[categoryUtils.componentId]] = true
        end
    end

    local pedModel = CPlayer.GetModel()
    local bareComponents = {}

    for _, itemName in pairs(m.OutfitItemByComponent) do
        if not heldItems[itemName] and itemName ~= 'gloves' then
            for _, bare in ipairs(items.GetUnequippedPedClothItemComponents(pedModel, itemName) or {}) do
                bareComponents[#bareComponents + 1] = bare
                outfitPreviewedCategories[m.GetUniqueCIdFromCategoryId(bare[1], false)] = true
            end
        end
    end

    outfitPreviewedCategories[m.GetUniqueCIdFromCategoryId(rageE.PedComponent.Torso, false)] = true

    for uniqueCategoryId in pairs(oldPreviewedCategories) do
        if not outfitPreviewedCategories[uniqueCategoryId] then
            m.UnpreviewClothe(uniqueCategoryId, fromBasket)
        end
    end

    for i = 1, #bareComponents do
        CPlayer.SetPedComponentVariation(bareComponents[i][1], bareComponents[i][2], bareComponents[i][3], nil, true)
    end

    local gloves = nil

    for i = 1, #outfit.content do
        local component = outfit.content[i]
        local categoryUtils = m.categoriesUtils[component.categoryId]

        if categoryUtils and categoryUtils.componentId == rageE.PedComponent.Torso then
            gloves = component
        else
            if not m.PreviewClothe(component.categoryId, component.d, component.h, fromBasket) then
                m.RestoreOwnedClothe(component.categoryId)
            end

            if component.oc then
                for j = 1, #component.oc do
                    local oc = component.oc[j]
                    m.PreviewClothe(oc.categoryId, oc.d, oc.h, fromBasket)
                end
            end
        end
    end

    if gloves then
        m.PreviewClothe(gloves.categoryId, gloves.d, gloves.h, fromBasket)
    else
        items.TryRefreshClothGloves(nil)
    end

    if fromBasket then
        m.outfitPreviewedInBasket = outfit
    end

    return true
end

local function formatOutfit(outfit, characterIdentifier)
    local formattedComponents = {}
    local formattedOcs = {}
    local stringSplit = Utils.String.Split

    for clotheTypeIdHashType, hash in pairs(outfit.components) do
        local clotheInfos <const> = stringSplit(clotheTypeIdHashType, ':')

        if not clotheInfos[2] then
            goto continue
        end

        local found, componentId, isProp, isFake = m.GetClotheInfo(hash)
        if not found then
            IO.Debug("No tex found in getOutfits for hash: ", hash)
            goto continue
        end

        local clotheType <const> = clotheInfos[1]

        if clotheType == 'c' and not (componentId and m.ClothesCategories.Components[componentId]) and m.ClothesCategories.Components[tonumber(clotheInfos[2])] then
            componentId = tonumber(clotheInfos[2])
        end

        if not componentId then
            goto continue
        end

        local uniqueCategoryId = m.GetUniqueCIdFromCategoryId(componentId, clotheType == 'p')

        local formattedData = {
            categoryId = uniqueCategoryId,
            d = m.GetClotheVariation(hash, isProp, isFake) or 0,
            h = hash
        }

        if componentId == rageE.PedComponent.Undershirt or componentId == rageE.PedComponent.Decal then
            formattedOcs[#formattedOcs + 1] = formattedData
        else
            formattedComponents[#formattedComponents + 1] = formattedData
        end

        :: continue ::
    end

    if #formattedOcs > 0 then
        for j = 1, #formattedComponents do
            local formattedComponent = formattedComponents[j]
            local uniqueCategoryId = formattedComponent.categoryId
            local categoryUtils = m.categoriesUtils[uniqueCategoryId]

            if categoryUtils and categoryUtils.componentId == rageE.PedComponent.Torso2 then
                formattedComponent.oc = formattedOcs
                break
            end
        end
    end

    return {
        id = outfit.id,
        label = outfit.label,
        creatorName = outfit.creatorName,
        url = outfit.url,
        price = eco.SA(outfit.price, eco.AT.MIXED),
        popularity = outfit.popularity,
        p = outfit.components.p,
        content = formattedComponents,
        canRemove = (characterIdentifier == outfit.creatorDbId) or CPlayer.HasPermission('remove_outfit') or (m.currentJobWardrobe and m.currentJobWardrobe.canManage and outfit.societyId == m.currentJobWardrobe.id) or false,
        societyId = outfit.societyId,
        minGradeId = outfit.minGradeId,
        minGradeLabel = outfit.minGradeLabel,
        locked = outfit.locked,
        personal = outfit.personal,
        pieces = outfit.pieces,
        stocked = outfit.stocked,
        worn = outfit.worn,
        shared = outfit.shared,
        sharedPopularity = outfit.sharedPopularity
    }
end

function m.FormatOutfitsForNui(outfits, refresh)
    if refresh then
        m.outfits = {}
        m.outfitsById = {}
    end

    local characterIdentifier = CPlayer.Get("GM").character.identifier
    local newFormattedOutfits = {}
    local allFormattedOutfits = m.outfits
    local formattedOutfitsById = m.outfitsById

    for i = 1, #outfits do
        local formattedOutfit = formatOutfit(outfits[i], characterIdentifier)

        newFormattedOutfits[#newFormattedOutfits + 1] = formattedOutfit
        allFormattedOutfits[#allFormattedOutfits + 1] = formattedOutfit
        formattedOutfitsById[formattedOutfit.id] = formattedOutfit
    end

    return newFormattedOutfits, allFormattedOutfits, formattedOutfitsById
end

local function ask(name, ...)
    local p = promise.new()
    m:TriggerServerCallback(name, function(data)
        p:resolve(data or {})
    end, ...)

    return Citizen.Await(p)
end

local function findDeadPieces(outfit)
    local dead = {}

    for key, hash in pairs(outfit.components) do
        local componentId = type(key) == 'string' and tonumber(key:match('^c:(%d+):')) or nil

        if componentId and m.OutfitItemByComponent[componentId] and not (outfit.dead and outfit.dead[tostring(componentId)]) and not (m.GetClotheInfo(hash)) then
            dead[componentId] = true
        end
    end

    local ids = {}

    for componentId in pairs(dead) do
        ids[#ids + 1] = componentId
    end

    return ids
end

function m.SetPersonalOutfits(outfits)
    if m.catalogReady and coroutine.isyieldable() then
        local ctx = m.GetWardrobeContext()
        local reported = false

        for i = 1, #outfits do
            local ids = findDeadPieces(outfits[i])

            if #ids > 0 then
                IO.Warn(('clothes-shops-gta5: outfit "%s" holds garments unknown to the game (components %s)'):format(outfits[i].label, table.concat(ids, ', ')))
                reported = ask("wardrobe:markDead", ctx, outfits[i].id, ids).err == nil or reported
            end
        end

        if reported then
            local data = ask("wardrobe:list", ctx)

            if not data.err and data.outfits then
                outfits = data.outfits
            end
        end
    end

    local characterIdentifier = CPlayer.Get("GM").character.identifier
    local formatted, byId = {}, {}

    for i = 1, #outfits do
        local formattedOutfit = formatOutfit(outfits[i], characterIdentifier)

        formatted[#formatted + 1] = formattedOutfit
        byId[formattedOutfit.id] = formattedOutfit
    end

    m.personalOutfits, m.personalOutfitsById = formatted, byId

    return formatted
end

function m.UpdateLastOutfitsFetchOptions(sortMethod, sortDirection, label)
    lastSortMethod = sortMethod
    lastSortDirection = sortDirection
    lastLabel = label or ""
end

function m.GetOutfits(pageIndex, sortMethod, sortDirection, forcedComponentsId, blockedComponentsId, label, jobId)
    local shouldRefresh = false
    if lastSortMethod ~= sortMethod or lastSortDirection ~= sortDirection or lastLabel ~= label then
        shouldRefresh = true
    end

    m.UpdateLastOutfitsFetchOptions(sortMethod, sortDirection, label)

    local p = promise.new()
    m:TriggerServerCallback("getOutfits", function(data)
        if data.err then
            IO.Debug("Error while fetching outfits: ", data.err)
            p:resolve(data)
            return
        end

        local newFormattedOutfits, allFormattedOutfits, formattedOutfitsById = m.FormatOutfitsForNui(data.outfits, shouldRefresh)
        p:resolve({
            newFormattedOutfits = newFormattedOutfits,
            allFormattedOutfits = allFormattedOutfits,
            formattedOutfitsById = formattedOutfitsById
        })
    end, pageIndex, sortMethod, sortDirection, forcedComponentsId, blockedComponentsId, label, jobId)

    local result = Citizen.Await(p)
    if result.err then
        return result, nil, nil
    end

    return result.newFormattedOutfits, result.allFormattedOutfits, result.formattedOutfitsById
end

function m.GetWardrobeContext()
    if m.currentJobWardrobe then
        return { kind = 'job', jobId = m.currentJobWardrobe.id }
    end

    if m.currentHome then
        return { kind = 'home' }
    end

    return { kind = 'shop' }
end

local function errorKey(code)
    return m.PayErrorsMessage[code] or m.PayErrorsMessage[m.PAY_ERRORS.UNKNOWN]
end

function m.CanRegisterOutfit()
    local data = ask("wardrobe:checkRegister", m.GetWardrobeContext())

    if data.err then
        return { success = false, errorMsg = errorKey(data.err) }
    end

    return { success = true }
end

function m.RegisterOutfit(label)
    m.UnpreviewAllClothesInBasket()

    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = playerInventory.items

    local piecesWorn = 0
    for i = 1, #invItems do
        local invItem = invItems[i]

        if invItem.name == 'outfit' and invItem.extra?.e then
            return {
                success = false,
                errorMsg = 'outfit_forbidden'
            }
        end

        if invItem.extra?.e and m.AllowedItemsForOutfit[invItem.name] and invItem.name ~= "bag" then
            piecesWorn += 1
        end
    end

    if piecesWorn < 2 then
        IO.Debug("Not enougth items to register")
        return {
            success = false,
            errorMsg = "outfit_single_cloth"
        }
    end

    local skinsIds = CPlayer.GetPartialSkinIdsFromType('prop')
    skinsIds[#skinsIds + 1] = 'mask'
    skinsIds[#skinsIds + 1] = 'bag'

    local skinSave = CPlayer.GetPartialSkin(skinsIds)
    if not keepOnlyOutfitsComponents() then
        CPlayer.ApplyPartialSkin(skinSave)
        return {
            success = false,
            errorMsg = 'outfit_forbidden'
        }
    end

    local ctx = m.GetWardrobeContext()
    local playerPed = CPlayer().Ped
    local wasPlayerFrozen = IsEntityPositionFrozen(playerPed)
    local clonePed = GAME.SpawnPed(GetEntityModel(playerPed), vec3(0.0, 0.0, 0.0), 0.0, false, true)
    FreezeEntityPosition(clonePed, true)

    FreezeEntityPosition(playerPed, true)

    ClonePedToTarget(playerPed, clonePed)
    local p = promise.new()

    m:TriggerServerCallback("tryGreenScreenShot", function(allowed)
        local url = allowed and screenshot.CaptureGreenScreenPed(clonePed, GREEN_SCREEN_WIDTH_AND_HEIGHT) or nil
        GAME.DeleteEntity(clonePed)

        p:resolve(url)
    end, ctx)

    local outfitUrl = Citizen.Await(p)
    FreezeEntityPosition(playerPed, wasPlayerFrozen)
    CPlayer.ApplyPartialSkin(skinSave)

    if not outfitUrl then
        IO.Warn("clothes-shops-gta5: the outfit photo could not be uploaded, saved without it")
    end

    local data = ask("wardrobe:register", ctx, label, outfitUrl or '')

    if data.err then
        IO.Debug("Error while regitering outfit: ", errorKey(data.err))
        return {
            success = false,
            errorMsg = errorKey(data.err),
            errorMsgParam = data.errorParam
        }
    end

    if not data.outfit then
        IO.Debug("No outfit found in wardrobe:register")
        return {
            success = false,
            errorMsg = "generic_error"
        }
    end

    IO.Debug("Outfit registered")

    return {
        success = true,
        outfit = data.outfit
    }
end

function m.RefreshPersonalOutfits()
    local data = ask("wardrobe:list", m.GetWardrobeContext())

    if data.err then
        return { errorMsg = errorKey(data.err) }
    end

    return m.SetPersonalOutfits(data.outfits or {})
end

function m.PrepareWearOutfit(outfitId)
    local data = ask("wardrobe:prepareWear", m.GetWardrobeContext(), outfitId)

    if data.err then
        return { errorMsg = errorKey(data.err) }
    end

    return data
end

function m.WearOutfit(outfitId, deposit, paymentMethod, selectedBankId)
    local ctx = m.GetWardrobeContext()

    m.UnpreviewAllClothesInBasket()

    local data = ask("wardrobe:wear", ctx, outfitId, { deposit = deposit == true, paymentMethod = paymentMethod, selectedBankId = selectedBankId })

    if data.err then
        return { success = false, errorMsg = errorKey(data.err) }
    end

    if #(data.off or {}) > 0 and not items.UnequipClothItems(data.off) then
        return { success = false, errorMsg = "generic_error" }
    end

    if #(data.items or {}) > 0 and not items.EquipClothItems(data.items) then
        return { success = false, errorMsg = "generic_error" }
    end

    m.RefreshOwnedSkin()
    ask("wardrobe:worn", ctx, outfitId)

    return { success = true }
end

function m.ManagePersonalOutfit(action, outfitId, ...)
    local data = ask("wardrobe:" .. action, m.GetWardrobeContext(), outfitId, ...)

    if data.err then
        return { success = false, errorMsg = errorKey(data.err), errorMsgParam = data.errorParam }
    end

    return { success = true, outfit = data.outfit }
end

function m.RemoveOutfit(outfitId)
    local outfit = m.outfitsById[outfitId]
    if not outfit then
        IO.Debug("No outfit found for id: ", outfitId)
        return {
            success = false,
            errorMsg = m.PayErrorsMessage[m.PAY_ERRORS.UNKNOWN]
        }
    end

    if not outfit.canRemove then
        return {
            success = false,
            errorMsg = m.PayErrorsMessage[m.PAY_ERRORS.NO_PERMISSION]
        }
    end

    local p = promise.new()
    m:TriggerServerCallback("removeOutfit", function(err)
        if err then
            IO.Debug("Error while removing outfit: ", err)
            p:resolve(err)
            return
        end

        p:resolve(nil)
    end, outfitId)

    local err = Citizen.Await(p)
    if err then
        return {
            success = false,
            errorMsg = m.PayErrorsMessage[err]
        }
    end

    m.outfitsById[outfitId] = nil
    for i = 1, #m.outfits do
        if m.outfits[i].id == outfitId then
            table.remove(m.outfits, i)
            break
        end
    end

    return {
        success = true
    }
end
