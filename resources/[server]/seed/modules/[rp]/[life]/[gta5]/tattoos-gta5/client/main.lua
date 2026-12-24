--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("tattoos-gta5")

local items = Modules.Get("items")

m.ERRORS = {
    [0x1] = "not_enough_money",
    [0x2] = "tattoos_already_owned",
    [0x3] = "tattoos_none_owned",
    [0x4] = "generic_error"
}

local tattoosCollectionsCounter = 0
local tattoosCollectionsFactions = {}

local BODY_PART_CLOTHES <const> = {
    torso = { "torso", "undershirt", "torso2", "accessory", "bag", "kevlar" },
    head = { "accessory", "mask", "head", "eyes", "ears" },
    armLeft = { "torso", "undershirt", "torso2" },
    armRight = { "torso", "undershirt", "torso2" },
    legLeft = { "legs", "shoes" },
    legRight = { "legs", "shoes" }
}

local function removeClothes(bodyPart)
    local model = CPlayer.GetModel()
    local unequippedPedComponents = items.GetUnequippedPedComponents(model)

    local torso = unequippedPedComponents[rageE.PedComponent.Torso]
    local legs = unequippedPedComponents[rageE.PedComponent.Legs]
    local shoes = unequippedPedComponents[rageE.PedComponent.Shoes]
    local undershirt = unequippedPedComponents[rageE.PedComponent.Undershirt]
    local torso2 = unequippedPedComponents[rageE.PedComponent.Torso2]
    local accessory = unequippedPedComponents[rageE.PedComponent.Accessory]
    local bag = unequippedPedComponents[rageE.PedComponent.Bag]
    local kevlar = unequippedPedComponents[rageE.PedComponent.Kevlar]
    local mask = unequippedPedComponents[rageE.PedComponent.Mask]

    local clothes = {
        mask = mask[1],
        maskTexture = mask[2],
        head = -1,
        eyes = -1,
        ears = -1,
        torso = torso[1],
        torsoTexture = torso[2],
        legs = legs[1],
        legsTexture = legs[2],
        shoes = shoes[1],
        shoesTexture = shoes[2],
        undershirt = undershirt[1],
        undershirtTexture = undershirt[2],
        torso2 = torso2[1],
        torso2Texture = torso2[2],
        accessory = accessory[1],
        accessoryTexture = accessory[2],
        bag = bag[1],
        bagTexture = bag[2],
        kevlar = kevlar[1],
        kevlarTexture = kevlar[2]
    }

    if bodyPart then
        local partialClothes = {}

        for _, key in ipairs(BODY_PART_CLOTHES[bodyPart]) do
            partialClothes[key] = clothes[key]
            partialClothes[key .. "Texture"] = clothes[key .. "Texture"]
        end

        clothes = partialClothes
    end

    CPlayer.ApplyPartialSkin(clothes)
end

local function getClothes()
    return CPlayer.GetPartialSkin({
        "torso", "torsoTexture",
        "legs", "legsTexture",
        "shoes", "shoesTexture",
        "undershirt", "undershirtTexture",
        "torso2", "torso2Texture",
        "accessory", "accessoryTexture",
        "bag", "bagTexture",
        "kevlar", "kevlarTexture",
        "mask", "maskTexture",
        "head", "headTexture",
        "eyes", "eyesTexture",
        "ears", "earsTexture"
    })
end

local function isTattooInPlayerTattoos(collectionHash, preset, playerTattoos)
    collectionHash = normalizeHash(collectionHash)
    preset = normalizeHash(preset)

    for i = 1, #playerTattoos do
        local tattoo = playerTattoos[i]
        if tattoo.collectionHash == collectionHash and tattoo.nameHash == preset then
            return true
        end
    end

    return false
end

