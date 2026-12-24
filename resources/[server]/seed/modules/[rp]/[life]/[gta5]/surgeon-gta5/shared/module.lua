--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('surgeon-gta5')

m.FreeSurgeryTokenItem = 'free_surgery_token'

SEED.RegisterItem(m.FreeSurgeryTokenItem, i18n('free_surgery_token'), {
    category = 'other',
    weight = 0,
    icon = m.FreeSurgeryTokenItem,
    description = i18n('items_free_surgery_token_desc'),
    isUnique = true,
    canRemove = false
})

function m.ApplySkinUpdates(character, skinUpdates)
    if skinUpdates.head then
        character.skin:SetHead(skinUpdates.head.motherId, skinUpdates.head.fatherId, skinUpdates.head.shapeMix, skinUpdates.head.skinMix)
    end

    if skinUpdates.faceFeatures then
        for index, scale in pairs(skinUpdates.faceFeatures) do
            character.skin:SetFaceFeature(index, scale)
        end
    end
end
