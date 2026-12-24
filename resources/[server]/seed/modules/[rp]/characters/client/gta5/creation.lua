--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if MATCH_PROJECT("rp:ninja") then
    return
end

local m = iAm("characters")

local ui = Modules.Get("ui")

local screenshot = Modules.Get("screenshot")

local worldEditorMod = Modules.Get('world-editor')

local inventory = Modules.Get('inventory')

local banking = Modules.Get('banking-gta5')

local IS_RP_PROJECT <const> = MATCH_PROJECT("rp:*")

local BODY_CAM_ZOOM <const> = 1.9
local BODY_CAM_OFFSET <const> = -0.13
local FACE_CAM_ZOOM <const> = 0.6
local FACE_CAM_OFFSET <const> = 0.65
local APPEARANCE_CAM_ZOOM <const> = 0.5
local APPEARANCE_CAM_SIDE_OFFSET <const> = 0.42
local PHOTO_CAM_ZOOM <const> = 0.6
local PHOTO_CAM_OFFSET <const> = 0.65
local PHOTO_WIDTH <const> = 384
local PHOTO_HEIGHT <const> = 512
local PHOTO_CAPTURE_HEIGHT <const> = 0.5
local PHOTO_PAN_MS <const> = 900
local PHOTO_BACKDROP_FADE_MS <const> = 400
local PHOTO_BACKDROP_DISTANCE <const> = 1.2
local PHOTO_BACKDROP_SIZE <const> = 200.0
local PHOTO_BACKDROP_COLOUR <const> = { r = 245, g = 241, b = 233 }
local PHOTO_LIGHT_DISTANCE <const> = 1.0
local PHOTO_LIGHT_HEIGHT <const> = 0.25
local PHOTO_LIGHT_RANGE <const> = 3.0
local PHOTO_LIGHT_INTENSITY <const> = 2.0
local PHOTO_LIGHT_COLOUR <const> = { r = 255, g = 250, b = 240 }
local PHOTO_SETTLE_MS <const> = 750
local PHOTO_FADE_OUT_MS <const> = 2500
local PHOTO_NATIVE_FADE_PEEK_MS <const> = 250
local PHOTO_START_TIMEOUT_MS <const> = 3000
local PHOTO_TIMEOUT_MS <const> = 15000
local MODEL_REVEAL_TIMEOUT_MS <const> = 1500
local PHOTO_UPLOAD_URL <const> = "https://fmapi.net/api/image"
local PHOTO_UPLOAD_TOKEN <const> = "kFL6y6vdyu1Zs6Pwsj2nYAlHuGDi17CH"

local PARENT_IMAGE_URL <const> = "https://cdn.slanting.io/global/unityrp/appearance/parents%s/%d.webp"
local ROCKSTAR_PARENT_IDS <const> = { [0] = true }

local MALE_MODEL <const> = `mp_m_freemode_01`
local FEMALE_MODEL <const> = `mp_f_freemode_01`

local PED_SLOT_SKIPPED_STEPS <const> = { 2, 3, 4, 5 }
local OUTFIT_STEP <const> = 5
local SURGERY_FIRST_STEP <const> = 2
local SURGERY_SKIPPED_STEPS <const> = { 1, 4, 5 }
local SURGERY_HEAD_KEYS <const> = { "mother", "father", "shapeMix", "skinMix" }

local DEFAULT_HAIR_STYLE <const> = 4
local DEFAULT_HAIR_COLOR <const> = 3
local DEFAULT_EYEBROWS_STYLE <const> = 0

local OVERLAY_NONE_ID <const> = 255
local OPACITY_STEPS <const> = 10
local EYE_COLOR_NUM <const> = 32

local HAIR_PALETTE <const> = "hair"
local HAIR_OVERLAY_PALETTE <const> = "hair_overlay"
local MAKEUP_PALETTE <const> = "makeup"
local BLUSH_PALETTE <const> = "blush"
local LIPSTICK_PALETTE <const> = "lipstick"

local OVERLAY_CATEGORIES <const> = {
    eyebrows = {
        key = "eyebrows",
        label = i18nU("eyebrows"),
        overlay = rageE.PedOverlay.Eyebrows,
        imageFolder = "eyebrows",
        styleLabel = i18n("characters_eyebrows_style"),
        itemFormat = "characters_eyebrows_item",
        noneLabel = i18nU("none"),
        colorLabel = i18n("eyebrow_color"),
        palette = HAIR_OVERLAY_PALETTE
    },
    facialHair = {
        key = "facialHair",
        label = i18nU("facial_hair"),
        overlay = rageE.PedOverlay.FacialHair,
        imageFolder = "beard",
        styleLabel = i18n("characters_facial_hair_style"),
        itemFormat = "characters_facial_hair_item",
        noneLabel = i18nU("none_f"),
        colorLabel = i18n("characters_facial_hair_color"),
        palette = HAIR_OVERLAY_PALETTE
    },
    makeup = {
        key = "makeup",
        label = i18nU("makeup"),
        overlay = rageE.PedOverlay.Makeup,
        styleLabel = i18n("characters_makeup_style"),
        itemFormat = "characters_makeup_item",
        noneLabel = i18nU("none"),
        colorLabel = i18n("characters_makeup_color"),
        palette = MAKEUP_PALETTE
    },
    blush = {
        key = "blush",
        label = i18n("layouts.words.blush"),
        overlay = rageE.PedOverlay.Blush,
        styleLabel = i18n("characters_blush_style"),
        itemFormat = "characters_blush_item",
        noneLabel = i18nU("none"),
        colorLabel = i18n("characters_blush_color"),
        palette = BLUSH_PALETTE
    },
    lipstick = {
        key = "lipstick",
        label = i18nU("lipstick"),
        overlay = rageE.PedOverlay.Lipstick,
        styleLabel = i18n("characters_lipstick_style"),
        itemFormat = "characters_lipstick_item",
        noneLabel = i18nU("none"),
        colorLabel = i18n("characters_lipstick_color"),
        palette = LIPSTICK_PALETTE
    }
}

