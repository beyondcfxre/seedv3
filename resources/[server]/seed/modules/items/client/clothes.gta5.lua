--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local inventoryMod = Modules.Get('inventory')

local audio = Modules.Get('audio')

local ui = Modules.Get('ui')

local pedMod = Modules.Get('ped')

local jobsbuilder = Modules.Get('jobsbuilder')

local function isPolice()
    local policeSchema = jobsbuilder.SchemaManager:Get('police')
    if not policeSchema then
        return false
    end

    local currentJobs = jobsbuilder.GetCurrentJobs()
    for i = 1, #currentJobs do
        if policeSchema:IsJobActive(currentJobs[i]) then
            return true
        end
    end

    return false
end

local clothesItemsLocked = {}

local componentAnimations = {
    ['mask'] = {
        on = { dict = 'mp_masks@standard_car@ds@', anim = 'put_on_mask', duration = 600 },
        off = { dict = 'missheist_agency2ahelmet', anim = 'take_off_helmet_stand', duration = 800 }
    },
    ['bottom'] = {
        on = { dict = 're@construction', anim = 'out_of_breath', duration = 1500 },
        off = { dict = 're@construction', anim = 'out_of_breath', duration = 1500 }
    },
    ['bag'] = {
        on = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 },
        off = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 }
    },
    ['shoes'] = {
        on = { dict = 'random@domestic', anim = 'pickup_low', duration = 1000 },
        off = { dict = 'random@domestic', anim = 'pickup_low', duration = 1000 }
    },
    ['accessory'] = {
        on = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 },
        off = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 }
    },
    ['kevlar'] = {
        on = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 },
        off = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 }
    },
    ['gadget_parachute'] = {
        on = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 },
        off = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 }
    },
    ['top'] = {
        on = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 },
        off = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 }
    },

    ['hat'] = {
        on = { dict = 'missheistdockssetup1hardhat@', anim = 'put_on_hat', duration = 1000 },
        off = { dict = 'missheist_agency2ahelmet', anim = 'take_off_helmet_stand', duration = 500 },
    },
    ['glasses'] = {
        on = { dict = 'clothingspecs', anim = 'try_glasses_positive_a', duration = 1000 },
        off = { dict = 'clothingspecs', anim = 'try_glasses_positive_a', duration = 1000 }
    },
    ['ears'] = {
        on = { dict = 'mini@ears_defenders', anim = 'takeoff_earsdefenders_idle', duration = 300 },
        off = { dict = 'mini@ears_defenders', anim = 'takeoff_earsdefenders_idle', duration = 300 }
    },
    ['left_wrist'] = {
        on = { dict = 'amb@code_human_wander_idles@male@idle_a', anim = 'idle_a_wristwatch', duration = 1000 },
        off = { dict = 'amb@code_human_wander_idles@male@idle_a', anim = 'idle_a_wristwatch', duration = 1000 },
    },

    ['outfit'] = {
        on = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 },
        off = { dict = 'clothingtie', anim = 'try_tie_neutral_a', duration = 2000 }
    }
}

local changingClothItem = nil

local UNWEAR_SLOT_MS <const> = 15000
local unwearSlots = {}

function m.SetUnwearSlot(itemName, uniqueId, slot)
    unwearSlots[itemName .. ':' .. tostring(uniqueId)] = { slot = slot, untilAt = GetGameTimer() + UNWEAR_SLOT_MS }
end

local function takeUnwearSlot(invItem)
    local key = invItem.name .. ':' .. tostring(invItem.uniqueId)
    local hint = unwearSlots[key]
    unwearSlots[key] = nil

    return hint and GetGameTimer() <= hint.untilAt and hint.slot or nil
end

local ANIM_START_TIMEOUT_MS <const> = 1000

local function startComponentAnim(invItem, isOnAnim, stillHasItemCb)
    if changingClothItem then
        if changingClothItem.name ~= invItem.name or changingClothItem.uniqueId ~= invItem.uniqueId then
            inventoryMod.SendUiMessage('itemActionRefused', { itemName = invItem.name, itemUniqueId = invItem.uniqueId })
        end

        return
    end

    local componentAnim = componentAnimations[invItem.name]
    if not componentAnim then
        if stillHasItemCb then
            stillHasItemCb()
        end

        return
    end

    local animToPlay = isOnAnim and componentAnim.on or componentAnim.off
    if not animToPlay then
        if stillHasItemCb then
            stillHasItemCb()
        end

        return
    end

    changingClothItem = invItem

    local freeAnimDict = GAME.RequestAnimDict(animToPlay.dict)

    local playerPed = CPlayer().Ped
    TaskPlayAnim(playerPed, animToPlay.dict, animToPlay.anim, 8.0, -8.0, -1, 48)
    freeAnimDict()

    local animStartDeadline = GetGameTimer() + ANIM_START_TIMEOUT_MS
    while not IsEntityPlayingAnim(playerPed, animToPlay.dict, animToPlay.anim, 3) and GetGameTimer() < animStartDeadline do
        IO.Debug('Waiting for anim to start')
        Wait(0)
    end

    if not animToPlay.duration then
        while IsEntityPlayingAnim(playerPed, animToPlay.dict, animToPlay.anim, 3) do
            IO.Debug('Waiting for anim to stop')
            Wait(100)
        end
    else
        inventoryMod.ShowProgressBar(animToPlay.duration, isOnAnim and i18n('items_clothes_equipping') or i18n('items_clothes_removing'), invItem.label, not isOnAnim)

        Wait(animToPlay.duration)
        StopAnimTask(playerPed, animToPlay.dict, animToPlay.anim, 1.0)
    end

    changingClothItem = nil

    if stillHasItemCb then
        local playerInventory = CPlayer.GetCharacterInventory()
        local invItems = playerInventory.items

        for i = 1, #invItems do
            local item = invItems[i]

            if item.name == invItem.name and item.uniqueId == invItem.uniqueId then
                stillHasItemCb()
                break
            end
        end
    end
end

