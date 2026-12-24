--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not MATCH_PROJECT('rp:ninja') then
    return
end

local m = iAm('shop')

m:OnNet("applySkin", function(components, props)
    local player = CPlayer
    local ped = player.Ped
    
    for i = 1, #components do
        local component = components[i]
        if not IsPedComponentVariationValid(component.componentId, component.drawableId, component.textureId or 0) then
            goto continueComponent
        end

        local drawableNum = GetNumberOfPedDrawableVariations(ped, component.componentId)
        if drawableNum == 0 or component.drawableId >= drawableNum then
            goto continueComponent
        end

        local textureNum = GetNumberOfPedTextureVariations(ped, component.componentId, component.drawableId)
        if textureNum == 0 or component.textureId >= textureNum then
            goto continueComponent
        end

        player.SetPedComponentVariation(component.componentId, component.drawableId, component.textureId or 0, component.paletteId or 0, true)
        ::continueComponent::
    end

    for i = 1, #props do
        local prop = props[i]
        local drawableNum = GetNumberOfPedPropDrawableVariations(ped, prop.propId)
        if drawableNum == 0 or prop.drawableId >= drawableNum then
            goto continueProp
        end

        local textureNum = GetNumberOfPedPropTextureVariations(ped, prop.propId, prop.drawableId)
        if textureNum == 0 or prop.textureId >= textureNum then
            goto continueProp
        end

        player.SetPedPropIndex(prop.propId, prop.drawableId, prop.textureId or 0, true)
        
        ::continueProp::
    end
end)

m:OnNet("applySkinComponent", function(componentId, drawableId, textureId, paletteId)
    CPlayer.SetPedComponentVariation(componentId, drawableId, textureId, paletteId, true)
end)