local SKIN_OVERLAYS <const> = {
    { key = "complexion", label = i18nU("complexion"),                    overlay = rageE.PedOverlay.Complexion, itemFormat = "characters_complexion_item",          noneLabel = i18nU("none") },
    { key = "ageing",     label = i18n("signs_of_ageing"), overlay = rageE.PedOverlay.Ageing,     itemFormat = "characters_ageing_item", noneLabel = i18nU("none") },
    { key = "sunDamage",  label = i18n("sun_damage"),        overlay = rageE.PedOverlay.SunDamage,  itemFormat = "characters_sun_damage_item",         noneLabel = i18nU("none") },
    { key = "blemishes",  label = i18n("characters_blemishes"),            overlay = rageE.PedOverlay.Blemishes,  itemFormat = "characters_blemishes_item",   noneLabel = i18nU("none_f") },
    { key = "freckles",   label = i18n("characters_freckles"),          overlay = rageE.PedOverlay.Freckles,   itemFormat = "characters_freckles_item",         noneLabel = i18nU("none_f") }
}

local session = nil

local FIRST_ADDON_HEAD <const> = 46

local function getParents(parents, names)
    local list, listed = {}, {}

    for i = 1, #parents do
        local parent <const> = parents[i]
        listed[parent.id] = true

        if not ROCKSTAR_PARENT_IDS[parent.id] then
            list[#list + 1] = {
                id = parent.id,
                name = names[i],
                image = PARENT_IMAGE_URL:format(parent.gxtName:find("Female_", 1, true) and "_female" or "", parent.id)
            }
        end
    end

    for id = FIRST_ADDON_HEAD, GetNumberOfPedDrawableVariations(CPlayer().Ped, 0) - 1 do
        if not listed[id] then
            list[#list + 1] = {
                id = id,
                name = ("%s %d"):format(i18n("layouts.words.face"), id - FIRST_ADDON_HEAD + 1),
                image = PARENT_IMAGE_URL:format("_female", id)
            }
        end
    end

    return list
end

local function padFromGrid(value, isY)
    local pad = value * 2.0 - 1.0
    return isY and -pad or pad
end

local function morphFromPad(value, isY)
    local morph = math.max(-1.0, math.min(1.0, value + 0.0))
    return isY and -morph or morph
end

local function buildFaceFeatures()
    local features = {}

    for i = 1, #m.faceFeatures do
        local faceFeature = m.faceFeatures[i]
        local presets = {}

        for j = 1, #faceFeature.presets do
            local preset = faceFeature.presets[j]
            presets[j] = {
                id = j - 1,
                label = i18n("characterCreation.faceFeatures." .. preset.gxtName),
                x = faceFeature.idX and padFromGrid(preset.x) or nil,
                y = faceFeature.idY and padFromGrid(preset.y, true) or nil
            }
        end

        features[i] = { id = i, label = i18n("characterCreation.faceFeatures." .. faceFeature.gxtName), presets = presets, current = session.face[i] }
    end

    return features
end

local function buildOutfitCollections()
    session.outfitCollections = m.GetCreationOutfitCollections(session.model)

    local collections = {}

    for i, collection in ipairs(session.outfitCollections) do
        local outfits = {}

        for j, outfit in ipairs(collection.outfits) do
            outfits[j] = {
                id = j,
                label = outfit.label,
                description = "",
                isDefault = outfit.isDefault == true
            }
        end

        collections[i] = { id = i, label = collection.label, outfits = outfits }
    end

    return collections
end

local function buildPalette(count, getRgb, isAvailable)
    local colors = {}

    for i = 0, count - 1 do
        if not isAvailable or isAvailable(i) then
            local r, g, b = getRgb(i)
            colors[#colors + 1] = {
                id = i,
                label = i18n("characters_color_item", i + 1),
                color = ("#%02X%02X%02X"):format(r, g, b)
            }
        end
    end

    return colors
end

