--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CSkin = SEED.Classes.CSkin

function CSkin.New(model, head, faceFeatures, headOverlays, components, props, extra, decorations)
    assert(type(model) == "number", "CSkin.New expects 'model' as a 'number'")

    local self = CSkin.NewInstance()

    self.model = model
    self.head = head or {}
    self.faceFeatures = faceFeatures or {}
    self.headOverlays = headOverlays or {}
    self.components = components or {}
    self.props = props or {}
    self.extra = extra or {}
    self.decorations = decorations or {}

    return self
end

function CSkin:SetComponentVariation(componentId, drawableId, textureId, paletteId)
    componentId = tonumber(componentId)
    if componentId < 0 or componentId > (rageE.PedComponentNUM - 1) then
        return
    end

    local componentKey = tostring(componentId)
    if not componentKey then
        return
    end

    if componentId == rageE.PedComponent.Mask then
        CPlayer.AdaptFaceToMask(drawableId)
    end

    if paletteId and (paletteId < 0 or paletteId > 3) then
        return
    end

    local playerSkinComponents = self.components
    local playerSkinComponent = playerSkinComponents[componentKey]

    if not playerSkinComponent then
        playerSkinComponent = {}
        playerSkinComponents[componentKey] = playerSkinComponent
    end

    if drawableId then
        playerSkinComponent.drawable = drawableId
    end

    if textureId then
        playerSkinComponent.texture = textureId
    end

    if paletteId then
        playerSkinComponent.palette = paletteId
    end

    CPlayer.PatchPartialSkins("component", componentId, drawableId, textureId, paletteId)
end

function CSkin:SetPropIndex(propId, drawableId, textureId, attach)
    propId = tonumber(propId)
    if propId < 0 or propId > (rageE.PedPropNUM - 1) then
        return
    end

    local propKey = tostring(propId)
    if not propKey then
        return
    end

    if drawableId and drawableId == -1 then
        textureId, attach = -1, false
    end

    local playerSkinProps = self.props
    local playerSkinProp = playerSkinProps[propKey]

    if not playerSkinProp then
        playerSkinProp = {}
        playerSkinProps[propKey] = playerSkinProp
    end

    if drawableId then
        playerSkinProp.drawable = drawableId
    end

    if textureId then
        playerSkinProp.texture = textureId
    end

    if attach then
        playerSkinProp.attach = attach
    end

    CPlayer.PatchPartialSkins("prop", propId, drawableId, textureId)
end

function CSkin:SetHead(motherId, fatherId, shapeMix, skinMix)
    local playerSkinHead = self.head

    if motherId then
        playerSkinHead.motherId = motherId
    end

    if fatherId then
        playerSkinHead.fatherId = fatherId
    end

    if shapeMix then
        playerSkinHead.shapeMix = shapeMix
    end

    if skinMix then
        playerSkinHead.skinMix = skinMix
    end
end

function CSkin:SetFaceFeature(featureIndex, featureScale)
    featureIndex = tonumber(featureIndex)
    if featureIndex < 0 or featureIndex > (rageE.FaceFeatureNUM - 1) then
        return
    end

    local featureKey = tostring(featureIndex)
    if not featureKey then
        return
    end

    self.faceFeatures[featureKey] = featureScale
end

function CSkin:SetHeadOverlay(overlayIndex, overlayValue, overlayOpacity)
    overlayIndex = tonumber(overlayIndex)
    if overlayIndex < 0 or overlayIndex > (rageE.PedOverlayNUM - 1) then
        return
    end

    local overlayKey = tostring(overlayIndex)
    if not overlayKey then
        return
    end

    local playerSkinHeadOverlays = self.headOverlays
    local playerSkinHeadOverlay = playerSkinHeadOverlays[overlayKey]

    if not playerSkinHeadOverlay then
        playerSkinHeadOverlay = {}
        playerSkinHeadOverlays[overlayKey] = playerSkinHeadOverlay
    end

    if overlayValue then
        playerSkinHeadOverlay.value = overlayValue
    end

    if overlayOpacity then
        playerSkinHeadOverlay.opacity = overlayOpacity + 0.0
    end
end

function CSkin:SetHeadOverlayColor(overlayIndex, firstColorId, secondColorId)
    overlayIndex = tonumber(overlayIndex)
    if overlayIndex < 0 or overlayIndex > (rageE.PedOverlayNUM - 1) then
        return
    end

    local overlayKey = tostring(overlayIndex)
    if not overlayKey then
        return
    end

    local playerSkinHeadOverlays = self.headOverlays
    local playerSkinHeadOverlay = playerSkinHeadOverlays[overlayKey]

    if not playerSkinHeadOverlay then
        playerSkinHeadOverlay = {}
        playerSkinHeadOverlays[overlayKey] = playerSkinHeadOverlay
    end

    if firstColorId then
        playerSkinHeadOverlay.firstColor = firstColorId
    end

    if secondColorId then
        playerSkinHeadOverlay.secondColor = secondColorId
    end
end

function CSkin:HasDecoration(collectionHash, nameHash)
    local decorations <const> = self.decorations

    for i = 1, #decorations do
        local decoration <const> = decorations[i]

        if decoration.collectionHash == collectionHash and decoration.nameHash == nameHash then
            return true
        end
    end

    return false
end

function CSkin:AddDecoration(collectionHash, nameHash)
    self.decorations[#self.decorations + 1] = {
        collectionHash = collectionHash,
        nameHash = nameHash
    }
end

function CSkin:RemoveDecoration(collectionHash, nameHash)
    for i = 1, #self.decorations do
        local decoration = self.decorations[i]

        if decoration.collectionHash == collectionHash and decoration.nameHash == nameHash then
            table.remove(self.decorations, i)
            break
        end
    end
end

function CSkin:RemoveDecorations()
    self.decorations = {}
end
