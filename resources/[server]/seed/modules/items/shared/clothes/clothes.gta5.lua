--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local PComp = rageE.PedComponent

m.ITEMS_BY_COMPONENTS = {
    [PComp.Mask] = 'mask',
    [PComp.Torso] = 'gloves',
    [PComp.Legs] = 'bottom',
    [PComp.Bag] = 'bag',
    [PComp.Shoes] = 'shoes',
    [PComp.Accessory] = 'accessory',
    [PComp.Kevlar] = 'kevlar',
    [PComp.Torso2] = 'top'
}

local PProp = rageE.PedProp

m.ITEMS_BY_PROPS = {
    [PProp.Head] = 'hat',
    [PProp.Eyes] = 'glasses',
    [PProp.Ears] = 'ears',
    [PProp.LeftWrist] = 'left_wrist',
    [PProp.RightWrist] = 'right_wrist'
}

m.UNEQUIPPED_ARM_NEIGHBOUR_ID_M = 10
m.UNEQUIPPED_ARM_NEIGHBOUR_ID_F = 12

m.BASE_HANDS_M = {
    [0] = { neighbourId = 0 },
    [1] = { neighbourId = 1 },
    [2] = { neighbourId = 2 },
    [4] = { neighbourId = 3 },
    [5] = { neighbourId = 4 },
    [6] = { neighbourId = 5 },
    [8] = { neighbourId = 6 },
    [11] = { neighbourId = 7 },
    [12] = { neighbourId = 8 },
    [14] = { neighbourId = 9 },
    [15] = { neighbourId = 10 },
    [112] = { neighbourId = 11, hashNameKey = 'DLC_MP_BIKER_M_TORSO_0_0' },
    [113] = { neighbourId = 12, hashNameKey = 'DLC_MP_BIKER_M_TORSO_1_0' },
    [114] = { neighbourId = 13, hashNameKey = 'DLC_MP_BIKER_M_TORSO_2_0' },
    [184] = { neighbourId = 14, hashNameKey = 'DLC_MP_H4_M_TORSO_0_0' },
    [198] = { neighbourId = 15, hashNameKey = 'DLC_MP_X22_M_TORSO_0_0' }
}

m.BASE_HANDS_F = {
    [0] = { neighbourId = 0 },
    [1] = { neighbourId = 1 },
    [2] = { neighbourId = 2 },
    [3] = { neighbourId = 3 },
    [4] = { neighbourId = 4 },
    [5] = { neighbourId = 5 },
    [6] = { neighbourId = 6 },
    [7] = { neighbourId = 7 },
    [9] = { neighbourId = 8 },
    [11] = { neighbourId = 9 },
    [12] = { neighbourId = 10 },
    [14] = { neighbourId = 11 },
    [15] = { neighbourId = 12 },
    [129] = { neighbourId = 13, hashNameKey = 'DLC_MP_BIKER_F_TORSO_0_0' },
    [130] = { neighbourId = 14, hashNameKey = 'DLC_MP_BIKER_F_TORSO_1_0' },
    [131] = { neighbourId = 15, hashNameKey = 'DLC_MP_BIKER_F_TORSO_2_0' },
    [153] = { neighbourId = 16, hashNameKey = 'DLC_MP_IE_F_TORSO_0_0' },
    [161] = { neighbourId = 17, hashNameKey = 'DLC_MP_IE_F_TORSO_8_0' },
    [229] = { neighbourId = 18, hashNameKey = 'DLC_MP_H4_F_TORSO_0_0' }
}

