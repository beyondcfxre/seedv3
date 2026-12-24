--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("barbers-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")

local inventory = Modules.Get("inventory")

local items = Modules.Get("items")

local paymentGateway = Modules.Get("payment-gateway-gta5")

local banking = Modules.Get("banking-gta5")

local BC <const> = m.BarberComponent
local SECTIONS <const> = {
    hair = {
        label = "Coiffure",
        itemsLabel = "Coupe de cheveux",
        typeComponent = BC.HAIR_TYPE,
        colourComponent = BC.HAIR_COLOUR,
        secondColourComponent = BC.HAIR_HIGHLIGHT_COLOUR,
        typeField = "hair",
        colourField = "hairColor",
        secondColourField = "hairSecondColor",
    },
    beard = {
        label = "Barbe",
        itemsLabel = "Style de barbe",
        itemFormat = "Barbe %d",
        typePrice = CFG.BeardTypePrice,
        noneLabel = "Aucune",
        typeComponent = BC.BEARD_TYPE,
        colourComponent = BC.BEARD_COLOUR,
        typeField = "facialHair",
        colourField = "facialHairColor",
        overlay = rageE.PedOverlay.FacialHair,
        sizeComponent = BC.BEARD_SIZE,
        sizeField = "facialHairOpacity",
        sizePrice = CFG.BeardSizePrice,
    },
    eyebrows = {
        label = "Sourcils",
        itemsLabel = "Style de sourcils",
        itemFormat = "Sourcils %d",
        typePrice = CFG.EyebrowsTypePrice,
        noneLabel = "Aucun",
        typeComponent = BC.EYEBROWS_TYPE,
        colourComponent = BC.EYEBROWS_COLOUR,
        typeField = "eyebrows",
        colourField = "eyebrowsColor",
        overlay = rageE.PedOverlay.Eyebrows,
        sizeComponent = BC.EYEBROWS_SIZE,
        sizeField = "eyebrowsOpacity",
        sizePrice = CFG.EyebrowsSizePrice,
    },
    hairOverlay = {
        label = "Dégradé",
        itemsLabel = "Dégradé",
        typePrice = CFG.HairOverlayPrice,
        noneLabel = "Aucun",
        typeComponent = BC.HAIR_OVERLAY,
    },
}

local CAM_FOV_DEFAULT <const> = 45.0
local LOOK_SEND_DELAY <const> = 150

local isOpen = false
local session = {
    mode = "shop",
    zone = {},
    cam = 0,
    model = 0,
    basket = {},
    partialSkin = {},
    previewSection = "",
    previewColorSection = "",
    stopAnim = function() end,
    hasPaid = false,
    paying = false,
    closeAfterPayment = false,
    savedProp = { drawable = -1, texture = 0 },
    hairOverlays = {},
    activeOverlay = nil,
    activeOverlayIndex = 0,
    overlayPick = nil,
    withPrices = true,
}

local function sendLook()
    local current = session
    if current.lookTimeout then
        return
    end

    current.lookTimeout = SEED.SetTimeout(LOOK_SEND_DELAY, function()
        current.lookTimeout = nil

        if current.handlers then
            current.handlers.preview(current.look)
        end
    end)
end

local function setPedHair(drawableId)
    if session.look then
        session.look.hair = drawableId
        sendLook()
        return
    end

    CPlayer.SetPedComponentVariation(rageE.PedComponent.Hair, drawableId, 0, 0)
end

local function setPedHairColor(primary, secondary)
    if session.look then
        session.look.hairColor, session.look.hairSecondColor = primary, secondary
        sendLook()
        return
    end

    CPlayer.SetPedHairColor(primary, secondary, true)
end

local function setPedOverlay(section, value, opacity)
    if session.look then
        session.look[section.typeField] = value
        session.look[section.sizeField] = opacity
        sendLook()
        return
    end

    CPlayer.SetPedHeadOverlay(section.overlay, value, opacity)
end

local function setPedOverlayColor(section, colorId)
    if session.look then
        session.look[section.colourField] = colorId
        sendLook()
        return
    end

    CPlayer.SetPedHeadOverlayColor(section.overlay, colorId, 0, true)
end

