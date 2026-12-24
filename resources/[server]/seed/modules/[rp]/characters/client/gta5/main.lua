--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("characters")

m.faceFeatures = nil
m.maleParents = nil
m.femaleParents = nil
m.maleParentsList = {}
m.femaleParentsList = {}

function m.ShouldHideCategory(categoryInfo)
    if categoryInfo.isDisabled == true then
        return true
    end

    if not categoryInfo.hideIfEmpty then
        return false
    end

    for slotId = categoryInfo.start, categoryInfo.limit do
        if m.GetPlayableCharacter(slotId) then
            return false
        end
    end

    if categoryInfo.isPedCharacters then
        return next(m.PedSlots) == nil
    end

    return not (categoryInfo.isExtraCharacters and m.extraCharacterSlots > 0)
end

m:OnStart(function()
    m.faceFeatures = Utils.LoadJsonFile(CURRENT_RESOURCE, "shared/data/gta5/face_features.json")
    m.maleParents, m.femaleParents = GAME.GetPedsFreemodeParents(true)

    for i = 1, #m.maleParents, 1 do
        m.maleParentsList[#m.maleParentsList + 1] = GetLabelText(m.maleParents[i].gxtName)
    end

    for i = 1, #m.femaleParents, 1 do
        m.femaleParentsList[#m.femaleParentsList + 1] = GetLabelText(m.femaleParents[i].gxtName)
    end

    for _, ipl in ipairs(m:CFG().SelectionScene.instanceIpls) do
        RemoveIpl(ipl)
    end
end)