m.UNEQUIPPED_COMPONENTS = {
    [`mp_m_freemode_01`] = {
        [rageE.PedComponent.Mask] = { 0, 0 },
        [rageE.PedComponent.Torso] = { 15, 0 },
        [rageE.PedComponent.Legs] = { 18, 0 },
        [rageE.PedComponent.Bag] = { 0, 0 },
        [rageE.PedComponent.Shoes] = { 34, 0 },
        [rageE.PedComponent.Accessory] = { 0, 0 },
        [rageE.PedComponent.Undershirt] = { 15, 0 },
        [rageE.PedComponent.Kevlar] = { 0, 0 },
        [rageE.PedComponent.Decal] = { 0, 0 },
        [rageE.PedComponent.Torso2] = { 15, 0 }
    },
    [`mp_f_freemode_01`] = {
        [rageE.PedComponent.Mask] = { 0, 0 },
        [rageE.PedComponent.Torso] = { 15, 0 },
        [rageE.PedComponent.Legs] = { 15, 0 },
        [rageE.PedComponent.Bag] = { 0, 0 },
        [rageE.PedComponent.Shoes] = { 35, 0 },
        [rageE.PedComponent.Accessory] = { 0, 0 },
        [rageE.PedComponent.Undershirt] = { 14, 0 },
        [rageE.PedComponent.Kevlar] = { 0, 0 },
        [rageE.PedComponent.Decal] = { 0, 0 },
        [rageE.PedComponent.Torso2] = { 15, 0 }
    }
}

m.ClothItems = {
    ['mask'] = {
        componentId = rageE.PedComponent.Mask,
        label = i18n('mask'),
        icon = 'mask',
        description = i18n("items_clothes_mask_desc")
    },
    ['gloves'] = {
        componentId = rageE.PedComponent.Torso,
        label = i18n('gloves'),
        icon = 'gloves',
        description = i18n("items_clothes_gloves_desc")
    },
    ['bottom'] = {
        componentId = rageE.PedComponent.Legs,
        label = i18n('pants'),
        icon = 'bottom',
        description = i18n("items_clothes_bottom_desc")
    },
    ['bag'] = {
        componentId = rageE.PedComponent.Bag,
        label = i18n('bag'),
        icon = 'bag',
        weight = 0.0,
        description = i18n("items_clothes_bag_desc")
    },
    ['shoes'] = {
        componentId = rageE.PedComponent.Shoes,
        label = i18n('shoes'),
        icon = 'shoes',
        description = i18n("items_clothes_shoes_desc")
    },
    ['accessory'] = {
        componentId = rageE.PedComponent.Accessory,
        label = i18n('accessory'),
        icon = 'accessory',
        description = i18n("items_clothes_accessory_desc")
    },
    ['kevlar'] = {
        componentId = rageE.PedComponent.Kevlar,
        label = i18n('kevlar'),
        icon = 'kevlar',
        weight = 3.0,
        description = i18n("items_clothes_kevlar_desc")
    },
    ['gadget_parachute'] = {
        componentId = rageE.PedComponent.Bag,
        label = i18n('parachute'),
        icon = 'gadget_parachute',
        weight = 4.0,
        description = i18n("items_clothes_parachute_desc")
    },
    ['top'] = {
        componentId = rageE.PedComponent.Torso2,
        label = i18n('top'),
        icon = 'top',
        description = i18n("items_clothes_top_desc")
    },

    ['hat'] = {
        prop = true,
        propId = rageE.PedProp.Head,
        label = i18n('hat'),
        icon = 'hat',
        description = i18n("items_clothes_hat_desc")
    },
    ['glasses'] = {
        prop = true,
        propId = rageE.PedProp.Eyes,
        label = i18n('glasses'),
        icon = 'glasses',
        description = i18n("items_clothes_glasses_desc")
    },
    ['ears'] = {
        prop = true,
        propId = rageE.PedProp.Ears,
        label = i18n('earrings'),
        icon = 'ears',
        description = i18n("items_clothes_ears_desc")
    },
    ['left_wrist'] = {
        prop = true,
        propId = rageE.PedProp.LeftWrist,
        label = i18n('layouts.words.watch'),
        icon = 'left_wrist',
        description = i18n("items_clothes_watch_desc")
    },
    ['right_wrist'] = {
        prop = true,
        propId = rageE.PedProp.RightWrist,
        label = i18n('bracelet'),
        icon = 'right_wrist',
        description = i18n("items_clothes_bracelet_desc")
    },

    ['outfit'] = {
        outfit = true,
        label = i18n('outfit'),
        icon = 'outfit',
        description = i18n("items_clothes_outfit_desc")
    }
}

local GLOVES_FILE = ('%s/shared/data/clothes_gloves.json'):format(m:GetPath())

