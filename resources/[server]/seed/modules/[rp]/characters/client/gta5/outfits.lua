--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("characters")
local items = Modules.Get("items")

local FACE_GEAR_COMPONENTS <const> = {
    rageE.PedComponent.Mask,
    rageE.PedComponent.Accessory
}

local FACE_GEAR_PROPS <const> = {
    rageE.PedProp.Head,
    rageE.PedProp.Eyes,
    rageE.PedProp.Ears
}

local faceGearSkin = nil

function m.GetCreationOutfitCollections(model)
    local p = promise.new()

    m:TriggerServerCallback("getCreationOutfitCollections", function(collections)
        p:resolve(collections)
    end, model)

    return Citizen.Await(p)
end

local CLOTHING_COMPONENTS <const> = {
    rageE.PedComponent.Mask,
    rageE.PedComponent.Torso,
    rageE.PedComponent.Legs,
    rageE.PedComponent.Bag,
    rageE.PedComponent.Shoes,
    rageE.PedComponent.Accessory,
    rageE.PedComponent.Undershirt,
    rageE.PedComponent.Kevlar,
    rageE.PedComponent.Decal,
    rageE.PedComponent.Torso2
}

local CLOTHING_PROPS <const> = {
    rageE.PedProp.Head,
    rageE.PedProp.Eyes,
    rageE.PedProp.Ears,
    rageE.PedProp.LeftWrist,
    rageE.PedProp.RightWrist
}

local function clearClothing()
    for i = 1, #CLOTHING_COMPONENTS do
        CPlayer.SetPedComponentVariation(CLOTHING_COMPONENTS[i], 0, 0, nil)
    end

    for i = 1, #CLOTHING_PROPS do
        CPlayer.SetPedPropIndex(CLOTHING_PROPS[i], -1, nil, nil)
    end
end

function m.HideFaceGear()
    if faceGearSkin then
        return
    end

    local skinIds <const> = {}

    for _, componentId in ipairs(FACE_GEAR_COMPONENTS) do
        for _, skinId in ipairs(CPlayer.GetPartialSkinIdsFromComponentId(componentId)) do
            skinIds[#skinIds + 1] = skinId
        end
    end

    for _, propId in ipairs(FACE_GEAR_PROPS) do
        for _, skinId in ipairs(CPlayer.GetPartialSkinIdsFromPropId(propId)) do
            skinIds[#skinIds + 1] = skinId
        end
    end

    faceGearSkin = CPlayer.GetPartialSkin(skinIds, true)

    local model <const> = CPlayer.GetModel()

    for _, componentId in ipairs(FACE_GEAR_COMPONENTS) do
        local bare <const> = items.GetUnequippedPedComponent(model, componentId)
        CPlayer.SetPedComponentVariation(componentId, bare and bare[1] or 0, bare and bare[2] or 0, nil, true)
    end

    for _, propId in ipairs(FACE_GEAR_PROPS) do
        CPlayer.SetPedPropIndex(propId, -1, 0, false, true)
    end

    if CPlayer.IsPedFreemode() then
        CPlayer.AdaptFaceToMask(0)
    end
end

function m.RestoreFaceGear()
    local gear <const> = faceGearSkin
    if not gear then
        return
    end

    faceGearSkin = nil

    if gear.mask ~= nil and CPlayer.IsPedFreemode() then
        CPlayer.AdaptFaceToMask(gear.mask)
    end

    CPlayer.ApplyPartialSkin(gear, true)
end

function m.StripCreationOutfit()
    clearClothing()

    local unequipped <const> = items.GetUnequippedPedComponents(CPlayer.GetModel())
    for componentId, component in pairs(unequipped or {}) do
        CPlayer.SetPedComponentVariation(componentId, component[1], component[2] or 0, nil)
    end
end

function m.ApplyCreationOutfit(outfit)
    clearClothing()

    for _, slot in ipairs(outfit.outfit.components or {}) do
        local drawable, texture = slot.drawable, slot.texture

        if slot.hash then
            local shopComponent = GAME.GetShopPedComponent(joaat(slot.hash))

            drawable, texture = shopComponent.drawable, shopComponent.texture
        end

        CPlayer.SetPedComponentVariation(slot.id, drawable, texture, nil)
    end

    for _, slot in ipairs(outfit.outfit.props or {}) do
        CPlayer.SetPedPropIndex(slot.id, slot.drawable, slot.texture, true)
    end
end
