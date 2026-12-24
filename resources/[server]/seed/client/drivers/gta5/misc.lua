--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function GTA5.GetPedDrawableDlcName(ped, componentId, drawableId)
    local collection = GetPedCollectionNameFromDrawable(ped, componentId, drawableId)
    return collection == "" and "basegame" or collection
end

function GTA5.GetPedDrawableDlcUniqueId(ped, componentId, drawableId)
    local dlcName = GTA5.GetPedDrawableDlcName(ped, componentId, drawableId)

    local dlcDrawableId = GetPedCollectionLocalIndexFromDrawable(ped, componentId, drawableId)
    if dlcDrawableId == -1 then
        return nil
    end

    return ("%s:%d"):format(dlcName, dlcDrawableId)
end

function GTA5.GetPedDrawableFromDlcUniqueId(ped, componentId, dlcString)
    local dlcStringParts = Utils.String.Split(dlcString, ":")
    local dlcId, dlcDrawableId = dlcStringParts[1] ~= "basegame" and dlcStringParts[1] or "", dlcStringParts[2]
    return GetPedDrawableGlobalIndexFromCollection(ped, componentId, dlcId, tonumber(dlcDrawableId))
end

function GTA5.GetPedPropFromDlcUniqueId(ped, propId, dlcString)
    local dlcStringParts = Utils.String.Split(dlcString, ":")
    local dlcId, dlcPropId = dlcStringParts[1] ~= "basegame" and dlcStringParts[1] or "", dlcStringParts[2]
    return GetPedPropGlobalIndexFromCollection(ped, propId, dlcId, tonumber(dlcPropId))
end

function GTA5.ResolveOutfitValue(ped, isProp, slotId, value)
    if type(value) ~= "string" then
        return value
    end

    local globalId = isProp and GTA5.GetPedPropFromDlcUniqueId(ped, slotId, value) or GTA5.GetPedDrawableFromDlcUniqueId(ped, slotId, value)
    if not globalId or globalId < 0 then
        return nil
    end

    return globalId
end