local function tryEquipComponent(invItem, componentId, d, t, noApply)
    local componentsToSave = not noApply and {} or nil
    local extra = invItem.extra

    if invItem.name == 'gloves' then
        d, t = m.TryRefreshClothGloves(extra.h, noApply)
        if d ~= -1 and t ~= -1 then
            if not noApply then
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Torso, d, t }
            end

            return true, componentsToSave
        end

        return false, componentsToSave
    end

    if not d or not t then
        d, t = m.GetComponentDrawableAndTexture(extra.h, extra.fh)
        if not d or not t then
            if not noApply then
                GAME.Notification(i18n('items_clothes_cannot_wear'))
            end

            return false, componentsToSave
        end
    end

    if not noApply then
        CPlayer.SetPedComponentVariation(componentId, d, t, nil)
        componentsToSave[#componentsToSave + 1] = { componentId, d, t }

        if invItem.name == 'top' then
            local pedModel = CPlayer.GetModel()

            local unequippedPedComponents = m.UNEQUIPPED_COMPONENTS[pedModel]
            if not unequippedPedComponents then
                return false, {}
            end

            if extra.uh or extra.ufh then
                local ud, ut = m.GetComponentDrawableAndTexture(extra.uh, extra.ufh)
                CPlayer.SetPedComponentVariation(rageE.PedComponent.Undershirt, ud, ut, nil)
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Undershirt, ud, ut }
            else
                local unequippedUndershirtComponent = unequippedPedComponents[rageE.PedComponent.Undershirt]
                CPlayer.SetPedComponentVariation(rageE.PedComponent.Undershirt, unequippedUndershirtComponent[1], unequippedUndershirtComponent[2] or 0, nil)
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Undershirt, unequippedUndershirtComponent[1], unequippedUndershirtComponent[2] or 0 }
            end

            if extra.dh or extra.dfh then
                local dd, dt = m.GetComponentDrawableAndTexture(extra.dh, extra.dfh)
                CPlayer.SetPedComponentVariation(rageE.PedComponent.Decal, dd, dt, nil)
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Decal, dd, dt }
            else
                local unequippedDecalComponent = unequippedPedComponents[rageE.PedComponent.Decal]
                CPlayer.SetPedComponentVariation(rageE.PedComponent.Decal, unequippedDecalComponent[1], unequippedDecalComponent[2] or 0, nil)
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Decal, unequippedDecalComponent[1], unequippedDecalComponent[2] or 0 }
            end

            local torsoD, torsoT = m.TryRefreshClothGlovesFromItem()
            if torsoD ~= -1 and torsoT ~= -1 then
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Torso, torsoD, torsoT }
            end
        end
    else
        if invItem.name == 'top' then
            local pedModel = CPlayer.GetModel()

            local unequippedPedComponents = m.UNEQUIPPED_COMPONENTS[pedModel]
            if not unequippedPedComponents then
                return false, nil
            end
        end
    end

    return true, componentsToSave
end

local function getOutfitSubClothes(invItem)
    local stringSplit = Utils.String.Split
    local outfitSubClothesByItemName = {}

    for clotheTypeIdHashType, hash in pairs(invItem.extra) do
        local clotheInfos <const> = stringSplit(clotheTypeIdHashType, ':')

        if not clotheInfos[2] then
            goto continue
        end

        local clotheType <const> = clotheInfos[1]
        local componentId = tonumber(clotheInfos[2])
        local hashType = clotheInfos[3]

        local subClothItemName = clotheType == 'c' and m.ITEMS_BY_COMPONENTS[componentId] or m.ITEMS_BY_PROPS[componentId]
        local outfitSubCloth = outfitSubClothesByItemName[subClothItemName]

        if not outfitSubCloth then
            outfitSubCloth = {
                name = subClothItemName,
                extra = {}
            }

            outfitSubClothesByItemName[subClothItemName] = outfitSubCloth
        end

        outfitSubCloth.extra[hashType] = hash
        :: continue ::
    end

    return outfitSubClothesByItemName
end

local function previewComponentOnPed(ped, invItem, componentId)
    local d, t

    if invItem.name == 'gloves' then
        d, t = m.GetArmsFor(ped, {
            drawable = GetPedDrawableVariation(ped, rageE.PedComponent.Torso2),
            texture = GetPedTextureVariation(ped, rageE.PedComponent.Torso2),
        }, invItem.extra.h)
    else
        d, t = m.GetComponentDrawableAndTexture(invItem.extra.h, invItem.extra.fh)
    end

    if d == nil or t == nil then
        return
    end

    SetPedComponentVariation(ped, componentId, d, t, 0)

    if invItem.name ~= 'top' then
        return
    end

    local ud, ut = m.GetComponentDrawableAndTexture(invItem.extra.uh, invItem.extra.ufh)
    if ud ~= nil and ut ~= nil then
        SetPedComponentVariation(ped, rageE.PedComponent.Undershirt, ud, ut, 0)
    end

    local dd, dt = m.GetComponentDrawableAndTexture(invItem.extra.dh, invItem.extra.dfh)
    if dd ~= nil and dt ~= nil then
        SetPedComponentVariation(ped, rageE.PedComponent.Decal, dd, dt, 0)
    end

    local glovesItem = m.GetEquippedClothItem('gloves')
    local armsD, armsT = m.GetArmsFor(ped, { drawable = d, texture = t }, glovesItem and glovesItem.extra.h or nil)
    if not (armsD == -1 and armsT == -1) then
        SetPedComponentVariation(ped, rageE.PedComponent.Torso, armsD, armsT, 0)
    end
end

local function previewPropOnPed(ped, invItem, propId)
    local d, t = m.GetPropDrawableAndTexture(invItem.extra.h, invItem.extra.fh)
    if d ~= nil and t ~= nil then
        SetPedPropIndex(ped, propId, d, t, true)
    end
end

local function previewOutfitOnPed(ped, invItem)
    for _, subClothe in pairs(getOutfitSubClothes(invItem)) do
        local clothItemData = m.ClothItems[subClothe.name]
        if clothItemData then
            if clothItemData.prop then
                previewPropOnPed(ped, subClothe, clothItemData.propId)
            else
                previewComponentOnPed(ped, subClothe, clothItemData.componentId)
            end
        end
    end
end