local modelsGlovesTexByHash = {}

local function indexModelGloves(model, gloves)
    local modelGlovesTexByHash = {}
    modelsGlovesTexByHash[model] = modelGlovesTexByHash

    for i = 1, #gloves do
        local glove = gloves[i]

        for j = 1, #glove do
            local gloveTex = glove[j]

            for k = 1, #gloveTex do
                local realTexHash = gloveTex[k]
                modelGlovesTexByHash[realTexHash] = gloveTex
            end
        end
    end

    return modelGlovesTexByHash
end

local function ensureGlovesLoaded()
    if m.gloves ~= nil then
        return
    end

    m.gloves = Utils.LoadJsonFile(CURRENT_RESOURCE, GLOVES_FILE) or {}
end

if IS_SERVER then
    ensureGlovesLoaded()

    for modelStr, gloves in pairs(m.gloves) do
        indexModelGloves(tonumber(modelStr), gloves)
    end
end

function m.SaveClothGlovesFile()
    ensureGlovesLoaded()
    SaveResourceFile(CURRENT_RESOURCE, GLOVES_FILE, json.encode(m.gloves), -1)
end

function m.GetModelGloves(model)
    ensureGlovesLoaded()
    return m.gloves[tostring(model)]
end

function m.GetBaseHands(model)
    local baseHands = nil

    if model == `mp_m_freemode_01` then
        baseHands = m.BASE_HANDS_M
    elseif model == `mp_f_freemode_01` then
        baseHands = m.BASE_HANDS_F
    end

    return baseHands
end

function m.GetBaseHandNeighbourId(model, drawable)
    local baseHands = m.GetBaseHands(model)
    if not baseHands then
        return nil
    end

    local baseHand = baseHands[drawable]
    if not baseHand then
        return nil
    end

    return baseHand.neighbourId
end

function m.GetBaseHandHashNameKey(model, drawable)
    local baseHands = m.GetBaseHands(model)
    if not baseHands then
        return nil
    end

    local baseHand = baseHands[drawable]
    if not baseHand then
        return nil
    end

    return baseHand.hashNameKey
end

function m.GetUnequippedPedComponents(pedModel)
    return m.UNEQUIPPED_COMPONENTS[pedModel]
end

function m.GetUnequippedPedComponent(pedModel, pedComponent)
    local unequippedPedComponents = m.UNEQUIPPED_COMPONENTS[pedModel]
    if not unequippedPedComponents then
        return nil
    end

    return unequippedPedComponents[pedComponent]
end