local function buildColorSwatches()
    local swatches = {}
    for i = 0, GetNumHairColors() - 1 do
        if IsPedHairColorValid(i) then
            local r, g, b = GetHairRgbColor(i)
            swatches[#swatches + 1] = {
                id = i,
                label = ("Couleur %d"):format(i + 1),
                color = ("#%02X%02X%02X"):format(r, g, b),
            }
        end
    end

    return swatches
end

local SIZE_STEPS <const> = 10

local function originalSizeSteps(section)
    return math.floor((session.partialSkin[section.sizeField] or 1.0) * SIZE_STEPS + 0.5)
end

local function defaultSizeSteps(section)
    local typeInCart <const> = session.basket[section.typeComponent]
    if typeInCart ~= nil and typeInCart ~= session.partialSkin[section.typeField] then
        return SIZE_STEPS
    end

    return originalSizeSteps(section)
end

local function currentSizeSteps(section)
    local committed <const> = session.basket[section.sizeComponent]
    if committed ~= nil then
        return math.floor(committed * SIZE_STEPS + 0.5)
    end

    return defaultSizeSteps(section)
end

local function hairShopHash(ped, drawableId)
    local hash = GAME.GetHashNameForComponent(ped, rageE.PedComponent.Hair, drawableId, 0)
    if not hash or hash == 0 then
        hash = GAME.GetFakeHashNameForComponent(ped, rageE.PedComponent.Hair, drawableId, 0)
    end

    return (hash and hash ~= 0) and hash or nil
end

local function shownPrice(price)
    return session.withPrices and price or nil
end