local function updateOutfitComponents(invItem)
    local outfitSubClothesByItemName = getOutfitSubClothes(invItem)

    local equippedItemsMap = m.GetEquippedClothItems(true)
    local itemsToMarkAsUnequipped = {}
    local newEquippedSubItems = {}
    local componentsToSave = {}

    for subItemName, subInvItem in pairs(outfitSubClothesByItemName) do
        if subItemName == 'gloves' then
            goto continue
        end

        local clothItemData = m.ClothItems[subItemName]
        local success, subClothComponentsToSave = tryEquipComponent(subInvItem, clothItemData.componentId)
        if not success then
            goto continue
        end

        for i = 1, #subClothComponentsToSave do
            componentsToSave[#componentsToSave + 1] = subClothComponentsToSave[i]
        end

        newEquippedSubItems[#newEquippedSubItems + 1] = subInvItem

        local equippedItem = equippedItemsMap[subItemName]
        if equippedItem then
            itemsToMarkAsUnequipped[#itemsToMarkAsUnequipped + 1] = equippedItem
        end

        :: continue ::
    end

    if outfitSubClothesByItemName['gloves'] then
        local clothItemData = m.ClothItems['gloves']
        local success, subClothComponentsToSave = tryEquipComponent(outfitSubClothesByItemName['gloves'], clothItemData.componentId)

        if success then
            for i = 1, #subClothComponentsToSave do
                componentsToSave[#componentsToSave + 1] = subClothComponentsToSave[i]
            end

            newEquippedSubItems[#newEquippedSubItems + 1] = outfitSubClothesByItemName['gloves']
        end
    end

    if not next(newEquippedSubItems) then
        return false, {}, {}
    end

    local unequippedItems = {}

    for i = 1, #itemsToMarkAsUnequipped do
        local equippedItem = itemsToMarkAsUnequipped[i]
        m.MarkClothItemEquipped(equippedItem, false)
        unequippedItems[equippedItem.name] = true
    end

    return true, componentsToSave, unequippedItems
end

function m.RefreshClothesPadlocks()
    table.wipe(clothesItemsLocked)

    local outfitItem = m.GetEquippedClothItem("outfit")
    if outfitItem then
        for subItemName in pairs(getOutfitSubClothes(outfitItem)) do
            clothesItemsLocked[subItemName] = true
        end
    end

    inventoryMod.SendUiMessage("setClothesPadlocks", clothesItemsLocked)
end

function m.UnequipPedClothItem(pedModel, invItem, componentsToSave, outfitSubItemName)
    local itemName = outfitSubItemName or invItem.name
    local components = m.GetUnequippedPedClothItemComponents(pedModel, itemName)

    for i = 1, #components do
        local component = components[i]
        CPlayer.SetPedComponentVariation(component[1], component[2], component[3], nil)
    end

    if itemName == 'top' then
        local d, t = m.TryRefreshClothGlovesFromItem()
        IO.Debug('UnequipPedClothItem:1', d, t)

        if d ~= -1 and t ~= -1 then
            componentsToSave[outfitSubItemName or #componentsToSave + 1] = { rageE.PedComponent.Torso, d, t }
        end
    end
end

function m.MarkClothItemEquipped(clothItem, equipped)
    local personalInventory = CPlayer.GetCharacterInventory()

    clothItem:SetExtra('e', equipped)

    if equipped then
        local invItems = personalInventory.items

        for i = 1, #invItems do
            local invItem = invItems[i]

            if invItem.name == clothItem.name and invItem.uniqueId ~= clothItem.uniqueId and invItem.extra.e then
                invItem:SetExtra('e', nil)
            end
        end
    end

    if clothItem.name == "outfit" then
        m.RefreshClothesPadlocks()
    end
end

function m.GetEquippedClothItem(itemName)
    local personalInventory = CPlayer.GetCharacterInventory()
    local invItems = personalInventory.items

    for i = 1, #invItems do
        local invItem = invItems[i]
        if invItem.name == itemName and invItem.extra.e then
            return invItem
        end
    end

    return nil
end

function m.GetEquippedClothItems(map)
    local personalInventory = CPlayer.GetCharacterInventory()
    local invItems = personalInventory.items

    if map then
        local equippedItems = {}

        for i = 1, #invItems do
            local invItem = invItems[i]
            if invItem.category == 'clothes' and invItem.extra.e then
                equippedItems[invItem.name] = invItem
            end
        end

        return equippedItems
    end

    local equippedItems = {}

    for i = 1, #invItems do
        local invItem = invItems[i]
        if invItem.category == 'clothes' and invItem.extra.e then
            equippedItems[#equippedItems + 1] = invItem
        end
    end

    return equippedItems
end

function m.TryRefreshClothGlovesFromItem()
    local glovesItem = m.GetEquippedClothItem('gloves')
    if not glovesItem then
        return m.TryRefreshClothGloves(nil)
    end

    return m.TryRefreshClothGloves(glovesItem.extra.h)
end

function m.TryRefreshClothGlovesFromSkin()
    local torsoComponent = CPlayer.GetPedComponentVariation(rageE.PedComponent.Torso)
    if m.GetBaseHandNeighbourId(CPlayer.GetModel(), torsoComponent.drawable) then
        return m.TryRefreshClothGloves(nil)
    end

    local gloveHash = GAME.GetHashNameForComponent(CPlayer().Ped, rageE.PedComponent.Torso, torsoComponent.drawable, torsoComponent.texture)
    if gloveHash == 0 then
        return m.TryRefreshClothGloves(nil)
    end

    return m.TryRefreshClothGloves(gloveHash)
end

function m.GetArmsFor(ped, torso2Component, gloveHash)
    local playerModel = CPlayer.GetModel()
    local unequippedTorso2Component = m.GetUnequippedPedComponent(playerModel, rageE.PedComponent.Torso2)

    if unequippedTorso2Component and torso2Component.drawable == unequippedTorso2Component[1] then
        if not gloveHash then
            local unequippedTorsoComponent = m.GetUnequippedPedComponent(playerModel, rageE.PedComponent.Torso)

            return unequippedTorsoComponent[1], unequippedTorsoComponent[2] or 0
        end

        local gloveTex = m.GetGloveTexFromHash(playerModel, gloveHash)
        if not gloveTex then
            return -1, -1
        end

        local unequippedArmNeighbourId = CPlayer.IsPedMale() and m.UNEQUIPPED_ARM_NEIGHBOUR_ID_M or m.UNEQUIPPED_ARM_NEIGHBOUR_ID_F
        local realTexHash = gloveTex[unequippedArmNeighbourId + 1]

        local gtaShopComponent = GAME.GetShopPedComponent(realTexHash)
        if gtaShopComponent.hash == 0 then
            return -1, -1
        end

        return gtaShopComponent.drawable, gtaShopComponent.texture
    end

    local torsoDrawable, torsoTexture = GAME.GetProperTorso(ped, torso2Component.drawable, torso2Component.texture)
    if torsoDrawable == -1 and torsoTexture == -1 then
        return -1, -1
    end

    if not gloveHash then
        return torsoDrawable, torsoTexture
    end

    local gloveTex = m.GetGloveTexFromHash(playerModel, gloveHash)
    if not gloveTex then
        return -1, -1
    end

    local torsoGloveNeighbourId = m.GetBaseHandNeighbourId(playerModel, torsoDrawable)
    if not torsoGloveNeighbourId then
        return torsoDrawable, torsoTexture
    end

    local realTexHash = gloveTex[torsoGloveNeighbourId + 1]
    if not realTexHash then
        return torsoDrawable, torsoTexture
    end

    local gtaShopComponent = GAME.GetShopPedComponent(realTexHash)
    if gtaShopComponent.hash == 0 then
        return torsoDrawable, torsoTexture
    end

    return gtaShopComponent.drawable, gtaShopComponent.texture
end

function m.TryRefreshClothGloves(gloveHash, noApply)
    local torso2Component = CPlayer.GetPedComponentVariation(rageE.PedComponent.Torso2)
    IO.Debug('TryRefreshClothGloves', json.encode(torso2Component), gloveHash)

    local d, t = m.GetArmsFor(CPlayer().Ped, torso2Component, gloveHash)

    if not noApply and not (d == -1 and t == -1) then
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Torso, d, t, nil)
    end

    return d, t
end

function m.GetComponentDrawableAndTexture(hash, fakeHash)
    if hash then
        local gtaShopComponent = GAME.GetShopPedComponent(hash)
        return gtaShopComponent.drawable, gtaShopComponent.texture
    elseif fakeHash then
        local gtaFakeShopComponent = GAME.GetFakeShopPedComponent(fakeHash)
        return gtaFakeShopComponent.drawable, gtaFakeShopComponent.texture
    end

    return nil, nil
end

function m.GetPropDrawableAndTexture(hash, fakeHash)
    if hash then
        local gtaShopProp = GAME.GetShopPedProp(hash)
        return gtaShopProp.drawable, gtaShopProp.texture
    elseif fakeHash then
        local gtaFakeShopProp = GAME.GetFakeShopPedProp(fakeHash)
        return gtaFakeShopProp.drawable, gtaFakeShopProp.texture
    end

    return nil, nil
end

function m.EquipComponentCloth(invItem, componentId, d, t)
    IO.Debug(('EquipComponentCloth %s component %s, item ped %s, player ped %s, clothes locked %s'):format(tostring(invItem.name), tostring(componentId),
        tostring(invItem.extra.p), tostring(CPlayer.GetModel()), tostring(CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges))))

    if invItem.extra.p and CPlayer.GetModel() ~= invItem.extra.p then
        GAME.Notification(i18n('items_clothes_incompatible_cloth'))
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n('items_clothes_cannot_change_now'))
        return
    end

    local function continue(componentsToSave, skipEquipItem)
        m:TriggerServerCallback('clothes:equipped', function(equipmentSuccess)
            if not equipmentSuccess then
                return
            end

            m.MarkClothItemEquipped(invItem, true)

            if skipEquipItem then
                return
            end

            m.EquipClothItem(invItem.name, CPlayer.Get('GM').character.skin, componentsToSave)
        end, invItem.name, invItem.uniqueId, componentsToSave)

        inventoryMod.RefreshPedScreen()
    end

    startComponentAnim(invItem, true, function()
        if invItem.name == 'gadget_parachute' and m.GetEquippedClothItem('bag') then
            continue({}, true)
            return
        end
        
        local success, componentsToSave = tryEquipComponent(invItem, componentId, d, t)
        if success then
            continue(componentsToSave)
        end
    end)
end

function m.EquipPropCloth(invItem, propId, d, t)
    IO.Debug(('EquipPropCloth %s prop %s, item ped %s, player ped %s, clothes locked %s'):format(tostring(invItem.name), tostring(propId),
        tostring(invItem.extra.p), tostring(CPlayer.GetModel()), tostring(CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges))))

    if invItem.extra.p and CPlayer.GetModel() ~= invItem.extra.p then
        GAME.Notification(i18n('items_clothes_incompatible_accessory'))
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n('items_clothes_cannot_change_now'))
        return
    end

    if invItem.extra.ph and not isPolice() then
        GAME.Notification(i18n('items_clothes_police_helmet'))
        return
    end

    startComponentAnim(invItem, true, function()
        if not d or not t then
            d, t = m.GetPropDrawableAndTexture(invItem.extra.h, invItem.extra.fh)
            if not d or not t then
                GAME.Notification(i18n('items_clothes_cannot_wear'))
                return
            end
        end

        CPlayer.SetPedPropIndex(propId, d, t, true)
        m.MarkClothItemEquipped(invItem, true)

        local propsToSave <const> = { { propId, d, t } }
        m:EmitServerCb('clothes:equipped', function(equipmentSuccess)
            if not equipmentSuccess then
                return
            end

            m.EquipClothItem(invItem.name, CPlayer.Get('GM').character.skin, propsToSave)
        end, invItem.name, invItem.uniqueId, propsToSave)
        inventoryMod.RefreshPedScreen()
    end)
end

function m.EquipOutfit(invItem)
    if invItem.extra.p and CPlayer.GetModel() ~= invItem.extra.p then
        GAME.Notification(i18n('items_clothes_incompatible_outfit'))
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n('items_clothes_cannot_change_now'))
        return
    end

    startComponentAnim(invItem, true, function()
        local success, componentsToSave, unequippedItems = updateOutfitComponents(invItem)

        if not success then
            GAME.Notification(i18n('items_clothes_cannot_wear_outfit'))
            IO.Debug('Could not found any components in outfit')
            return
        end

        m.MarkClothItemEquipped(invItem, true)
        m:EmitServerCb('clothes:equipped', function(equipmentSuccess)
            if not equipmentSuccess then
                return
            end

            m.EquipClothItem(invItem.name, CPlayer.Get('GM').character.skin, componentsToSave)
        end, invItem.name, invItem.uniqueId, componentsToSave, unequippedItems)
        inventoryMod.RefreshPedScreen()
    end)
end

function m.EquipClothItems(refs)
    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n('items_clothes_cannot_change_now'))
        return false
    end

    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = {}
    local deadline = GetGameTimer() + 3000

    for i = 1, #refs do
        local ref = refs[i]
        local invItem = nil

        while not invItem and GetGameTimer() < deadline do
            local owned = playerInventory.items

            for j = 1, #owned do
                if owned[j].name == ref.name and owned[j].uniqueId == ref.uniqueId then
                    invItem = owned[j]
                    break
                end
            end

            if not invItem then
                Wait(50)
            end
        end

        local clothItemData = invItem and m.ClothItems[invItem.name]
        if not clothItemData or not clothItemData.componentId or (invItem.extra.p and CPlayer.GetModel() ~= invItem.extra.p) then
            return false
        end

        invItems[#invItems + 1] = invItem
    end

    table.sort(invItems, function(a, b)
        return (a.name == 'gloves' and 1 or 0) < (b.name == 'gloves' and 1 or 0)
    end)

    local entries = {}

    for i = 1, #invItems do
        local invItem = invItems[i]
        local success, componentsToSave = tryEquipComponent(invItem, m.ClothItems[invItem.name].componentId)

        if not success then
            return false
        end

        entries[#entries + 1] = { name = invItem.name, uniqueId = invItem.uniqueId, componentsToSave = componentsToSave }
    end

    local p = promise.new()
    m:TriggerServerCallback('clothes:equippedMany', function(equipmentSuccess)
        p:resolve(equipmentSuccess)
    end, entries)

    if not Citizen.Await(p) then
        return false
    end

    local skin = CPlayer.Get('GM').character.skin

    for i = 1, #invItems do
        m.MarkClothItemEquipped(invItems[i], true)
        m.EquipClothItem(invItems[i].name, skin, entries[i].componentsToSave)
    end

    inventoryMod.RefreshPedScreen()

    return true
end

function m.UnequipClothItems(refs)
    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n('items_clothes_cannot_change_now'))
        return false
    end

    local playerInventory = CPlayer.GetCharacterInventory()
    local pedModel = CPlayer.GetModel()
    local invItems = {}

    for i = 1, #refs do
        local owned = playerInventory.items

        for j = 1, #owned do
            if owned[j].name == refs[i].name and owned[j].uniqueId == refs[i].uniqueId and owned[j].extra.e and m.ClothItems[owned[j].name] then
                invItems[#invItems + 1] = owned[j]
                break
            end
        end
    end

    table.sort(invItems, function(a, b)
        return (a.name == 'gloves' and 1 or 0) < (b.name == 'gloves' and 1 or 0)
    end)

    local allDone = true

    for i = 1, #invItems do
        local invItem = invItems[i]
        local componentsToSave = {}

        if invItem.name == 'gloves' then
            local d, t = m.TryRefreshClothGloves(nil)
            if d ~= -1 and t ~= -1 then
                componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Torso, d, t }
            end
        else
            m.UnequipPedClothItem(pedModel, invItem, componentsToSave)
        end

        m.MarkClothItemEquipped(invItem, nil)

        local p = promise.new()
        m:TriggerServerCallback('clothes:unequipped', function(success)
            p:resolve(success)
        end, invItem.name, invItem.uniqueId, pedModel, componentsToSave)

        if Citizen.Await(p) then
            m.UnequipClothItem(invItem.name, CPlayer.Get('GM').character.skin, pedModel, componentsToSave)
        else
            allDone = false
        end
    end

    inventoryMod.RefreshPedScreen()

    return allDone
end

local function removeParachute()
    RemoveWeaponFromPed(CPlayer().Ped, `GADGET_PARACHUTE`)
end

local function applyParachuteTints(extra)
    local playerId = CPlayer().ID
    local sailTint = extra.sailTint or 0
    local smokeRgb = extra.smokeRgb

    local drawable, texture = m.GetComponentDrawableAndTexture(extra.h, extra.fh)
    CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, drawable or 0, texture or 0, nil)
    SetPlayerParachuteVariationOverride(playerId, 5, drawable, texture or 0, false)

    local model
    if sailTint >= 17 then
        model = `reh_prop_reh_para_sp_s_01a`
    elseif sailTint >= 14 then
        model = `tr_prop_tr_para_sp_s_01a`
    elseif sailTint >= 8 then
        model = `pil_p_para_pilot_sp_s`
    end

    SetPlayerParachuteTintIndex(playerId, sailTint)

    if model then
        AddAuthorizedParachuteModel(model)
        SetPlayerParachuteModelOverride(playerId, model)
    end

    if smokeRgb then
        SetPlayerCanLeaveParachuteSmokeTrail(playerId, true)
        SetPlayerParachuteSmokeTrailColor(playerId, smokeRgb.r, smokeRgb.g, smokeRgb.b)
    else
        SetPlayerCanLeaveParachuteSmokeTrail(playerId, false)
    end