function m.GetUnequippedPedClothItemComponents(pedModel, itemName)
    local clothItemData = m.ClothItems[itemName]
    if clothItemData.prop then
        return nil
    end

    local unequippedPedComponents = m.UNEQUIPPED_COMPONENTS[pedModel]
    if not unequippedPedComponents then
        return nil
    end

    local components = {}

    if itemName == 'top' then
        local unequippedComponent = unequippedPedComponents[clothItemData.componentId]
        components[#components + 1] = { clothItemData.componentId, unequippedComponent[1], unequippedComponent[2] or 0 }

        local unequippedUndershirtComponent = unequippedPedComponents[rageE.PedComponent.Undershirt]
        components[#components + 1] = { rageE.PedComponent.Undershirt, unequippedUndershirtComponent[1], unequippedUndershirtComponent[2] or 0 }

        local unequippedDecalComponent = unequippedPedComponents[rageE.PedComponent.Decal]
        components[#components + 1] = { rageE.PedComponent.Decal, unequippedDecalComponent[1], unequippedDecalComponent[2] or 0 }
    else
        local unequippedComponent = unequippedPedComponents[clothItemData.componentId]
        components[#components + 1] = { clothItemData.componentId, unequippedComponent[1], unequippedComponent[2] or 0 }
    end

    return components
end

function m.GetGloveTexFromHash(model, hash)
    local modelGlovesTexByHash = modelsGlovesTexByHash[model]
    if modelGlovesTexByHash == nil and not IS_SERVER then
        local allGloves = m.gloves or Utils.LoadJsonFile(CURRENT_RESOURCE, GLOVES_FILE) or {}
        local gloves = allGloves[tostring(model)]
        modelGlovesTexByHash = gloves and indexModelGloves(model, gloves) or false
        modelsGlovesTexByHash[model] = modelGlovesTexByHash
    end

    if not modelGlovesTexByHash then
        return nil
    end

    return modelGlovesTexByHash[hash]
end

function m.EquipClothItem(itemName, skin, componentsToSave)
    local clothItemData = m.ClothItems[itemName]
    if not clothItemData then
        return
    end

    local isProp = clothItemData.prop ~= nil
    local oldSkin = Utils.Table.DeepClone(isProp and skin.props or skin.components)
    if clothItemData.prop then
        local componentToSave = componentsToSave[1]
        skin:SetPropIndex(clothItemData.propId, componentToSave[2], componentToSave[3])
    else
        if itemName == 'top' then
            local allowedComponentIds = {
                [clothItemData.componentId] = true,
                [rageE.PedComponent.Undershirt] = true,
                [rageE.PedComponent.Decal] = true,
                [rageE.PedComponent.Torso] = true
            }

            for i = 1, #componentsToSave do
                local componentToSave = componentsToSave[i]

                if allowedComponentIds[componentToSave[1]] then
                    skin:SetComponentVariation(componentToSave[1], componentToSave[2], componentToSave[3])
                    allowedComponentIds[componentToSave[1]] = nil
                end
            end
        elseif itemName == 'outfit' then
            for i = 1, #componentsToSave do
                local componentToSave = componentsToSave[i]

                skin:SetComponentVariation(componentToSave[1], componentToSave[2], componentToSave[3])
            end
        else
            local componentToSave = componentsToSave[1]
            skin:SetComponentVariation(clothItemData.componentId, componentToSave[2], componentToSave[3])
        end
    end

    if IS_SERVER then
        SEED.Emit('clothe:equipped', skin.parent, oldSkin, componentsToSave, isProp)
    end
end

function m.UnequipClothItem(itemName, skin, pedModel, componentsToSave)
    local clothItemData = m.ClothItems[itemName]
    if not clothItemData then
        return
    end

    local isProp = clothItemData.prop ~= nil
    local oldSkin = Utils.Table.DeepClone(isProp and skin.props or skin.components)
    local unequippedComponentsId = {}
    if clothItemData.prop then
        skin:SetPropIndex(clothItemData.propId, -1, -1, false)
        unequippedComponentsId[#unequippedComponentsId + 1] = clothItemData.propId
    elseif clothItemData.outfit then
        for otherComponentItemName, otherComponentsToSave in pairs(componentsToSave) do
            if otherComponentItemName == 'gloves' or otherComponentItemName == 'top' then
                if otherComponentsToSave[1] == rageE.PedComponent.Torso then
                    skin:SetComponentVariation(otherComponentsToSave[1], otherComponentsToSave[2], otherComponentsToSave[3])
                    unequippedComponentsId[#unequippedComponentsId + 1] = otherComponentsToSave[1]
                end
            end

            if otherComponentItemName ~= 'gloves' then
                local components = m.GetUnequippedPedClothItemComponents(pedModel, otherComponentItemName)

                for i = 1, #components do
                    local component = components[i]
                    skin:SetComponentVariation(component[1], component[2], component[3])
                    unequippedComponentsId[#unequippedComponentsId + 1] = component[1]
                end
            end
        end
    else
        if itemName == 'gloves' or itemName == 'top' then
            local componentToSave = componentsToSave[1]
            if componentToSave[1] == rageE.PedComponent.Torso then
                skin:SetComponentVariation(componentToSave[1], componentToSave[2], componentToSave[3])
                unequippedComponentsId[#unequippedComponentsId + 1] = componentsToSave[1]
            end
        end

        if itemName ~= 'gloves' then
            local components = m.GetUnequippedPedClothItemComponents(pedModel, itemName)

            for i = 1, #components do
                local component = components[i]
                skin:SetComponentVariation(component[1], component[2], component[3])
                unequippedComponentsId[#unequippedComponentsId + 1] = component[1]
            end
        end
    end

    if IS_SERVER then
        SEED.Emit('clothe:unequipped', skin.parent, oldSkin, unequippedComponentsId, isProp)
    end
end

function m.ClothItemRemoved(itemName, skin, pedModel, componentsToSave)
    local clothItemData = m.ClothItems[itemName]
    if not clothItemData then
        return
    end

    if clothItemData.prop then
        if not IS_SERVER then
            skin:SetPropIndex(clothItemData.propId, -1, -1, false)
        end
    elseif clothItemData.outfit then
        for otherComponentItemName, otherComponentsToSave in pairs(componentsToSave) do
            if otherComponentItemName == 'gloves' or otherComponentItemName == 'top' then
                if otherComponentsToSave[1] == rageE.PedComponent.Torso then
                    skin:SetComponentVariation(otherComponentsToSave[1], otherComponentsToSave[2], otherComponentsToSave[3])
                end
            end

            if otherComponentItemName ~= 'gloves' then
                local components = m.GetUnequippedPedClothItemComponents(pedModel, otherComponentItemName)

                for i = 1, #components do
                    local component = components[i]
                    skin:SetComponentVariation(component[1], component[2], component[3])
                end
            end
        end
    else
        if itemName == 'gloves' or itemName == 'top' then
            local componentToSave = componentsToSave[1]
            if componentToSave[1] == rageE.PedComponent.Torso then
                skin:SetComponentVariation(componentToSave[1], componentToSave[2], componentToSave[3])
            end
        end

        if itemName ~= 'gloves' then
            local components = m.GetUnequippedPedClothItemComponents(pedModel, itemName)

            for i = 1, #components do
                local component = components[i]
                skin:SetComponentVariation(component[1], component[2], component[3])
            end
        end
    end
end

for itemName, clothItemData in pairs(m.ClothItems) do
    local itemOptions = {
        icon = clothItemData.icon,
        weight = clothItemData.weight or 0.1,
        description = clothItemData.description,
        category = 'clothes',
        isUnique = true,
        preventStaffGive = itemName ~= 'kevlar'
    }

    if itemName == 'bag' then
        itemOptions.addToLogString = function(invItem, item)
            return ('(%.1f kg)'):format(invItem.extra.w or 0.0)
        end

        itemOptions.canAdd = function(inventory, contentInventory)
            if not inventory.parent or type(inventory.parent) ~= 'Character' then
                return true, nil
            end

            return not contentInventory:HasItem(itemName), i18n('items_clothes_already_bag')
        end
    elseif itemName == 'kevlar' then
        itemOptions.canAdd = function(inventory, contentInventory)
            if not inventory.parent or type(inventory.parent) ~= 'Character' then
                return true, nil
            end

            return contentInventory:CountUniqueItems(itemName) < 2, i18n('items_clothes_kevlar_limit')
        end

        itemOptions.getDefaultExtra = function(inventory, invItem)
            if not inventory.parent or type(inventory.parent) ~= 'Character' then
                return {}
            end

            local pedModel = inventory.parent.skin?.model or `mp_m_freemode_01`

            local extra = {
                p = pedModel,
                _v = 1,
                fh = 0x4F174E3D,
                dur = 100
            }

            if pedModel == `mp_f_freemode_01` then
                extra.h = 0x5BC3B99B
            end

            return extra
        end
    elseif itemName == 'gadget_parachute' then
        itemOptions.preventStaffGive = false
        itemOptions.canAdd = function(inventory, contentInventory)
            if not inventory.parent or type(inventory.parent) ~= 'Character' then
                return true, nil
            end

            return not contentInventory:HasItem(itemName), i18n('items_clothes_already_parachute')
        end

        itemOptions.getDefaultExtra = function(inventory)
            if not inventory.parent or type(inventory.parent) ~= 'Character' then
                return {}
            end

            local pedModel = inventory.parent.skin?.model or `mp_m_freemode_01`
            local extra = {
                p = pedModel,
                _v = 1,
                fh = -1453261730,
                sailTint = 14
            }

            if pedModel == `mp_f_freemode_01` then
                extra.fh = -1033056
            end

            return extra
        end
    end

    SEED.RegisterItem(itemName, clothItemData.label, itemOptions)
end