local function getTattooGroupFromLabel(pedModel, label, updateGroup)
    if updateGroup == `crewLogo` or updateGroup == `hairOverlay` or updateGroup == `torsoDecal` then
        return m.eTattooGroup.INVALID
    end

	if m.TattooGroupByUpdateGroup[updateGroup] then
        return m.TattooGroupByUpdateGroup[updateGroup]
    end

    local tattooGroupByLabel = m.TattooGroupByLabel[label]
    if tattooGroupByLabel then
        if type(tattooGroupByLabel) == 'table' then
            if tattooGroupByLabel[pedModel] then
                return tattooGroupByLabel[pedModel]
            end

            if tattooGroupByLabel[`DEFAULT`] then
                return tattooGroupByLabel[`DEFAULT`]
            end
        else
            return tattooGroupByLabel
        end
    end

    if m.TattooGroupByLegacyUpdateGroup[updateGroup] then
        return m.TattooGroupByLegacyUpdateGroup[updateGroup]
    end

	if updateGroup == 0 and label ~= nil and label ~= "" then
		return m.eTattooGroup.INVALID
	end

	if updateGroup == `rank` then
        return m.eTattooGroup.INVALID
	end

    return m.eTattooGroup.INVALID
end

local function getTattoosCollections(pedDecorationFaction)
    local tattoosCollections = tattoosCollectionsFactions[pedDecorationFaction]
    if tattoosCollections then
        return tattoosCollections
    end

    tattoosCollections = {}
    tattoosCollectionsFactions[pedDecorationFaction] = tattoosCollections

    for i = 0, GetNumTattooShopDlcItems(pedDecorationFaction) - 1 do
        local _, tattooShopDlcItem = GAME.GetTattooShopDlcItemData(pedDecorationFaction, i)

        if m.IsTattooShopDlcItemValid(tattooShopDlcItem) then
            local collectionHash = tattooShopDlcItem.collection
            if not tattoosCollections[collectionHash] then
                tattoosCollectionsCounter = tattoosCollectionsCounter + 1
                tattoosCollections[collectionHash] = {
                    idx = tattoosCollectionsCounter,
                    tattoos = {}
                }
            end

            local tattoos = tattoosCollections[collectionHash].tattoos
            tattoos[#tattoos + 1] = {
                preset = tattooShopDlcItem.preset,
                cost = tattooShopDlcItem.cost,
                facing = tattooShopDlcItem.facing,
                label = tattooShopDlcItem.label,
                updateGroup = tattooShopDlcItem.updateGroup
            }
        end
    end

    return tattoosCollections
end

local CREW_EMBLEM_TATTOOS <const> = {
    [`MP_Male_Crew_Tat_000` & 0xFFFFFFFF] = true,
    [`MP_Male_Crew_Tat_001` & 0xFFFFFFFF] = true,
    [`MP_Female_Crew_Tat_000` & 0xFFFFFFFF] = true,
    [`MP_Female_Crew_Tat_001` & 0xFFFFFFFF] = true,
}

function m.IsTattooShopDlcItemValid(item)
    local updateGroup = item.updateGroup

    if updateGroup == 0 or
        updateGroup == `crewLogo` or
        updateGroup == `hairOverlay` or
        updateGroup == `torsoDecal` or
        updateGroup == `rank`
    then
        return false
    end

    if CREW_EMBLEM_TATTOOS[item.preset & 0xFFFFFFFF] then
        return false
    end

    if not item.label or item.label == '' then
        return false
    end

    return true
end


m.RemoveClothes = removeClothes
m.GetClothes = getClothes
m.IsTattooInPlayerTattoos = isTattooInPlayerTattoos
m.GetTattoosCollections = getTattoosCollections
m.GetTattooGroupFromLabel = getTattooGroupFromLabel

local eTattooBodyPart = {
    TORSO = "torso",
    HEAD = "head",
    ARM_LEFT = "armLeft",
    ARM_RIGHT = "armRight",
    LEG_LEFT = "legLeft",
    LEG_RIGHT = "legRight"
}

local TattooBodyParts = {
    { key = eTattooBodyPart.TORSO, label = "layouts.words.torso" },
    { key = eTattooBodyPart.HEAD, label = "layouts.words.head" },
    { key = eTattooBodyPart.ARM_LEFT, label = "tattoos_body_part_arm_left" },
    { key = eTattooBodyPart.ARM_RIGHT, label = "tattoos_body_part_arm_right" },
    { key = eTattooBodyPart.LEG_LEFT, label = "tattoos_body_part_leg_left" },
    { key = eTattooBodyPart.LEG_RIGHT, label = "tattoos_body_part_leg_right" }
}