end

local currentParachuteItemEquipped = nil

local function setItemAsEquippedParachute(invItem)
    local player = CPlayer()
    local playerId = player.ID

    currentParachuteItemEquipped = invItem

    m:ThreadNow(function()
        local deployed = false
        local given = false

        while currentParachuteItemEquipped and currentParachuteItemEquipped.id == invItem.id do
            local ped = player.Ped
            local state = GetPedParachuteState(ped)
            local isFalling = (IsPedFalling(ped) or IsEntityInAir(ped)) and GetEntityHeightAboveGround(ped) > 25.0

            if given and not deployed and (state == -1 or state == 0) and not HasPedGotWeapon(ped, `GADGET_PARACHUTE`, false) then
                given = false
            end

            if not given and isFalling and not player.Dead and not IsEntityDead(ped) then
                given = true
                ClearPlayerParachuteModelOverride(playerId)
                ClearPlayerParachutePackModelOverride(playerId)
                GiveWeaponToPed(ped, `GADGET_PARACHUTE`, 1, false, true)
                applyParachuteTints(invItem.extra)
                inventoryMod.SetInventoryOpenable(false)
                ui.SendMessage('inventory_parachuteVisibilityResult', { visible = true })
            end

            if state == 2 and not deployed and given then
                deployed = true
            end

            if given and not deployed and not isFalling and (state == 0 or state == -1 or player.Dead) then
                RemoveWeaponFromPed(ped, `GADGET_PARACHUTE`)
                given = false
                ClearPlayerParachuteModelOverride(playerId)
                ClearPlayerParachutePackModelOverride(playerId)
                ClearPlayerParachuteVariationOverride(playerId)
                tryEquipComponent(m.GetEquippedClothItem('bag') or invItem, rageE.PedComponent.Bag)
                inventoryMod.SetInventoryOpenable(true)
            end

            if deployed and (state == 0 or state == -1 or player.Dead) then
                local usedItem = currentParachuteItemEquipped
                currentParachuteItemEquipped = nil
                ClearPlayerParachuteModelOverride(playerId)
                ClearPlayerParachutePackModelOverride(playerId)
                ClearPlayerParachuteVariationOverride(playerId)
                m:EmitServer('clothes:parachuteUsed', usedItem.uniqueId)
                break
            end

            Wait(50)
        end

        inventoryMod.SetInventoryOpenable(true)
    end)