local function buildSections(ped, isFreemode)
    local model = GetEntityModel(ped)
    local worn <const> = session.mode == "artist" and session.partialSkin or nil

    local hairItems = {}
    local hairCount = GetNumberOfPedDrawableVariations(ped, rageE.PedComponent.Hair)
    for i = 0, hairCount - 1 do
        local name = GAME.GetComponentVariationName(model, rageE.PedComponent.Hair, i, ped)
        hairItems[#hairItems + 1] = {
            id = i,
            label = (name and name ~= "NULL") and name or ("Coupe %d"):format(i + 1),
            price = shownPrice(m.GetHairTypePrice(model, i)),
            hash = isFreemode and hairShopHash(ped, i) or nil,
        }
    end

    local sections = {
        {
            key = "hair",
            label = SECTIONS.hair.label,
            itemsLabel = SECTIONS.hair.itemsLabel,
            selectedItemId = worn and worn.hair or GetPedDrawableVariation(ped, rageE.PedComponent.Hair),
            items = hairItems,
            colors = isFreemode and {
                selectedPrimaryId = worn and worn.hairColor or CPlayer.GetPedHairColor(),
                selectedSecondaryId = worn and worn.hairSecondColor or CPlayer.GetPedHairHighlightColor(),
            } or nil,
        },
    }

    if not isFreemode then
        return sections
    end

    if #session.hairOverlays > 0 then
        local section <const> = SECTIONS.hairOverlay
        local overlayItems = { { id = 0, label = section.noneLabel, price = shownPrice(section.typePrice) } }

        for i = 1, #session.hairOverlays do
            local labelText <const> = GetLabelText(session.hairOverlays[i].label)
            overlayItems[#overlayItems + 1] = {
                id = i,
                label = (labelText ~= "" and labelText ~= "NULL") and labelText or ("Dégradé %d"):format(i),
                price = shownPrice(section.typePrice),
            }
        end

        sections[#sections + 1] = {
            key = "hairOverlay",
            label = section.label,
            itemsLabel = section.itemsLabel,
            selectedItemId = session.activeOverlayIndex,
            items = overlayItems,
        }
    end

    for _, key in ipairs({ "beard", "eyebrows" }) do
        local section <const> = SECTIONS[key]
        local overlay <const> = worn and { value = worn[section.typeField], firstColor = worn[section.colourField] }
            or CPlayer.GetPedHeadOverlay(section.overlay, true)

        local items = { { id = 255, label = section.noneLabel, price = shownPrice(section.typePrice) } }
        for i = 0, GetPedHeadOverlayNum(section.overlay) - 1 do
            items[#items + 1] = { id = i, label = section.itemFormat:format(i + 1), price = shownPrice(section.typePrice) }
        end

        sections[#sections + 1] = {
            key = key,
            label = section.label,
            itemsLabel = section.itemsLabel,
            selectedItemId = overlay.value,
            items = items,
            colors = {
                selectedPrimaryId = overlay.firstColor,
            },
            size = {
                price = shownPrice(section.sizePrice),
                steps = SIZE_STEPS,
                value = currentSizeSteps(section),
                defaultValue = defaultSizeSteps(section),
            },
        }
    end

    return sections
end

local function buildCartItems()
    local basket = session.basket
    local model = session.model
    local items = {}

    if basket[BC.HAIR_TYPE] ~= nil then
        items[#items + 1] = { id = 1, label = "Coupe de cheveux", quantity = 1, price = m.GetHairTypePrice(model, basket[BC.HAIR_TYPE]) }
    end

    if basket[BC.HAIR_COLOUR] ~= nil then
        items[#items + 1] = { id = 2, label = "Couleur principale", quantity = 1, price = CFG.ColourPrice }
    end

    if basket[BC.HAIR_HIGHLIGHT_COLOUR] ~= nil then
        items[#items + 1] = { id = 3, label = "Couleur secondaire", quantity = 1, price = CFG.ColourPrice }
    end

    if basket[BC.HAIR_OVERLAY] ~= nil then
        items[#items + 1] = { id = 8, label = "Dégradé", quantity = 1, price = CFG.HairOverlayPrice }
    end

    if basket[BC.BEARD_TYPE] ~= nil then
        items[#items + 1] = { id = 4, label = "Barbe", quantity = 1, price = CFG.BeardTypePrice }
    end

    if basket[BC.BEARD_SIZE] ~= nil then
        items[#items + 1] = { id = 9, label = i18n("beard_size"), quantity = 1, price = CFG.BeardSizePrice }
    end

    if basket[BC.BEARD_COLOUR] ~= nil then
        items[#items + 1] = { id = 5, label = "Couleur barbe", quantity = 1, price = CFG.ColourPrice }
    end

    if basket[BC.EYEBROWS_TYPE] ~= nil then
        items[#items + 1] = { id = 6, label = "Sourcils", quantity = 1, price = CFG.EyebrowsTypePrice }
    end

    if basket[BC.EYEBROWS_SIZE] ~= nil then
        items[#items + 1] = { id = 10, label = i18n("eyebrows_size"), quantity = 1, price = CFG.EyebrowsSizePrice }
    end

    if basket[BC.EYEBROWS_COLOUR] ~= nil then
        items[#items + 1] = { id = 7, label = "Couleur sourcils", quantity = 1, price = CFG.ColourPrice }
    end

    if not session.withPrices then
        for i = 1, #items do
            items[i].price = 0
        end
    end

    return items
end

local function syncCart()
    ui.vueUi:SendMessage({ action = "barber_setCart", cartItems = buildCartItems() })
end

local function setBasketValue(component, value, originalValue)
    if value == originalValue then
        session.basket[component] = nil
        return false
    end

    if session.basket[component] ~= nil and session.basket[component] == value then
        session.basket[component] = nil
        return false
    end

    session.basket[component] = value
    return true
end

local function restoreHairColors()
    local original = session.partialSkin

    local primary = session.basket[BC.HAIR_COLOUR]
    if primary == nil then
        primary = original.hairColor
    end

    local secondary = session.basket[BC.HAIR_HIGHLIGHT_COLOUR]
    if secondary == nil then
        secondary = original.hairSecondColor
    end

    setPedHairColor(primary, secondary)
end

local function applyHairOverlay(index)
    local overlay <const> = session.hairOverlays[index]

    if session.look then
        session.look.hairOverlay = overlay and { normalizeHash(overlay.collection), normalizeHash(overlay.preset) } or false
        sendLook()
        return
    end

    local active <const> = session.activeOverlay

    CPlayer.RestorePedDecorations(function(decoration)
        return not active or decoration.collectionHash ~= active.collectionHash or decoration.nameHash ~= active.nameHash
    end)

    if overlay then
        AddPedDecorationFromHashes(CPlayer().Ped, overlay.collection, overlay.preset)
    end
end

local function applyItemToPed(sectionKey, itemId)
    if sectionKey == "hairOverlay" then
        applyHairOverlay(itemId)
        return
    end

    if sectionKey == "hair" then
        setPedHair(itemId)
        return
    end

    local section <const> = SECTIONS[sectionKey]
    local size <const> = session.basket[section.sizeComponent]
    local opacity = 1.0

    if itemId == 255 then
        opacity = 0.0
    elseif size ~= nil then
        opacity = size
    elseif itemId == session.partialSkin[section.typeField] then
        opacity = session.partialSkin[section.sizeField] or 1.0
    end

    setPedOverlay(section, itemId, opacity)
end

local function applyPreviewItem(sectionKey, itemId)
    session.previewSection = sectionKey
    applyItemToPed(sectionKey, itemId)
end

local function clearPreviewItem()
    local sectionKey <const> = session.previewSection
    if sectionKey == "" then
        return
    end

    if sectionKey == "hairOverlay" then
        session.previewSection = ""
        applyHairOverlay(session.overlayPick or session.activeOverlayIndex)
        return
    end

    local section <const> = SECTIONS[sectionKey]
    local committed <const> = session.basket[section.typeComponent]

    session.previewSection = ""
    applyItemToPed(sectionKey, committed ~= nil and committed or session.partialSkin[section.typeField])
end

local function applySelectOverlay(index)
    local original <const> = session.activeOverlayIndex

    session.previewSection = ""

    if index == original or index == session.overlayPick then
        session.overlayPick = nil
        session.basket[BC.HAIR_OVERLAY] = nil
    else
        local overlay <const> = session.hairOverlays[index]
        local active <const> = session.activeOverlay

        session.overlayPick = index
        session.basket[BC.HAIR_OVERLAY] = {
            overlay and normalizeHash(overlay.collection) or nil, overlay and normalizeHash(overlay.preset) or nil,
            active and active.collectionHash or nil, active and active.nameHash or nil
        }
    end

    local appliedId <const> = session.overlayPick or original

    applyHairOverlay(appliedId)
    ui.vueUi:SendMessage({ action = "barber_setSelectedItem", sectionKey = "hairOverlay", itemId = appliedId })
    syncCart()
end

local function applySelectItem(sectionKey, itemId)
    if sectionKey == "hairOverlay" then
        applySelectOverlay(itemId)
        return
    end

    local section <const> = SECTIONS[sectionKey]
    local original <const> = session.partialSkin[section.typeField]

    session.previewSection = ""

    local kept <const> = setBasketValue(section.typeComponent, itemId, original)
    local appliedId <const> = kept and itemId or original

    applyItemToPed(sectionKey, appliedId)
    ui.vueUi:SendMessage({ action = "barber_setSelectedItem", sectionKey = sectionKey, itemId = appliedId })

    if section.sizeComponent then
        ui.vueUi:SendMessage({
            action = "barber_setSelectedSize", sectionKey = sectionKey,
            value = currentSizeSteps(section), defaultValue = defaultSizeSteps(section)
        })
    end

    syncCart()
end

local function applySetSize(sectionKey, steps)
    local section <const> = SECTIONS[sectionKey]
    if not section.sizeComponent then
        return
    end

    steps = math.max(0, math.min(SIZE_STEPS, math.floor((tonumber(steps) or SIZE_STEPS) + 0.5)))

    if steps == defaultSizeSteps(section) then
        session.basket[section.sizeComponent] = nil
    else
        session.basket[section.sizeComponent] = steps / SIZE_STEPS
    end

    local worn <const> = session.basket[section.typeComponent] or session.partialSkin[section.typeField]
    if worn ~= 255 then
        setPedOverlay(section, worn, steps / SIZE_STEPS)
    end

    ui.vueUi:SendMessage({
        action = "barber_setSelectedSize", sectionKey = sectionKey,
        value = steps, defaultValue = defaultSizeSteps(section)
    })
    syncCart()
end

local function committedColor(section, isSecondary)
    local committed <const> = session.basket[isSecondary and section.secondColourComponent or section.colourComponent]
    if committed ~= nil then
        return committed
    end

    return session.partialSkin[isSecondary and section.secondColourField or section.colourField]
end

local function applyPreviewColor(sectionKey, slot, colorId)
    local section <const> = SECTIONS[sectionKey]
    local isSecondary <const> = slot == "secondary"

    session.previewColorSection = sectionKey

    if sectionKey == "hair" then
        local primary <const> = isSecondary and committedColor(section, false) or colorId
        local secondary <const> = isSecondary and colorId or committedColor(section, true)

        setPedHairColor(primary, secondary)
        return
    end

    setPedOverlayColor(section, colorId)
end

local function clearPreviewColor()
    local sectionKey <const> = session.previewColorSection
    if sectionKey == "" then
        return
    end

    session.previewColorSection = ""

    if sectionKey == "hair" then
        restoreHairColors()
        return
    end

    local section <const> = SECTIONS[sectionKey]
    setPedOverlayColor(section, committedColor(section, false))
end

local function applySetColor(sectionKey, slot, colorId)
    local section <const> = SECTIONS[sectionKey]
    local isSecondary <const> = slot == "secondary"

    local component <const> = isSecondary and section.secondColourComponent or section.colourComponent
    local original <const> = session.partialSkin[isSecondary and section.secondColourField or section.colourField]

    session.previewColorSection = ""

    local kept <const> = setBasketValue(component, colorId, original)
    local appliedId <const> = kept and colorId or original

    if sectionKey == "hair" then
        restoreHairColors()
    else
        setPedOverlayColor(section, appliedId)
    end

    ui.vueUi:SendMessage({ action = "barber_setSelectedColor", sectionKey = sectionKey, slot = slot, colorId = appliedId })
    syncCart()
end

local function hideBarberClothing()
    local components = { rageE.PedComponent.Mask }

    local props = { rageE.PedProp.Head, rageE.PedProp.Eyes, rageE.PedProp.Ears }
    local skinIds = {}

    for _, componentId in ipairs(components) do
        for _, skinId in ipairs(CPlayer.GetPartialSkinIdsFromComponentId(componentId)) do
            skinIds[#skinIds + 1] = skinId
        end
    end

    for _, propId in ipairs(props) do
        for _, skinId in ipairs(CPlayer.GetPartialSkinIdsFromPropId(propId)) do
            skinIds[#skinIds + 1] = skinId
        end
    end

    session.clothingSkin = CPlayer.GetPartialSkin(skinIds, true)

    for _, componentId in ipairs(components) do
        local component = items.GetUnequippedPedComponent(session.model, componentId)
        if component then
            CPlayer.SetPedComponentVariation(componentId, component[1], component[2] or 0, nil, true)
        end
    end

    for _, propId in ipairs(props) do
        CPlayer.SetPedPropIndex(propId, -1, 0, false, true)
    end

    if CPlayer.IsPedFreemode() then
        CPlayer.AdaptFaceToMask(0)
    end
end

local function applyHelmet(value)
    local prop = session.savedProp
    CPlayer.SetPedPropIndex(rageE.PedProp.Head, value and prop.drawable or -1, prop.texture, true, true)

    ui.vueUi:SendMessage({ action = "barber_setHelmet", showHelmet = value })
end

local function applyShave()
    session.previewSection = ""

    if session.partialSkin.hair == 0 then
        session.basket[BC.HAIR_TYPE] = nil
    else
        session.basket[BC.HAIR_TYPE] = 0
    end

    applyItemToPed("hair", 0)
    ui.vueUi:SendMessage({ action = "barber_setSelectedItem", sectionKey = "hair", itemId = 0 })
    syncCart()
end

local function closeUI()
    if not isOpen then
        return
    end

    isOpen = false

    local current <const> = session

    GAME.DestroyCamSmooth(current.cam)

    if current.mode == "artist" then
        if current.lookTimeout then
            SEED.ClearTimeout(current.lookTimeout)
            current.lookTimeout = nil
        end

        if current.answerConfirm then
            current.answerConfirm({ success = false })
            current.answerConfirm = nil
        end
    else
        if not current.hasPaid then
            CPlayer.ApplyPartialSkin(current.partialSkin)
            CPlayer.RestorePedDecorations()
        end

        CPlayer.ApplyPartialSkin(current.clothingSkin, true)

        current.stopAnim()
        current.zone:ResumeHelp()
    end

    inventory.SetInventoryOpenable(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "barber", data = { visible = false } })
    ui.vueUi:Unfocus()

    local handlers <const> = current.handlers
    if handlers then
        current.handlers = nil
        handlers.close()
    end
end

local function disableControlsWhileOpen()
    m:ThreadNow(function()
        while isOpen do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
            Wait(0)
        end
    end)
end

local function sendInterfaceData(ped, isFreemode, gender)
    ui.vueUi:SendMessage({
        action = "barber_setInterfaceData",
        data = {
            mode = session.mode,
            prices = session.withPrices,
            gender = gender,
            freemode = isFreemode,
            colors = isFreemode and buildColorSwatches() or {},
            sections = buildSections(ped, isFreemode),
        },
    })
end

function m.OpenBarberUI(zone)
    if isOpen then
        return
    end

    local isFreemode <const> = CPlayer.IsPedFreemode()
    local partialSkin <const> = CPlayer.GetPartialSkin(isFreemode and {
        "hair", "hairColor", "hairSecondColor",
        "eyebrows", "eyebrowsOpacity", "eyebrowsColor", "eyebrowsSecondColor",
        "facialHair", "facialHairOpacity", "facialHairColor", "facialHairSecondColor"
    } or { "hair" })

    local hairOverlays <const> = isFreemode and m.GetHairOverlays(GAME.GetPedModelDecorationFaction(CPlayer.GetModel())) or {}
    local activeOverlay <const> = isFreemode and CPlayer.GetPedDecorationHairOverlay() or nil
    local activeOverlayIndex = 0

    for i = 1, activeOverlay and #hairOverlays or 0 do
        if normalizeHash(hairOverlays[i].collection) == normalizeHash(activeOverlay.collectionHash)
            and normalizeHash(hairOverlays[i].preset) == normalizeHash(activeOverlay.nameHash) then
            activeOverlayIndex = i
            break
        end
    end

    inventory.SetInventoryOpenable(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    zone:PauseHelp()

    local ped = CPlayer().Ped
    local cam = GAME.CreateRotatingEntityCamera(ped, { zOffset = 0.68, distFromEntity = 0.55 })
    SetCamFov(cam, CAM_FOV_DEFAULT)

    session = {
        mode = "shop",
        zone = zone,
        cam = cam,
        model = CPlayer.GetModel(),
        basket = {},
        partialSkin = partialSkin,
        previewSection = "",
        previewColorSection = "",
        stopAnim = GAME.StartPedIdleShopAnim(ped),
        hasPaid = false,
        paying = false,
        closeAfterPayment = false,
        savedProp = { drawable = GetPedPropIndex(ped, rageE.PedProp.Head), texture = GetPedPropTextureIndex(ped, rageE.PedProp.Head) },
        hairOverlays = hairOverlays,
        activeOverlay = activeOverlay,
        activeOverlayIndex = activeOverlayIndex,
        overlayPick = nil,
        withPrices = true,
    }

    hideBarberClothing()
    isOpen = true

    disableControlsWhileOpen()
    sendInterfaceData(ped, isFreemode, CPlayer.IsPedFemale() and "female" or "male")

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "barber", data = { visible = true } })
    ui.vueUi:Focus(true, true)
    applyHelmet(false)

    banking.GetPersonalBankAccounts(function(bankAccounts, selectedBankId)
        ui.vueUi:SendMessage({
            action = "barber_setBankAccounts",
            bankAccounts = bankAccounts,
            selectedBankId = selectedBankId,
        })
    end)
end

local function findHairOverlay(model, decorations)
    local faction <const> = GAME.GetPedModelDecorationFaction(model)
    if not faction then
        return nil
    end

    for i = 1, #decorations do
        local decoration <const> = decorations[i]
        local index <const> = GetTattooShopDlcItemIndex(faction, decoration.collectionHash, decoration.nameHash)

        if index ~= -1 then
            local _, item = GAME.GetTattooShopDlcItemData(faction, index)
            if m.IsTattooShopDlcItemValid(item) then
                return decoration
            end
        end
    end

    return nil
end

local function customerPartialSkin(ped, skin, isFreemode)
    local hairComponent <const> = skin.components and skin.components[tostring(rageE.PedComponent.Hair)]
    local partialSkin = {
        hair = hairComponent and hairComponent.drawable or GetPedDrawableVariation(ped, rageE.PedComponent.Hair),
    }

    if not isFreemode then
        return partialSkin
    end

    local extra <const> = skin.extra or {}
    partialSkin.hairColor = extra.hairColor or GetPedHairColor(ped)
    partialSkin.hairSecondColor = extra.hairHighlightColor or GetPedHairHighlightColor(ped)

    for _, key in ipairs({ "beard", "eyebrows" }) do
        local section <const> = SECTIONS[key]
        local saved <const> = skin.headOverlays and skin.headOverlays[tostring(section.overlay)] or {}
        local _, value, _, firstColor, _, opacity = GetPedHeadOverlayData(ped, section.overlay)

        partialSkin[section.typeField] = saved.value or value
        partialSkin[section.sizeField] = (saved.opacity or opacity or 1.0) + 0.0
        partialSkin[section.colourField] = saved.firstColor or firstColor
    end

    return partialSkin
end

local function wearBasket()
    local worn <const> = session.partialSkin
    local basket <const> = session.basket

    for component, value in pairs(basket) do
        if component == BC.HAIR_TYPE then
            worn.hair = value
        elseif component == BC.HAIR_COLOUR then
            worn.hairColor = value
        elseif component == BC.HAIR_HIGHLIGHT_COLOUR then
            worn.hairSecondColor = value
        elseif component == BC.HAIR_OVERLAY then
            session.activeOverlay = value[1] and { collectionHash = value[1], nameHash = value[2] } or nil
            session.activeOverlayIndex = session.overlayPick or 0
        else
            for _, key in ipairs({ "beard", "eyebrows" }) do
                local section <const> = SECTIONS[key]

                if component == section.typeComponent then
                    worn[section.typeField] = value

                    if basket[section.sizeComponent] == nil and value ~= 255 then
                        worn[section.sizeField] = 1.0
                    end
                elseif component == section.sizeComponent then
                    worn[section.sizeField] = value
                elseif component == section.colourComponent then
                    worn[section.colourField] = value
                end
            end
        end
    end

    session.basket = {}
    session.overlayPick = nil
    session.previewSection = ""
    session.previewColorSection = ""

    local look <const> = table.clone(worn)
    local active <const> = session.activeOverlay
    look.hairOverlay = active and { active.collectionHash, active.nameHash } or false
    session.look = look
end

local function proposeBasket(cb)
    if not isOpen or session.paying or not session.handlers then
        cb({ success = false })
        return
    end

    if next(session.basket) == nil then
        cb({ success = false })
        return
    end

    clearPreviewItem()
    clearPreviewColor()

    local proposing <const> = session
    session.paying = true
    session.answerConfirm = cb

    session.handlers.propose(session.basket, function(accepted)
        if session ~= proposing or not isOpen then
            return
        end

        session.paying = false
        session.answerConfirm = nil
        cb({ success = accepted })

        if not accepted then
            return
        end

        wearBasket()
        sendLook()
        sendInterfaceData(session.ped, session.isFreemode, session.gender)
    end)
end

function m.OpenBarberArtistUI(customerPed, customerSkin, handlers, withPrices)
    if isOpen or type(customerSkin) ~= "table" then
        return false
    end

    local model <const> = GetEntityModel(customerPed)
    local pedInfo <const> = GlobalCFG.PedsByHash[model]
    local isFreemode <const> = pedInfo ~= nil and pedInfo.freemode == true
    local gender <const> = pedInfo and pedInfo.female and "female" or "male"

    m.VerifyHairChain(customerPed, model)

    local hairOverlays <const> = isFreemode and m.GetHairOverlays(GAME.GetPedModelDecorationFaction(model)) or {}
    local activeOverlay <const> = isFreemode and findHairOverlay(model, customerSkin.decorations or {}) or nil
    local activeOverlayIndex = 0

    for i = 1, activeOverlay and #hairOverlays or 0 do
        if normalizeHash(hairOverlays[i].collection) == normalizeHash(activeOverlay.collectionHash)
            and normalizeHash(hairOverlays[i].preset) == normalizeHash(activeOverlay.nameHash) then
            activeOverlayIndex = i
            break
        end
    end

    local partialSkin <const> = customerPartialSkin(customerPed, customerSkin, isFreemode)
    local look <const> = table.clone(partialSkin)
    if isFreemode then
        look.hairOverlay = activeOverlay and { activeOverlay.collectionHash, activeOverlay.nameHash } or false
    end

    inventory.SetInventoryOpenable(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    local cam = GAME.CreateRotatingEntityCamera(customerPed, {
        bone = rageE.PedBoneTag.SKEL_Head,
        zOffset = 0.05,
        distFromEntity = 0.65,
        headingOffset = 0.0,
        enablePitch = true,
    })
    SetCamFov(cam, CAM_FOV_DEFAULT)

    session = {
        mode = "artist",
        ped = customerPed,
        isFreemode = isFreemode,
        gender = gender,
        cam = cam,
        model = model,
        basket = {},
        partialSkin = partialSkin,
        look = look,
        previewSection = "",
        previewColorSection = "",
        paying = false,
        hairOverlays = hairOverlays,
        activeOverlay = activeOverlay,
        activeOverlayIndex = activeOverlayIndex,
        overlayPick = nil,
        withPrices = withPrices == true,
        handlers = handlers,
        answerConfirm = nil,
    }

    isOpen = true

    disableControlsWhileOpen()
    sendInterfaceData(customerPed, isFreemode, gender)

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "barber", data = { visible = true } })
    ui.vueUi:Focus(true, true)

    return true
end

function m.CloseBarberArtistUI()
    if not isOpen or session.mode ~= "artist" then
        return
    end

    session.handlers = nil
    closeUI()
end

local function confirmPurchase(data, cb)
    if not isOpen or session.paying then
        cb({ success = false })
        return
    end

    local gwMethod = data and data.paymentMethod or paymentGateway.Methods.CASH
    local basket = session.basket

    session.paying = true

    m:TriggerServerCallback("payBarber", function(errorCode)
        session.paying = false
        cb({ success = errorCode == nil })

        if errorCode then
            GAME.Notification(i18n(m.ERRORS[errorCode]))

            if session.closeAfterPayment then
                closeUI()
            end

            return
        end

        session.hasPaid = true

        clearPreviewItem()
        clearPreviewColor()

        m.ApplyBasket(CPlayer.Get("GM").character, basket)
        GAME.Notification(i18n("purchase_done"))
        SEED.PlayUiSound("purchase")
        closeUI()
    end, gwMethod, basket)
end

local UiReceivers = {
    ["barber_hideUI"] = function(_, cb)
        if session.paying and session.mode ~= "artist" then
            session.closeAfterPayment = true
        else
            closeUI()
        end

        cb({})
    end,

    ["barber_selectItem"] = function(data, cb)
        if not session.paying then
            applySelectItem(data.sectionKey, data.itemId)
        end

        cb({})
    end,

    ["barber_previewItem"] = function(data, cb)
        applyPreviewItem(data.sectionKey, data.itemId)
        cb({})
    end,

    ["barber_clearPreview"] = function(_, cb)
        clearPreviewItem()
        clearPreviewColor()
        cb({})
    end,

    ["barber_previewColor"] = function(data, cb)
        applyPreviewColor(data.sectionKey, data.slot, data.colorId)
        cb({})
    end,

    ["barber_setColor"] = function(data, cb)
        if not session.paying then
            applySetColor(data.sectionKey, data.slot, data.colorId)
        end

        cb({})
    end,

    ["barber_setSize"] = function(data, cb)
        if not session.paying then
            applySetSize(data.sectionKey, data.value)
        end

        cb({})
    end,

    ["barber_resetSize"] = function(data, cb)
        local section <const> = SECTIONS[data.sectionKey]

        if not session.paying and section and section.sizeComponent then
            applySetSize(data.sectionKey, defaultSizeSteps(section))
        end

        cb({})
    end,

    ["barber_toggleHelmet"] = function(data, cb)
        if session.mode ~= "artist" then
            applyHelmet(data.value)
        end

        cb({})
    end,

    ["barber_shaveHead"] = function(_, cb)
        if not session.paying then
            applyShave()
        end

        cb({})
    end,

    ["barber_confirm"] = function(data, cb)
        if session.mode == "artist" then
            proposeBasket(cb)
            return
        end

        confirmPurchase(data, cb)
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