local function bodyPartFromGroupName(groupName)
    if groupName:find("^ARM_LEFT") or groupName == "HAND_LEFT" then
        return eTattooBodyPart.ARM_LEFT
    end

    if groupName:find("^ARM_RIGHT") or groupName == "HAND_RIGHT" then
        return eTattooBodyPart.ARM_RIGHT
    end

    if groupName:find("^LEG_LEFT") or groupName == "FOOT_LEFT" then
        return eTattooBodyPart.LEG_LEFT
    end

    if groupName:find("^LEG_RIGHT") or groupName == "FOOT_RIGHT" then
        return eTattooBodyPart.LEG_RIGHT
    end

    if groupName == "FACE" or groupName:find("^HEAD") or groupName:find("^NECK") then
        return eTattooBodyPart.HEAD
    end

    if groupName:find("^BACK") or groupName:find("^CHEST") or groupName:find("^TORSO") or groupName:find("^STOMACH") then
        return eTattooBodyPart.TORSO
    end

    return nil
end

local CAM_HEADING_RULES <const> = {
    { "BACK", 180.0 },
    { "TRICEP", 180.0 },
    { "ELBOW", 180.0 },
    { "CALF", 180.0 },
    { "FRONT", 0.0 },
    { "KNEE", 0.0 },
    { "BICEP", 0.0 },
    { "INNER", 0.0 },
    { "^CHEST", 0.0 },
    { "^STOMACH", 0.0 },
    { "LEFT", 90.0 },
    { "RIGHT", -90.0 }
}

local function camHeadingFromGroupName(groupName)
    for i = 1, #CAM_HEADING_RULES do
        if groupName:find(CAM_HEADING_RULES[i][1]) then
            return CAM_HEADING_RULES[i][2]
        end
    end

    return 0.0
end

local CAM_BONE_RULES <const> = {
    { "^FOOT", "SKEL_%sFoot", 0.0 },
    { "ANKLE", "SKEL_%sFoot", 0.0 },
    { "KNEE", "SKEL_%sCalf", 0.0 },
    { "CALF", "SKEL_%sCalf", -0.20 },
    { "^LEG.*LOWER", "SKEL_%sCalf", -0.20 },
    { "^LEG.*UPPER", "SKEL_%sThigh", -0.20 },
    { "^LEG.*FULL", "SKEL_%sCalf", 0.0 },
    { "^HAND", "SKEL_%sHand", 0.0 },
    { "WRIST", "SKEL_%sHand", 0.0 },
    { "ELBOW", "SKEL_%sForearm", 0.0 },
    { "^ARM.*LOWER", "SKEL_%sForearm", -0.10 },
    { "^ARM.*FULL", "SKEL_%sForearm", 0.0 },
    { "SHOULDER", "SKEL_%sUpperArm", 0.0 },
    { "^STOMACH", "SKEL_Spine1", 0.0 },
    { "^BACK_LOWER", "SKEL_Spine1", 0.0 },
    { "^NECK", "SKEL_Neck_1", 0.0 }
}

local function camBoneFromGroupName(groupName)
    local side <const> = groupName:find("LEFT") and "L_" or "R_"

    for i = 1, #CAM_BONE_RULES do
        local rule <const> = CAM_BONE_RULES[i]
        if groupName:find(rule[1]) then
            return rageE.PedBoneTag[rule[2]:format(side)], rule[3]
        end
    end

    return nil, nil
end

local TattooBodyPartByGroup = {}
local TattooCamByGroup = {}

for groupName, group in pairs(m.eTattooGroup) do
    if group >= 0 and group < m.eTattooGroup.MAX then
        local bodyPart = bodyPartFromGroupName(groupName)
        if bodyPart then
            TattooBodyPartByGroup[group] = bodyPart
            local bone, zOffset = camBoneFromGroupName(groupName)
            TattooCamByGroup[group] = { heading = camHeadingFromGroupName(groupName), bone = bone, zOffset = zOffset }
        end
    end
end

m.eTattooBodyPart = eTattooBodyPart
m.TattooBodyParts = TattooBodyParts
m.TattooBodyPartByGroup = TattooBodyPartByGroup
m.TattooCamByGroup = TattooCamByGroup