end

local currentKevlarItemEquipped = nil

local ARMOUR_ORDER_MS <const> = 3000

local function setItemAsEquippedKevlar(invItem)
    local kevlarAlreadyEquipped = currentKevlarItemEquipped ~= nil

    SetPedArmour(CPlayer().Ped, invItem.extra.dur)
    currentKevlarItemEquipped = invItem

    if not kevlarAlreadyEquipped then
        m:ThreadNow(function()
            local ped, swappedAt = PlayerPedId(), nil

            while currentKevlarItemEquipped do
                local playerPed = PlayerPedId()

                if playerPed ~= ped then
                    ped, swappedAt = playerPed, GetGameTimer()
                end

                local pedArmour = GetPedArmour(playerPed)
                local worn = pedArmour < currentKevlarItemEquipped.extra.dur

                if not worn or (swappedAt and GetGameTimer() - swappedAt >= ARMOUR_ORDER_MS) then
                    swappedAt = nil
                end

                if worn and not swappedAt then
                    currentKevlarItemEquipped:SetExtra('dur', pedArmour)

                    if pedArmour <= 0 then
                        audio.CPlayUrlPos('break_shield', ('%s/sounds/break_shield.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 1, nil, false)
                    end
                end

                Wait(0)
            end
        end)
    end
end

local currentPoliceHelmetEquipped = nil

local function setEquippedPoliceHelmet(invItem)
    if invItem and (invItem.extra.durability or 0) <= 0 then
        invItem = nil
    end

    currentPoliceHelmetEquipped = invItem
    pedMod.headShotShield = invItem ~= nil
    pedMod.ApplyBlockHeadShots()
end

SEED.On('playerTookDamage', function(data)
    if not currentPoliceHelmetEquipped or data.victimDestroyed or data.isWithMeleeWeapon then
        return
    end

    local ped = CPlayer().Ped
    local _, bone = GetPedLastDamageBone(ped)
    if not data.isHeadshot and bone ~= rageE.PedBoneTag.SKEL_Head then
        return
    end

    local shooterPlayer = data.damagerId > 0 and NetworkGetPlayerIndexFromPed(data.damagerId) or -1
    local shooterServerId = shooterPlayer ~= -1 and GetPlayerServerId(shooterPlayer) or nil

    SetEntityHealth(ped, math.min(GetEntityHealth(ped) + math.floor(data.damage), GetEntityMaxHealth(ped)))
    audio.CPlayUrlPos('break_shield', ('%s/sounds/break_shield.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 1, nil, false)
    currentPoliceHelmetEquipped:SetExtra('durability', 0)
    m:EmitServer('clothes:policeHelmetShot', currentPoliceHelmetEquipped.uniqueId, shooterServerId)
    setEquippedPoliceHelmet(nil)
end)

local POLICE_HELMET_BROKEN_SOUND_DISTANCE <const> = 100.0

m:OnNet('clothes:policeHelmetBroken', function(coords)
    audio.CPlayUrlPos('break_shield', ('%s/sounds/break_shield.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 1, coords, false, nil, POLICE_HELMET_BROKEN_SOUND_DISTANCE)
end)

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    local hasEquippedKevlar = false
    local hasEquippedOutfit = false
    local hasEquippedParachute = false
    local hasEquippedPoliceHelmet = false

    for i = 1, #inventory.items do
        local invItem = inventory.items[i]

        if invItem.extra?.e then
            if invItem.name == 'kevlar' and not hasEquippedKevlar then
                hasEquippedKevlar = true
                setItemAsEquippedKevlar(invItem)
            elseif invItem.name == 'outfit' and not hasEquippedOutfit then
                hasEquippedOutfit = true
            elseif invItem.name == 'gadget_parachute' and not hasEquippedParachute then
                hasEquippedParachute = true
                setItemAsEquippedParachute(invItem)
            elseif invItem.name == 'hat' and invItem.extra.ph and not hasEquippedPoliceHelmet then
                hasEquippedPoliceHelmet = true
                setEquippedPoliceHelmet(invItem)
            end
        end

        if hasEquippedKevlar and hasEquippedOutfit and hasEquippedParachute and hasEquippedPoliceHelmet then
            break
        end
    end

    inventory:on('itemRemoved', function(invItem)
        if invItem.category ~= 'clothes' then
            return
        end
        if not invItem.extra.e then
            return
        end

        local itemName = invItem.name
        local clothItemData = m.ClothItems[itemName]
        if not clothItemData then
            return
        end

        if clothItemData.prop then
            if currentPoliceHelmetEquipped and currentPoliceHelmetEquipped.uniqueId == invItem.uniqueId then
                setEquippedPoliceHelmet(nil)
            end

            CPlayer.SetPedPropIndex(clothItemData.propId, -1, -1, false)
            m.MarkClothItemEquipped(invItem, nil)
            inventoryMod.RefreshPedScreen()
        elseif clothItemData.outfit then
            local pedModel = CPlayer.GetModel()
            local componentsToSave = {}

            local needGlovesRefresh = false
            local hasTop = false

            local stringSplit = Utils.String.Split
            for clotheTypeIdHashType, clothe in pairs(invItem.extra) do
                local clotheInfos <const> = stringSplit(clotheTypeIdHashType, ':')

                if not clotheInfos[2] then
                    goto continue
                end

                local clotheType <const> = clotheInfos[1]
                local componentId = tonumber(clotheInfos[2])
                local hashType = clotheInfos[3]

                if clotheType == 'p' then
                    componentId = componentId << 8
                end

                local subClotheItemName = (componentId & (0xFF << 8)) == 0 and m.ITEMS_BY_COMPONENTS[componentId] or m.ITEMS_BY_PROPS[componentId >> 8]
                if subClotheItemName == 'gloves' then
                    needGlovesRefresh = true
                else
                    m.UnequipPedClothItem(pedModel, invItem, componentsToSave, subClotheItemName, 'top')
                    if subClotheItemName ~= 'top' then
                        componentsToSave[subClotheItemName] = true
                    else
                        hasTop = true
                    end
                end

                :: continue ::
            end

            if needGlovesRefresh and not hasTop then
                local d, t = m.TryRefreshClothGloves(nil)
                if d ~= -1 and t ~= -1 then
                    componentsToSave["gloves"] = { rageE.PedComponent.Torso, d, t }
                end
            end

            m.MarkClothItemEquipped(invItem, nil)
            m:EmitServerCb('clothes:removed', function(success)
                if not success then
                    return
                end

                m.ClothItemRemoved(itemName, CPlayer.Get('GM').character.skin, pedModel, componentsToSave)
            end, itemName, invItem.uniqueId, pedModel, componentsToSave)

            inventoryMod.RefreshPedScreen()

            return
        else
            local pedModel = CPlayer.GetModel()
            local componentsToSave = {}

            if invItem.name == 'gloves' then
                local d, t = m.TryRefreshClothGloves(nil)
                if d ~= -1 and t ~= -1 then
                    componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Torso, d, t }
                end
            else
                m.UnequipPedClothItem(pedModel, invItem, componentsToSave)
            end

            if invItem.name == 'kevlar' then
                currentKevlarItemEquipped = nil
                SetPedArmour(CPlayer().Ped, 0)
            end

            if invItem.name == 'gadget_parachute' then
                currentParachuteItemEquipped = nil
                removeParachute()
            end

            m.MarkClothItemEquipped(invItem, nil)
            m:EmitServerCb('clothes:removed', function(success)
                if not success then
                    return
                end

                m.ClothItemRemoved(invItem.name, CPlayer.Get('GM').character.skin, pedModel, componentsToSave)

                if invItem.name == 'gadget_parachute' then
                    local bagItem = m.GetEquippedClothItem('bag')
                    if bagItem then
                        tryEquipComponent(bagItem, rageE.PedComponent.Bag)
                    end
                end

            end, invItem.name, invItem.uniqueId, pedModel, componentsToSave)

            inventoryMod.RefreshPedScreen()
        end
    end)

    inventory:on('item:extraUpdated', function(invItem, key, values)
        if invItem.name == 'kevlar' then
            if key == 'dur' and type(values.new) == 'number' and values.new > (values.old or 0) and currentKevlarItemEquipped and currentKevlarItemEquipped.uniqueId == invItem.uniqueId then
                SetPedArmour(CPlayer().Ped, values.new)
                return
            end

            if key ~= 'e' then return end

            if values.new then
                setItemAsEquippedKevlar(invItem)
            else
                if currentKevlarItemEquipped and currentKevlarItemEquipped.uniqueId == invItem.uniqueId then
                    currentKevlarItemEquipped = nil
                end
            end
        elseif invItem.name == 'gadget_parachute' then
            if key ~= 'e' then return end

            if values.new then
                setItemAsEquippedParachute(invItem)
            else
                if currentParachuteItemEquipped and currentParachuteItemEquipped.uniqueId == invItem.uniqueId then
                    currentParachuteItemEquipped = nil
                    removeParachute()
                end
            end
        elseif invItem.name == 'hat' and invItem.extra.ph then
            if key ~= 'e' then return end

            if values.new then
                setEquippedPoliceHelmet(invItem)
            elseif currentPoliceHelmetEquipped and currentPoliceHelmetEquipped.uniqueId == invItem.uniqueId then
                setEquippedPoliceHelmet(nil)
            end
        end
    end)
end)

for itemName, clothItemData in pairs(m.ClothItems) do
    local item = SEED.GetItem(itemName)
    local onUse = nil

    if clothItemData.prop then
        onUse = function(_inventory, invItem)
            if invItem.extra.e then
                startComponentAnim(invItem, false, function()
                    CPlayer.SetPedPropIndex(clothItemData.propId, -1, -1, false)
                    m.MarkClothItemEquipped(invItem, nil)
                    m:EmitServerCb('clothes:unequipped', function(success)
                        if not success then
                            return
                        end

                        m.UnequipClothItem(itemName, CPlayer.Get('GM').character.skin, nil, nil)
                    end, itemName, invItem.uniqueId, nil, nil, takeUnwearSlot(invItem))
                    inventoryMod.RefreshPedScreen()
                end)

                return
            end

            m.EquipPropCloth(invItem, clothItemData.propId)
        end

        item.previewIn = function(invItem)
            inventoryMod.PreviewPedScreen(function(ped)
                previewPropOnPed(ped, invItem, clothItemData.propId)
            end)
        end

        item.previewOut = function(invItem)
            inventoryMod.ClearPedScreenPreview()
        end
    elseif clothItemData.outfit then
        onUse = function(_inventory, invItem)
            if invItem.extra.e then
                startComponentAnim(invItem, false, function()
                    local pedModel = CPlayer.GetModel()
                    local componentsToSave = {}

                    local needGlovesRefresh = false
                    local hasTop = false

                    local stringSplit = Utils.String.Split
                    for clotheTypeIdHashType, clothe in pairs(invItem.extra) do
                        local clotheInfos <const> = stringSplit(clotheTypeIdHashType, ':')

                        if not clotheInfos[2] then
                            goto continue
                        end

                        local clotheType <const> = clotheInfos[1]
                        local componentId = tonumber(clotheInfos[2])
                        local hashType = clotheInfos[3]

                        if clotheType == 'p' then
                            componentId = componentId << 8
                        end

                        local subClotheItemName = (componentId & (0xFF << 8)) == 0 and m.ITEMS_BY_COMPONENTS[componentId] or m.ITEMS_BY_PROPS[componentId >> 8]
                        if subClotheItemName == 'gloves' then
                            needGlovesRefresh = true
                        else
                            m.UnequipPedClothItem(pedModel, invItem, componentsToSave, subClotheItemName, 'top')
                            if subClotheItemName ~= 'top' then
                                componentsToSave[subClotheItemName] = true
                            else
                                hasTop = true
                            end
                        end

                        :: continue ::
                    end

                    if needGlovesRefresh and not hasTop then
                        local d, t = m.TryRefreshClothGloves(nil)
                        if d ~= -1 and t ~= -1 then
                            componentsToSave["gloves"] = { rageE.PedComponent.Torso, d, t }
                        end
                    end

                    m.MarkClothItemEquipped(invItem, nil)
                    m:EmitServerCb('clothes:unequipped', function(success)
                        if not success then
                            return
                        end

                        m.UnequipClothItem(itemName, CPlayer.Get('GM').character.skin, pedModel, componentsToSave)
                    end, itemName, invItem.uniqueId, pedModel, componentsToSave, takeUnwearSlot(invItem))
                    inventoryMod.RefreshPedScreen()
                end)

                return
            end

            m.EquipOutfit(invItem)
        end

        item.previewIn = function(invItem)
            inventoryMod.PreviewPedScreen(function(ped)
                previewOutfitOnPed(ped, invItem)
            end)
        end

        item.previewOut = function(invItem)
            inventoryMod.ClearPedScreenPreview()
        end
    else
        onUse = function(_inventory, invItem)
            if invItem.extra.e then
                startComponentAnim(invItem, false, function()
                    local pedModel = CPlayer.GetModel()
                    local componentsToSave = {}

                    if itemName == 'gloves' then
                        local d, t = m.TryRefreshClothGloves(nil)
                        if d ~= -1 and t ~= -1 then
                            componentsToSave[#componentsToSave + 1] = { rageE.PedComponent.Torso, d, t }
                        end
                    else
                        m.UnequipPedClothItem(pedModel, invItem, componentsToSave)
                    end

                    m.MarkClothItemEquipped(invItem, nil)
                    m:EmitServerCb('clothes:unequipped', function(success)
                        if not success then
                            return
                        end

                        if itemName == 'gadget_parachute' then
                            local bagItem = m.GetEquippedClothItem('bag')
                            if bagItem then
                                tryEquipComponent(bagItem, rageE.PedComponent.Bag)
                                return
                            end
                        end

                        m.UnequipClothItem(itemName, CPlayer.Get('GM').character.skin, pedModel, componentsToSave)

                        if itemName == 'bag' then
                            local parachuteItem = m.GetEquippedClothItem('gadget_parachute')
                            if parachuteItem then
                                tryEquipComponent(parachuteItem, rageE.PedComponent.Bag)
                                ui.SendMessage('inventory_parachuteVisibilityResult', { visible = true })
                            end
                        end
                    end, itemName, invItem.uniqueId, pedModel, componentsToSave, takeUnwearSlot(invItem))
                    inventoryMod.RefreshPedScreen()
                end)

                return
            end

            if clothesItemsLocked[invItem.name] then
                GAME.Notification(i18n('outfit_forbidden'))

                local playerPed = CPlayer().Ped
                GAME.RequestAnimDict('anim_heist@hs3f@ig1_hack_keypad@male@')
                TaskPlayAnim(playerPed, 'anim_heist@hs3f@ig1_hack_keypad@male@', 'fail_react', 8.0, 8.0, -1, 1.0, false, false, false)
                Wait(2000)
                ClearPedTasks(playerPed)

                return
            end

            m.EquipComponentCloth(invItem, clothItemData.componentId)
        end

        item.previewIn = function(invItem)
            inventoryMod.PreviewPedScreen(function(ped)
                previewComponentOnPed(ped, invItem, clothItemData.componentId)
            end)
        end

        item.previewOut = function(invItem)
            inventoryMod.ClearPedScreenPreview()
        end
    end

    item:Action('use', i18n('use_clothe'), { icon = 'hand' }, onUse)
end

inventoryMod:On('item:addingActionsHook', function(clInvItem, item, actionAdded)
    local clInvItemName = clInvItem.name

    if clInvItemName == 'hat' then
        if not clInvItem.extra.h then
            return
        end

        local variants = {}

        local numVariant = GAME.GetShopPedApparelVariantPropCount(clInvItem.extra.h)
        for variantIdx = 0, (numVariant - 1) do
            local vrNameHash, vrEnumValue, vrType = GAME.GetVariantProp(clInvItem.extra.h, variantIdx)

            if vrType == rageE.PedProp.Head then
                local vr = {
                    h = vrNameHash,
                    c = vrType
                }

                if vrNameHash == 0 or vrNameHash == `0` then
                    local hashName = GAME.GetFakeHashNameForPropEnumValue(CPlayer().Ped, vrType, vrEnumValue)
                    if hashName ~= 0 then
                        local gtaFakeShopProp = GAME.GetFakeShopPedProp(hashName)
                        vr.d = gtaFakeShopProp.drawable
                        vr.t = gtaFakeShopProp.texture
                    else
                        vr.d = vrEnumValue
                        vr.t = 0
                    end
                else
                    local gtaShopProp = GAME.GetShopPedProp(vrNameHash)
                    vr.d = gtaShopProp.drawable
                    vr.t = gtaShopProp.texture
                end

                variants[#variants + 1] = vr
            end
        end

        if #variants > 0 then
            local clothItemData = m.ClothItems[clInvItem.name]

            actionAdded(('variations:%u'):format(1), i18n('items_clothes_variant', 1), { icon = 'shirt' }, function(_, invItem)
                m.EquipPropCloth(invItem, clothItemData.propId)
            end)

            for i = 1, #variants do
                local vr = variants[i]
                local variationIdx = i + 1

                actionAdded(('variations:%u'):format(variationIdx), i18n('items_clothes_variant', variationIdx), { icon = 'shirt' }, function(_, invItem)
                    m.EquipPropCloth(invItem, vr.c, vr.d, vr.t)
                end)
            end
        end
    elseif clInvItemName == 'top' then
        if not clInvItem.extra.h then
            return
        end

        local variants = {}

        local numVariant = GAME.GetShopPedApparelVariantComponentCount(clInvItem.extra.h)
        for variantIdx = 0, (numVariant - 1) do
            local vrNameHash, vrEnumValue, vrType = GAME.GetVariantComponent(clInvItem.extra.h, variantIdx)

            if vrType == rageE.PedComponent.Torso2 then
                local vr = {
                    h = vrNameHash,
                    c = vrType
                }

                if vrNameHash == 0 or vrNameHash == `0` then
                    local hashName = GAME.GetFakeHashNameForComponentEnumValue(CPlayer().Ped, vrType, vrEnumValue)
                    if hashName ~= 0 then
                        local gtaFakeShopComponent = GAME.GetFakeShopPedComponent(hashName)
                        vr.d = gtaFakeShopComponent.drawable
                        vr.t = gtaFakeShopComponent.texture
                    else
                        vr.d = vrEnumValue
                        vr.t = 0
                    end
                else
                    local gtaShopComponent = GAME.GetShopPedComponent(vrNameHash)
                    vr.d = gtaShopComponent.drawable
                    vr.t = gtaShopComponent.texture
                end

                variants[#variants + 1] = vr
            end
        end

        if #variants > 0 then
            local clothItemData = m.ClothItems[clInvItem.name]

            actionAdded(('variations:%u'):format(1), i18n('items_clothes_variant', 1), { icon = 'shirt' }, function(_, invItem)
                m.EquipComponentCloth(invItem, clothItemData.componentId)
            end)

            for i = 1, #variants do
                local vr = variants[i]
                local variationIdx = i + 1

                actionAdded(('variations:%u'):format(variationIdx), i18n('items_clothes_variant', variationIdx), { icon = 'shirt' }, function(_, invItem)
                    m.EquipComponentCloth(invItem, vr.c, vr.d, vr.t)
                end)
            end
        end
    end
end)