local function buildOverlayItems(overlay, itemFormat, noneLabel)
    local list = { { id = OVERLAY_NONE_ID, label = noneLabel } }

    for i = 0, GetPedHeadOverlayNum(overlay) - 1 do
        list[#list + 1] = { id = i, label = i18n(itemFormat, i + 1) }
    end

    return list
end

local function buildOpacityItems()
    local list = {}

    for i = 0, OPACITY_STEPS do
        list[i + 1] = { id = i, label = ("%d %%"):format(i * (100 // OPACITY_STEPS)) }
    end

    return list
end

local function hairShopHash(ped, drawableId)
    local hash = GAME.GetHashNameForComponent(ped, rageE.PedComponent.Hair, drawableId, 0)
    if not hash or hash == 0 then
        hash = GAME.GetFakeHashNameForComponent(ped, rageE.PedComponent.Hair, drawableId, 0)
    end

    return (hash and hash ~= 0) and hash or nil
end

local function buildHairItems(ped)
    local model = GetEntityModel(ped)
    local list = {}

    for i = 0, GetNumberOfPedDrawableVariations(ped, rageE.PedComponent.Hair) - 1 do
        local name = GAME.GetComponentVariationName(model, rageE.PedComponent.Hair, i)
        list[#list + 1] = { id = i, label = (name and name ~= "NULL") and name or i18n("characters_hair_item", i + 1), hash = hairShopHash(ped, i) }
    end

    return list
end

local function buildEyeColorItems()
    local list = {}

    for i = 0, EYE_COLOR_NUM - 1 do
        list[i + 1] = { id = i, label = i18n("characters_color_item", i + 1) }
    end

    return list
end

local function buildHairCategory(ped)
    local state = session.appearance.hair

    if not CPlayer.IsPedFreemode() then
        return {
            key = "hair",
            label = i18n("hairstyle"),
            sections = {
                { key = "style", type = "items-list", label = i18n("haircut"), items = buildHairItems(ped), selectedId = state.style }
            }
        }
    end

    return {
        key = "hair",
        label = i18n("hairstyle"),
        sections = {
            { key = "style",     type = "images-grid",  label = i18n("haircut"),    imageFolder = "hair",   items = buildHairItems(ped), selectedId = state.style },
            { key = "color",     type = "color-picker", label = i18n("characters_hair_color"), palette = HAIR_PALETTE, selectedId = state.color },
            { key = "highlight", type = "color-picker", label = i18n("highlights"),             palette = HAIR_PALETTE, selectedId = state.highlight }
        }
    }
end

local function buildOverlayCategory(category)
    local state = session.appearance[category.key]

    return {
        key = category.key,
        label = category.label,
        sections = {
            {
                key = "style",
                type = category.imageFolder and "images-grid" or "items-list",
                label = category.styleLabel,
                imageFolder = category.imageFolder,
                items = buildOverlayItems(category.overlay, category.itemFormat, category.noneLabel),
                selectedId = state.style
            },
            { key = "opacity", type = "items-list",   label = i18n("intensity"),         items = buildOpacityItems(), selectedId = state.opacity },
            { key = "color",   type = "color-picker", label = category.colorLabel, palette = category.palette,  selectedId = state.color }
        }
    }
end

local function buildSkinCategory()
    local sections = {}

    for i = 1, #SKIN_OVERLAYS do
        local skin = SKIN_OVERLAYS[i]

        sections[i] = {
            key = skin.key,
            type = "items-list",
            label = skin.label,
            items = buildOverlayItems(skin.overlay, skin.itemFormat, skin.noneLabel),
            selectedId = session.appearance.skin[skin.key]
        }
    end

    return { key = "skin", label = i18n("characters_skin"), sections = sections }
end

local function buildEyesCategory()
    return {
        key = "eyes",
        label = i18n("eye_color"),
        sections = {
            { key = "color", type = "items-list", label = i18n("eye_color"), items = buildEyeColorItems(), selectedId = session.appearance.eyes.color }
        }
    }
end

local function buildAppearance()
    local ped = CPlayer().Ped

    if not CPlayer.IsPedFreemode() then
        return {
            gender = session.gender,
            palettes = {},
            categories = { buildHairCategory(ped) }
        }
    end

    return {
        gender = session.gender,
        palettes = {
            [HAIR_PALETTE] = buildPalette(GetNumHairColors(), GetHairRgbColor, IsPedHairColorValid),
            [MAKEUP_PALETTE] = buildPalette(GetNumMakeupColors(), GetMakeupRgbColor),
            [BLUSH_PALETTE] = buildPalette(GetNumMakeupColors(), GetMakeupRgbColor, IsPedBlushColorValid),
            [LIPSTICK_PALETTE] = buildPalette(GetNumMakeupColors(), GetMakeupRgbColor, IsPedLipstickColorValid)
        },
        categories = {
            buildHairCategory(ped),
            buildOverlayCategory(OVERLAY_CATEGORIES.eyebrows),
            buildOverlayCategory(OVERLAY_CATEGORIES.facialHair),
            buildSkinCategory(),
            buildEyesCategory(),
            buildOverlayCategory(OVERLAY_CATEGORIES.makeup),
            buildOverlayCategory(OVERLAY_CATEGORIES.blush),
            buildOverlayCategory(OVERLAY_CATEGORIES.lipstick)
        }
    }
end

local function readAppearanceFromPed()
    local ped = CPlayer().Ped

    if not CPlayer.IsPedFreemode() then
        return { hair = { style = GetPedDrawableVariation(ped, rageE.PedComponent.Hair), color = 0, highlight = 0 } }
    end

    local appearance = {
        hair = {
            style = GetPedDrawableVariation(ped, rageE.PedComponent.Hair),
            color = CPlayer.GetPedHairColor() or 0,
            highlight = CPlayer.GetPedHairHighlightColor() or 0
        },
        skin = {},
        eyes = { color = CPlayer.GetPedEyeColor() or 0 }
    }

    for key, category in pairs(OVERLAY_CATEGORIES) do
        local overlay = CPlayer.GetPedHeadOverlay(category.overlay, true)

        appearance[key] = {
            style = overlay.value,
            opacity = overlay.value ~= OVERLAY_NONE_ID and math.floor((overlay.opacity or 1.0) * OPACITY_STEPS + 0.5) or OPACITY_STEPS,
            color = overlay.firstColor or 0
        }
    end

    for i = 1, #SKIN_OVERLAYS do
        local skin = SKIN_OVERLAYS[i]
        appearance.skin[skin.key] = CPlayer.GetPedHeadOverlay(skin.overlay, true).value
    end

    return appearance
end

local function readFaceFromPed()
    local face = {}

    for id = 1, #m.faceFeatures do
        local faceFeature = m.faceFeatures[id]

        face[id] = {
            x = faceFeature.idX and CPlayer.GetPedFaceFeature(faceFeature.idX) or nil,
            y = faceFeature.idY and -CPlayer.GetPedFaceFeature(faceFeature.idY) or nil
        }
    end

    return face
end

local function applyHairCategory()
    local state = session.appearance.hair

    CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, state.style, 0, 0)

    if CPlayer.IsPedFreemode() then
        CPlayer.SetPedHairColor(state.color, state.highlight, true)
    end
end

local function applyOverlayCategory(category)
    local state = session.appearance[category.key]
    local opacity = state.style ~= OVERLAY_NONE_ID and (state.opacity / OPACITY_STEPS) or 0.0

    CPlayer.SetPedHeadOverlay(category.overlay, state.style, opacity, true)
    CPlayer.SetPedHeadOverlayColor(category.overlay, state.color, 0, true)
end

local function applySkinCategory()
    for i = 1, #SKIN_OVERLAYS do
        local skin = SKIN_OVERLAYS[i]
        local value = session.appearance.skin[skin.key]

        CPlayer.SetPedHeadOverlay(skin.overlay, value, value ~= OVERLAY_NONE_ID and 1.0 or 0.0, true)
    end
end

local function applyEyesCategory()
    CPlayer.SetPedEyeColor(session.appearance.eyes.color, true)
end

local function clampAppearance()
    local ped = CPlayer().Ped
    local appearance = session.appearance

    if appearance.hair.style >= GetNumberOfPedDrawableVariations(ped, rageE.PedComponent.Hair) then
        appearance.hair.style = 0
    end

    for key, category in pairs(OVERLAY_CATEGORIES) do
        local state = appearance[key]

        if state.style ~= OVERLAY_NONE_ID and state.style >= GetPedHeadOverlayNum(category.overlay) then
            state.style = OVERLAY_NONE_ID
        end
    end

    for i = 1, #SKIN_OVERLAYS do
        local skin = SKIN_OVERLAYS[i]

        if appearance.skin[skin.key] ~= OVERLAY_NONE_ID and appearance.skin[skin.key] >= GetPedHeadOverlayNum(skin.overlay) then
            appearance.skin[skin.key] = OVERLAY_NONE_ID
        end
    end
end

local function applyAppearance()
    applyHairCategory()

    for _, category in pairs(OVERLAY_CATEGORIES) do
        applyOverlayCategory(category)
    end

    applySkinCategory()
    applyEyesCategory()
end

local function applyDna()
    local dna = session.dna
    local shapeMix = ((dna.heredity or 0) + 1.0) / 2.0
    local skinMix = ((dna.skinTone or 0) + 1.0) / 2.0

    CPlayer.SetPedHead(dna.mother, dna.father, shapeMix, skinMix, true)
end

local function applyFaceAxes(faceFeature, x, y)
    if faceFeature.idX and x ~= nil then
        CPlayer.SetPedFaceFeature(faceFeature.idX, morphFromPad(x))
    end
    if faceFeature.idY and y ~= nil then
        CPlayer.SetPedFaceFeature(faceFeature.idY, morphFromPad(y, true))
    end
end

local function applyFace()
    for id, axis in pairs(session.face) do
        local faceFeature = m.faceFeatures[id]
        if faceFeature then
            applyFaceAxes(faceFeature, axis.x, axis.y)
        end
    end
end

local function applyOutfit()
    local selection = session.outfit
    if selection == nil then
        return
    end

    local collection = session.outfitCollections and session.outfitCollections[selection.collectionId]
    local outfit = collection and collection.outfits[selection.outfitId]
    if not outfit then
        return
    end

    m.ApplyCreationOutfit(outfit)
end

local function refreshOutfit()
    if session.isSurgery or not CPlayer.IsPedFreemode() then
        return
    end

    if session.step == OUTFIT_STEP then
        applyOutfit()
    else
        m.StripCreationOutfit()
    end
end

local function isoToFrDate(iso)
    if type(iso) ~= "string" then
        return ""
    end

    local year, month, day = iso:match("^(%d+)-(%d+)-(%d+)$")
    if not year then
        return iso
    end

    return ("%s/%s/%s"):format(day, month, year)
end

local birthplaceIdToPob = {
    [1] = E.POB.LosSantos,
    [2] = E.POB.SandyShores,
    [3] = E.POB.PaletoBay,
    [4] = E.POB.CayoPerico,
}

local function birthplaceToPob(id)
    return birthplaceIdToPob[id] or E.POB_DEFAULT
end

local function revealPed()
    local ped <const> = CPlayer().Ped
    local timeout <const> = GetGameTimer() + MODEL_REVEAL_TIMEOUT_MS

    while GetGameTimer() < timeout and ((CPlayer.IsPedFreemode() and not HasPedHeadBlendFinished(ped)) or not HaveAllStreamingRequestsCompleted(ped)) do
        Wait(0)
    end

    SetEntityVisible(ped, true, false)
end

local function changeModel(model)
    if model == session.model then
        return
    end

    session.model = model
    CPlayer.SetModel(model, true, true)
    SetEntityVisible(CPlayer().Ped, false, false)
    GAME.FreezePlayer(true, true)

    applyDna()
    applyFace()
    clampAppearance()
    applyAppearance()
    refreshOutfit()

    ui.vueUi:SendMessage({
        action = "characterCreation_setAssets",
        appearance = buildAppearance(),
        outfitCollections = buildOutfitCollections()
    })

    revealPed()
end

local function applyIdentity(update)
    local field = update.field

    if field == "gender" then
        if session.pedSlot then
            return
        end

        session.gender = update.value
        changeModel(update.value == "female" and FEMALE_MODEL or MALE_MODEL)
    elseif IS_RP_PROJECT then
        if field == "firstName" then
            session.characterData.firstname = update.value
        elseif field == "lastName" then
            session.characterData.lastname = update.value
        elseif field == "birthDate" then
            session.characterData.dob = isoToFrDate(update.value)
        elseif field == "height" then
            session.characterData.height = tonumber(update.value) or 0
        elseif field == "birthplaceId" then
            session.characterData.pob = birthplaceToPob(update.value)
        end
    end
end

local function storeDna(update)
    if update.field == "father" then
        session.dna.father = update.value
    elseif update.field == "mother" then
        session.dna.mother = update.value
    elseif update.field == "heredity" then
        session.dna.heredity = update.value or 0
    elseif update.field == "skinTone" then
        session.dna.skinTone = update.value or 0
    end
end

local function applyFaceField(update)
    local faceFeature = m.faceFeatures[update.id]
    if not faceFeature then
        return
    end

    applyFaceAxes(faceFeature, update.x, update.y)

    session.face[update.id] = { x = update.x, y = update.y }
end

local function storeAppearanceField(update)
    local state = session.appearance[update.categoryKey]

    if not state or state[update.sectionKey] == nil or update.value == nil then
        return nil
    end

    state[update.sectionKey] = update.value

    return update.categoryKey
end

local function applyAppearanceCategory(categoryKey)
    if categoryKey == "hair" then
        applyHairCategory()
    elseif categoryKey == "skin" then
        applySkinCategory()
    elseif categoryKey == "eyes" then
        applyEyesCategory()
    else
        applyOverlayCategory(OVERLAY_CATEGORIES[categoryKey])
    end
end

local function onUpdateFields(data)
    if not session then
        return
    end

    session.touched = session.touched or data.dna ~= nil or data.faceFeatures ~= nil

    if data.identity and not session.isSurgery then
        for i = 1, #data.identity do
            applyIdentity(data.identity[i])
        end
    end

    if data.dna then
        for i = 1, #data.dna do
            storeDna(data.dna[i])
        end
        applyDna()
    end

    if data.faceFeatures then
        for i = 1, #data.faceFeatures do
            applyFaceField(data.faceFeatures[i])
        end
    end

    if data.appearance then
        local touched = {}

        for i = 1, #data.appearance do
            local categoryKey = storeAppearanceField(data.appearance[i])
            if categoryKey then
                touched[categoryKey] = true
            end
        end

        for categoryKey in pairs(touched) do
            applyAppearanceCategory(categoryKey)
        end
    end

    if data.outfit and data.outfit.outfitId ~= nil and not session.isSurgery then
        session.outfit = { collectionId = data.outfit.collectionId, outfitId = data.outfit.outfitId }
        refreshOutfit()
    end
end

local function readSurgeryFromPed()
    local head <const> = CPlayer.GetPedHead()

    session.dna = { father = head.fatherId, mother = head.motherId, heredity = head.shapeMix * 2.0 - 1.0, skinTone = head.skinMix * 2.0 - 1.0 }
    session.face = readFaceFromPed()
    session.appearance = readAppearanceFromPed()
end

local function openInterface(init, stepId, camZoom, camOffset)
    init.action = "charCreation:init"
    init.parents = {
        father = getParents(m.maleParents, m.maleParentsList),
        mother = getParents(m.femaleParents, m.femaleParentsList)
    }
    init.faceFeatures = buildFaceFeatures()
    init.maxBirthYear = m.MaxBirthYear

    ui.vueUi:Focus(true, false)

    m.SetInterfaceVisible("characterCreation", true)
    ui.vueUi:SendMessage({ action = "charCreation:setCurrentStepId", stepId = stepId })
    ui.vueUi:SendMessage(init)

    m.CreateSkinCam(camZoom, camOffset)
end

function m.OpenCreation(slotId, surgeryCharacter, pedSlot)
    local skin <const> = surgeryCharacter and surgeryCharacter.skin
    local characterData = { slotId = slotId }

    if IS_RP_PROJECT then
        characterData.firstname = ""
        characterData.lastname = ""
        characterData.dob = "01/01/2000"
        characterData.height = 0
        characterData.pob = E.POB_DEFAULT
    end

    session = {
        slotId = slotId,
        isSurgery = skin ~= nil,
        gender = "male",
        pedSlot = pedSlot ~= nil,
        model = skin and skin.model or pedSlot and GetHashKey(pedSlot.model) or MALE_MODEL,
        dna = { father = nil, mother = nil, heredity = 0, skinTone = 0 },
        face = {},
        appearance = nil,
        outfit = nil,
        step = skin and SURGERY_FIRST_STEP or 1,
        characterData = characterData
    }

    session.gender = session.model == FEMALE_MODEL and "female" or "male"

    CPlayer.SetModel(session.model, true, true)
    GAME.FreezePlayer(true, true)

    if skin then
        CPlayer.ApplySkin(skin, true)
        m.HideFaceGear()
        readSurgeryFromPed()
    elseif pedSlot then
        SetPedDefaultComponentVariation(CPlayer().Ped)
        session.appearance = readAppearanceFromPed()
        revealPed()
    else
        session.appearance = readAppearanceFromPed()

        local appearance <const> = session.appearance

        appearance.hair.style = DEFAULT_HAIR_STYLE
        appearance.hair.color = DEFAULT_HAIR_COLOR
        appearance.hair.highlight = DEFAULT_HAIR_COLOR
        appearance.eyebrows.style = DEFAULT_EYEBROWS_STYLE
        appearance.eyebrows.color = DEFAULT_HAIR_COLOR

        applyAppearance()
        refreshOutfit()
    end

    ui.SendHud({ action = "showHudComponent", id = ui.HudComponent.HELP_CONTROLS })

    if skin then
        openInterface({
            skippedSteps = SURGERY_SKIPPED_STEPS,
            surgery = { dna = session.dna }
        }, SURGERY_FIRST_STEP, FACE_CAM_ZOOM, FACE_CAM_OFFSET)
        return
    end

    if pedSlot then
        openInterface({
            skippedSteps = PED_SLOT_SKIPPED_STEPS,
            pedSlot = { label = pedSlot.label }
        }, 1, BODY_CAM_ZOOM, BODY_CAM_OFFSET)
        return
    end

    openInterface({
        appearance = buildAppearance(),
        outfitCollections = buildOutfitCollections(),
        skippedSteps = {}
    }, 1, BODY_CAM_ZOOM, BODY_CAM_OFFSET)
end

function m.OpenSurgery(world)
    if (session and session.world) or not CPlayer.IsPedFreemode() then
        return false
    end

    local current <const> = {
        isSurgery = true,
        world = world,
        model = CPlayer.GetModel(),
        face = {},
        step = SURGERY_FIRST_STEP,
        original = { head = CPlayer.GetPartialSkin(SURGERY_HEAD_KEYS), face = CPlayer.GetPartialSkinByType("faceFeature") }
    }

    session = current

    m.HideFaceGear()
    readSurgeryFromPed()

    inventory.SetInventoryOpenable(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    m:ThreadNow(function()
        while session == current do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            Wait(0)
        end
    end)

    openInterface({
        skippedSteps = SURGERY_SKIPPED_STEPS,
        surgery = { dna = current.dna, shop = { price = world.price, coupon = world.coupon } }
    }, SURGERY_FIRST_STEP, FACE_CAM_ZOOM, FACE_CAM_OFFSET)

    if world.price and banking then
        banking.GetPersonalBankAccounts(function(bankAccounts, selectedBankId)
            ui.vueUi:SendMessage({ action = "charCreation_setBankAccounts", bankAccounts = bankAccounts, selectedBankId = selectedBankId })
        end)
    end

    return true
end

local function startPhotoSet()
    local camCoords <const> = GetFinalRenderedCamCoord()
    local headCoords <const> = GetPedBoneCoords(CPlayer().Ped, rageE.PedBoneTag.SKEL_Head, 0.0, 0.0, 0.0)
    local toHead <const> = headCoords - camCoords

    local forward <const> = Utils.Math.NormalizeVector(vec3(toHead.x, toHead.y, 0.0))
    local half <const> = PHOTO_BACKDROP_SIZE * 0.5
    local right <const> = vec3(-forward.y, forward.x, 0.0) * half
    local up <const> = vec3(0.0, 0.0, half)
    local centre <const> = headCoords + forward * PHOTO_BACKDROP_DISTANCE

    local bottomLeft <const> = centre - right - up
    local bottomRight <const> = centre + right - up
    local topRight <const> = centre + right + up
    local topLeft <const> = centre - right + up

    local lightCoords <const> = headCoords - forward * PHOTO_LIGHT_DISTANCE + vec3(0.0, 0.0, PHOTO_LIGHT_HEIGHT)

    local startedAt <const> = GetGameTimer()
    local drawing = true

    m:ThreadNow(function()
        local colour <const> = PHOTO_BACKDROP_COLOUR
        local lightColour <const> = PHOTO_LIGHT_COLOUR
        local faces <const> = { { bottomLeft, bottomRight, topRight }, { bottomLeft, topRight, topLeft } }

        while drawing do
            local progress <const> = math.min((GetGameTimer() - startedAt) / PHOTO_BACKDROP_FADE_MS, 1.0)
            local alpha <const> = math.floor(255 * m.Smoothstep(progress))

            for _, face in ipairs(faces) do
                DrawPoly(face[1].x, face[1].y, face[1].z, face[2].x, face[2].y, face[2].z, face[3].x, face[3].y, face[3].z, colour.r, colour.g, colour.b, alpha)
                DrawPoly(face[3].x, face[3].y, face[3].z, face[2].x, face[2].y, face[2].z, face[1].x, face[1].y, face[1].z, colour.r, colour.g, colour.b, alpha)
            end

            DrawLightWithRange(
                lightCoords.x, lightCoords.y, lightCoords.z,
                lightColour.r, lightColour.g, lightColour.b,
                PHOTO_LIGHT_RANGE, PHOTO_LIGHT_INTENSITY * progress
            )

            Wait(0)
        end
    end)

    return function()
        drawing = false
    end
end

local function captureIdentityPhoto()
    if not screenshot or not IS_RP_PROJECT then
        return nil, function() end
    end

    local ped <const> = CPlayer().Ped

    screenshot.HoldPedStill(ped, true)

    m.UpdateSkinCam(PHOTO_CAM_ZOOM, PHOTO_CAM_OFFSET, PHOTO_PAN_MS, true)
    Wait(PHOTO_PAN_MS)

    local stopPhotoSet <const> = startPhotoSet()
    Wait(PHOTO_BACKDROP_FADE_MS + PHOTO_SETTLE_MS)

    local nativeFade <const> = IsScreenFadedOut()
    if nativeFade then
        SEED.DoScreenFadeIn(PHOTO_NATIVE_FADE_PEEK_MS)
        Wait(PHOTO_NATIVE_FADE_PEEK_MS + 100)
    end

    local photoUrl = nil
    local started, done = false, false

    screenshot.RequestScreenshotUpload(PHOTO_UPLOAD_URL, "image", {
        encoding = "jpg",
        quality = 0.9,
        width = PHOTO_WIDTH,
        height = PHOTO_HEIGHT,
        autoCapture = { sizeMultiplier = PHOTO_CAPTURE_HEIGHT, aspectRatio = PHOTO_WIDTH / PHOTO_HEIGHT },
        headers = { Authorization = PHOTO_UPLOAD_TOKEN }
    }, function(url, _, isStartEvent)
        if done then
            return
        end

        if isStartEvent then
            started = true

            GAME.LoadingPrompt(i18n("uploading"), rageE.LoadingIconSymbols.LOADING_ICON_SPINNER)
            return
        end

        photoUrl = url
        done = true
    end)

    local startTimeout = GetGameTimer() + PHOTO_START_TIMEOUT_MS
    local timeout = GetGameTimer() + PHOTO_TIMEOUT_MS
    while not done and GetGameTimer() < (started and timeout or startTimeout) do
        Wait(0)
    end

    done = true
    GAME.LoadingPromptHide()

    if nativeFade then
        SEED.DoScreenFadeOut(PHOTO_NATIVE_FADE_PEEK_MS)
        Wait(PHOTO_NATIVE_FADE_PEEK_MS)
    end

    return photoUrl, function()
        stopPhotoSet()
        screenshot.HoldPedStill(ped, false)
    end
end

local function confirmCreation()
    local characterData = session.characterData

    if IS_RP_PROJECT then
        if characterData.firstname == "" then
            GAME.Notification(i18n("character_invalid_firstname"), nil, nil, 6)
            return
        elseif characterData.lastname == "" then
            GAME.Notification(i18n("character_invalid_lastname"), nil, nil, 6)
            return
        elseif not m.IsDobValid(characterData.dob, m.MaxBirthYear) then
            GAME.Notification(i18n("character_invalid_dob"), nil, nil, 6)
            return
        elseif not characterData.height or characterData.height <= 0 then
            GAME.Notification(i18n("character_invalid_height"), nil, nil, 6)
            return
        end
    end

    if CPlayer.IsPedFreemode() then
        applyOutfit()
    end

    ui.HoldUntilSpawned()

    m:ThreadNow(function()
        m.SetInterfaceVisible("characterCreation", false)
        m.HideSkinCamHints()
        ui.vueUi:Unfocus()

        SEED.DoScreenFadeOut(PHOTO_FADE_OUT_MS)
        Wait(PHOTO_FADE_OUT_MS)

        local photoUrl, endPhotoSet = captureIdentityPhoto()
        endPhotoSet()

        m.DeleteSkinCam()
        m.ClearSelectionScene()

        GAME.LoadingPrompt(i18n("validation_pending"), rageE.LoadingIconSymbols.LOADING_ICON_SPINNER)
        m:EmitServer("createCharacter", characterData, CPlayer().Skin, photoUrl)

        if worldEditorMod then
            worldEditorMod.DropPendingEvents()
        end
    end)
end

local function backToSelection()
    m.SetInterfaceVisible("characterCreation", false)

    SEED.DoScreenFadeOut(300)
    Wait(300)

    m.RestoreFaceGear()
    m.DeleteSkinCam()
    m.StartIdle()
    session = nil

    CPlayer.SetModel(GlobalCFG.DefaultPed, false, true)

    m.ReturnToSelection()

    SEED.DoScreenFadeIn(300)
end

m:OnNet("createCharacter:error", function()
    GAME.LoadingPromptHide()
    backToSelection()
    ui.vueUi:Focus(true, false)
end)

local function confirmSurgery()
    m:ThreadNow(function()
        local slotId <const> = session.slotId
        local skin <const> = CPlayer().Skin

        m.SetInterfaceVisible("characterCreation", false)
        m.HideSkinCamHints()
        ui.vueUi:Unfocus()

        SEED.DoScreenFadeOut(PHOTO_FADE_OUT_MS)
        Wait(PHOTO_FADE_OUT_MS)

        local photoUrl, endPhotoSet = captureIdentityPhoto()
        endPhotoSet()

        local applied <const> = promise.new()

        m:EmitServerCb("applySurgery", function(success)
            applied:resolve(success)
        end, slotId, {
            head = skin.head,
            faceFeatures = skin.faceFeatures
        }, photoUrl)

        m.RestoreFaceGear()
        m.DeleteSkinCam()
        m.ClearSelectionScene()

        GAME.LoadingPrompt(i18n("validation_pending"), rageE.LoadingIconSymbols.LOADING_ICON_SPINNER)

        if not Citizen.Await(applied) then
            GAME.Notification(i18n("characters_surgery_unavailable"), nil, nil, 6)
        end

        m:EmitServer("selectCharacter", slotId)

        if worldEditorMod then
            worldEditorMod.DropPendingEvents()
        end
    end)
end

local function closeWorldSurgery(applied)
    local world <const>, original <const> = session.world, session.original
    session = nil

    m.SetInterfaceVisible("characterCreation", false)
    ui.vueUi:Unfocus()
    m.DeleteSkinCam(true)

    if not applied then
        CPlayer.ApplyPartialSkin(original.head)
        CPlayer.ApplyPartialSkin(original.face)
    end

    m.RestoreFaceGear()

    inventory.SetInventoryOpenable(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    world.onClose(applied)
end

local function confirmWorldSurgery(data, cb)
    local current <const> = session

    if current.paying then
        cb({ success = false })
        return
    end

    if not current.touched then
        GAME.Notification(i18n("you_didn_t_make_a_choice"))
        cb({ success = false })
        return
    end

    local skin <const> = CPlayer().Skin

    current.paying = true

    current.world.onConfirm({ head = skin.head, faceFeatures = skin.faceFeatures }, data.paymentMethod, function(success)
        current.paying = false
        cb({ success = success })

        if success then
            closeWorldSurgery(true)
        end
    end)
end

local function withSession(receiver)
    return function(data, cb)
        if not session then
            cb({})
            return
        end

        receiver(data, cb)
    end
end

m.RegisterUiReceivers({
    ["characterCreaction_updateFields"] = function(data, cb)
        onUpdateFields(data)
        cb({})
    end,

    ["charCreation:setCurrentStepId"] = withSession(function(data, cb)
        session.step = data.stepId
        refreshOutfit()

        if data.stepId == 4 then
            m.UpdateSkinCam(APPEARANCE_CAM_ZOOM, FACE_CAM_OFFSET, nil, false, APPEARANCE_CAM_SIDE_OFFSET)
        elseif data.stepId == 2 or data.stepId == 3 then
            m.UpdateSkinCam(FACE_CAM_ZOOM, FACE_CAM_OFFSET)
        else
            m.UpdateSkinCam(BODY_CAM_ZOOM, BODY_CAM_OFFSET)
        end
        cb({})
    end),

    ["charCreation:confirm"] = withSession(function(data, cb)
        if session.world then
            confirmWorldSurgery(data, cb)
            return
        end

        cb({})

        if session.isSurgery then
            confirmSurgery()
        else
            confirmCreation()
        end
    end),

    ["charCreation:back"] = withSession(function(_, cb)
        cb({})

        if not session.world then
            backToSelection()
        elseif not session.paying then
            closeWorldSurgery(false)
        end
    end)
})
