--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local OutfitPreview = m.OutfitPreview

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
    rageE.PedComponent.Torso2,
}

local CLOTHING_PROPS <const> = {
    rageE.PedProp.Head,
    rageE.PedProp.Eyes,
    rageE.PedProp.Ears,
    rageE.PedProp.LeftWrist,
    rageE.PedProp.RightWrist,
}

local DISTANCE <const> = 3.0
local LIMITS_TIMEOUT_MS <const> = 5000

local current = nil
local isRunning = false

local function previewCoords()
    return m.EditorFreeCam:GetCoords() + m.EditorFreeCam:GetForwardVector() * DISTANCE
end

local function previewHeading()
    return (m.EditorFreeCam:GetYaw() + 180.0) % 360
end

local function deleteEntity(state)
    if state and state.entity then
        GAME.DeleteEntity(state.entity)
        state.entity = nil
    end
end

local function spawnEntity(state)
    local entity = GAME.SpawnPed(state.hash, previewCoords(), previewHeading(), false, true)
    if not entity or not DoesEntityExist(entity) then
        return
    end

    SetPedHeadBlendData(entity, 0, 0, 0, 0, 0, 0, 0.5, 0.5, 0.0, false)
    SetBlockingOfNonTemporaryEvents(entity, true)
    SetEntityCollision(entity, false, false)
    SetEntityInvincible(entity, true)
    FreezeEntityPosition(entity, true)

    state.entity = entity
end

local function applyOutfit(ped, outfit)
    for i = 1, #CLOTHING_COMPONENTS do
        SetPedComponentVariation(ped, CLOTHING_COMPONENTS[i], 0, 0, 0)
    end

    ClearAllPedProps(ped)

    for _, slot in ipairs(outfit.components or {}) do
        local drawable, texture = slot.drawable, slot.texture

        if slot.hash then
            local shopComponent = GAME.GetShopPedComponent(joaat(slot.hash))

            drawable, texture = shopComponent.drawable, shopComponent.texture
        end

        SetPedComponentVariation(ped, slot.id, drawable, texture, 0)
    end

    for _, slot in ipairs(outfit.props or {}) do
        SetPedPropIndex(ped, slot.id, slot.drawable, slot.texture, true)
    end
end

local function startLoop()
    if isRunning then
        return
    end

    isRunning = true

    m:ThreadNow(function()
        local active = nil

        local ok, err = pcall(function()
            while current do
                if active ~= current then
                    if active and active.hash == current.hash and active.entity then
                        current.entity = active.entity
                        active.entity = nil
                    else
                        deleteEntity(active)
                    end
                end

                active = current

                if not active.entity then
                    if not HasModelLoaded(active.hash) then
                        RequestModel(active.hash)
                        goto continue
                    end

                    spawnEntity(active)
                elseif active.applied ~= active.outfit then
                    applyOutfit(active.entity, active.outfit)
                    active.applied = active.outfit
                else
                    local coords = previewCoords()

                    SetEntityCoordsNoOffset(active.entity, coords.x, coords.y, coords.z, false, false, false)
                    SetEntityHeading(active.entity, previewHeading())
                end

                ::continue::
                Wait(0)
            end
        end)

        deleteEntity(active)
        isRunning = false

        assert(ok, err)
    end)
end

function OutfitPreview.Show(owner, model, outfit)
    local hash = (type(model) == 'string' and joaat(model) or tonumber(model) or 0) & 0xFFFFFFFF

    if not IsModelInCdimage(hash) then
        OutfitPreview.Hide(owner)
        return
    end

    current = { owner = owner, hash = hash, outfit = outfit or { components = {}, props = {} } }

    startLoop()
end

function OutfitPreview.Hide(owner)
    if current and current.owner == owner then
        current = nil
    end
end

local function slotLimits(ped, slots, worn, countDrawables, countTextures)
    local wornById = {}

    for _, slot in ipairs(worn or {}) do
        wornById[slot.id] = slot.drawable
    end

    local limits = {}

    for i = 1, #slots do
        local id = slots[i]
        local drawable = wornById[id] or 0

        limits[i] = { id = id, drawables = countDrawables(ped, id), textures = drawable >= 0 and countTextures(ped, id, drawable) or 0 }
    end

    return limits
end

function OutfitPreview.GetLimits(model, outfit)
    local hash = (type(model) == 'string' and joaat(model) or tonumber(model) or 0) & 0xFFFFFFFF
    local deadline = GetGameTimer() + LIMITS_TIMEOUT_MS

    while not (current and current.hash == hash and current.entity) do
        if GetGameTimer() > deadline then
            return nil
        end

        Wait(50)
    end

    local ped = current.entity

    outfit = outfit or {}

    return {
        components = slotLimits(ped, CLOTHING_COMPONENTS, outfit.components, GetNumberOfPedDrawableVariations, GetNumberOfPedTextureVariations),
        props = slotLimits(ped, CLOTHING_PROPS, outfit.props, GetNumberOfPedPropDrawableVariations, GetNumberOfPedPropTextureVariations),
    }
end

function OutfitPreview.ReadPed(ped)
    local outfit = { components = {}, props = {} }

    for i = 1, #CLOTHING_COMPONENTS do
        local id = CLOTHING_COMPONENTS[i]

        outfit.components[i] = { id = id, drawable = GetPedDrawableVariation(ped, id), texture = GetPedTextureVariation(ped, id) }
    end

    for i = 1, #CLOTHING_PROPS do
        local id = CLOTHING_PROPS[i]
        local drawable = GetPedPropIndex(ped, id)

        if drawable >= 0 then
            outfit.props[#outfit.props + 1] = { id = id, drawable = drawable, texture = GetPedPropTextureIndex(ped, id) }
        end
    end

    return outfit
end
