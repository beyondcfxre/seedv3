--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("tattoos-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")

local inventory = Modules.Get("inventory")

local paymentGateway = Modules.Get("payment-gateway-gta5")

local banking = Modules.Get("banking-gta5")

local eco = Modules.Get("economy")

local CAM_FOV_DEFAULT <const> = 45.0
local CAM_HOVER_SMOOTH_TAU <const> = 0.28
local CAM_ZOOM_MAX_FACTOR <const> = 1.3
local FULL_BODY_CAM <const> = { bone = nil, zOffset = 0.0, dist = 1.50 }

local BT <const> = rageE.PedBoneTag
local BODY_PART_CAMS <const> = {
    [m.eTattooBodyPart.TORSO] = { bone = BT.SKEL_Spine3, zOffset = 0.0, dist = 0.90, heading = 0.0 },
    [m.eTattooBodyPart.HEAD] = { bone = BT.SKEL_Head, zOffset = 0.0, dist = 0.60, heading = 0.0 },
    [m.eTattooBodyPart.ARM_LEFT] = { bone = BT.SKEL_L_UpperArm, zOffset = -0.15, dist = 0.70, heading = 90.0 },
    [m.eTattooBodyPart.ARM_RIGHT] = { bone = BT.SKEL_R_UpperArm, zOffset = -0.15, dist = 0.70, heading = -90.0 },
    [m.eTattooBodyPart.LEG_LEFT] = { bone = BT.SKEL_L_Calf, zOffset = -0.10, dist = 0.80, heading = 90.0 },
    [m.eTattooBodyPart.LEG_RIGHT] = { bone = BT.SKEL_R_Calf, zOffset = -0.10, dist = 0.80, heading = -90.0 },
}


local session = {}

local function tattooId(collectionHash, preset)
    return ("%d:%d"):format(normalizeHash(collectionHash), normalizeHash(preset))
end

local function buildBodyParts(ped, ownedTattoos, withPrices)
    local model = GetEntityModel(ped)
    local collections = m.GetTattoosCollections(GAME.GetPedModelDecorationFaction(model))

    local itemsByBodyPart = {}
    local itemsById = {}
    local counter = 0

    for collectionHash, collection in pairs(collections) do
        for i = 1, #collection.tattoos do
            local tattoo = collection.tattoos[i]
            local group = m.GetTattooGroupFromLabel(model, tattoo.label, tattoo.updateGroup)
            local bodyPartKey = m.TattooBodyPartByGroup[group]

            if bodyPartKey then
                counter = counter + 1

                if not tattoo.labelText then
                    tattoo.labelText = GetLabelText(tattoo.label)
                end

                local id = tattooId(collectionHash, tattoo.preset)
                local label = tattoo.labelText ~= "NULL" and tattoo.labelText or i18n("tattoos_fallback_label", counter)
                local price = withPrices and m.GetTattooPrice(model, collectionHash, tattoo.preset) or nil
                local owned = m.IsTattooInPlayerTattoos(collectionHash, tattoo.preset, ownedTattoos)
                local entry = { id = id, label = label, price = price, owned = owned }

                itemsById[id] = {
                    id = id,
                    collection = collectionHash,
                    preset = tattoo.preset,
                    facing = tattoo.facing,
                    updateGroup = tattoo.updateGroup,
                    label = label,
                    price = price,
                    owned = owned,
                    bodyPart = bodyPartKey,
                    cam = m.TattooCamByGroup[group],
                    entry = entry
                }

                local items = itemsByBodyPart[bodyPartKey]
                if not items then
                    items = {}
                    itemsByBodyPart[bodyPartKey] = items
                end

                items[#items + 1] = entry
            end
        end
    end

    local bodyParts = {}

    for i = 1, #m.TattooBodyParts do
        local bodyPart = m.TattooBodyParts[i]
        local items = itemsByBodyPart[bodyPart.key]

        if items then
            table.sort(items, function(a, b)
                return a.label < b.label
            end)

            bodyParts[#bodyParts + 1] = { key = bodyPart.key, label = i18n(bodyPart.label), items = items }
        end
    end

    return bodyParts, itemsById
end

local REMOVE_ALL_ID <const> = "removeAll"

local function buildCartItems()
    local items = {}

    if session.mode == "artist" then
        local item = session.itemsById[session.cart[1]]
        if item then
            items[1] = { id = item.id, label = item.label, quantity = 1, price = 0, removal = item.owned }
        end

        return items
    end

    if session.removeAll then
        items[1] = { id = REMOVE_ALL_ID, label = i18n("tattoos_remove_all_line"), quantity = 1, price = session.removeAllPrice, removal = true }
    end

    for i = 1, #session.cart do
        local itemId = session.cart[i]
        local item = session.itemsById[itemId]
        if item and item.owned then
            items[#items + 1] = { id = itemId, label = item.label, quantity = 1, price = session.removePrice, removal = true }
        elseif item then
            items[#items + 1] = { id = itemId, label = item.label, quantity = 1, price = item.price }
        end
    end

    return items
end

local function syncCart()
    ui.vueUi:SendMessage({ action = "tattoo_setCart", cartItems = buildCartItems() })
end

local function applyDecorations(extraItemId)
    local cart = session.cart
    local removing = {}

    if session.removeAll then
        for id, item in pairs(session.itemsById) do
            if item.owned then
                removing[id] = true
            end
        end
    end

    for i = 1, #cart do
        local item = session.itemsById[cart[i]]
        if item.owned then
            removing[tattooId(item.collection, item.preset)] = true
        end
    end

    CPlayer.RestorePedDecorations(function(decoration)
        return not removing[tattooId(decoration.collectionHash, decoration.nameHash)]
    end)

    local ped = CPlayer().Ped
    local alreadyInCart = false

    for i = 1, #cart do
        local item = session.itemsById[cart[i]]
        if not item.owned then
            AddPedDecorationFromHashes(ped, item.collection, item.preset)
        end
        if extraItemId and cart[i] == extraItemId then
            alreadyInCart = true
        end
    end

    if extraItemId and not alreadyInCart then
        local item = session.itemsById[extraItemId]
        if item and not item.owned then
            AddPedDecorationFromHashes(ped, item.collection, item.preset)
        end
    end
end

local function applyClothes()
    CPlayer.ApplyPartialSkin(session.outfit, true)

    local undressed = {}
    if BODY_PART_CAMS[session.bodyPartKey] then
        undressed[session.bodyPartKey] = true
    end

    for i = 1, #session.cart do
        undressed[session.itemsById[session.cart[i]].bodyPart] = true
    end

    for bodyPartKey in pairs(undressed) do
        m.RemoveClothes(bodyPartKey)
    end
end

local function applyCartPreview()
    session.previewId = nil
    applyDecorations(nil)
end

local function frameItem(item)
    local framing <const> = BODY_PART_CAMS[item.bodyPart]
    GAME.SetRotatingEntityCameraTarget(item.cam.bone or framing.bone, item.cam.zOffset or framing.zOffset, nil, item.cam.heading, CAM_HOVER_SMOOTH_TAU)
end

local function getSelectedItem()
    for i = #session.cart, 1, -1 do
        local item = session.itemsById[session.cart[i]]
        if item.bodyPart == session.bodyPartKey then
            return item
        end
    end
end

local function applyHoverPreview(itemId)
    local item = session.itemsById[itemId]
    if not item then
        return
    end

    frameItem(item)

    if item.owned then
        return
    end

    session.previewId = itemId
    applyDecorations(itemId)
end

local function clearHoverPreview()
    if session.previewId then
        applyCartPreview()
    end

    local selected = getSelectedItem()
    if selected then
        frameItem(selected)
    end
end

local function applyToggleItem(itemId)
    if itemId == nil then
        return
    end

    itemId = tostring(itemId)

    local item = session.itemsById[itemId]
    if not item or (item.owned and session.removeAll) then
        return
    end

    local cart = session.cart
    local removed = false

    for i = 1, #cart do
        if tostring(cart[i]) == itemId then
            table.remove(cart, i)
            removed = true
            break
        end
    end

    if not removed then
        cart[#cart + 1] = itemId
    end

    if removed then
        applyClothes()
    end

    applyCartPreview()
    syncCart()
end

local function applyToggleRemoveAll()
    session.removeAll = not session.removeAll

    if session.removeAll then
        for i = #session.cart, 1, -1 do
            if session.itemsById[session.cart[i]].owned then
                table.remove(session.cart, i)
            end
        end
    end

    applyCartPreview()
    syncCart()
end

local function applySelectBodyPart(bodyPartKey)
    if not session.cam then
        return
    end

    local framing <const> = BODY_PART_CAMS[bodyPartKey] or FULL_BODY_CAM
    session.bodyPartKey = bodyPartKey

    if session.mode ~= "artist" then
        applyClothes()
    end

    GAME.SetRotatingEntityCameraTarget(framing.bone, framing.zOffset, framing.dist, framing.heading)
end

local function closeUI()
    if not session.cam then
        return
    end

    local current = session
    session = {}

    if current.cam then
        GAME.DestroyCamSmooth(current.cam)
    end

    if current.outfit then
        CPlayer.ApplyPartialSkin(current.outfit, true)
    end

    if not current.hasPaid and current.outfit then
        CPlayer.RestorePedDecorations()
    end

    if current.stopAnim then
        current.stopAnim()
    end

    if current.answerConfirm then
        current.answerConfirm({ success = false })
    end

    inventory.SetInventoryOpenable(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "tattoo", data = { visible = false } })

    ui.vueUi:Unfocus()

    if current.handlers then
        current.handlers.close()
    end
end

local function sendInterfaceData()
    ui.vueUi:SendMessage({
        action = "tattoo_setInterfaceData",
        data = {
            mode = session.mode,
            gender = session.gender,
            bodyParts = session.bodyParts,
            removeAllPrice = session.removeAllPrice or 0
        }
    })
end

function m.IsTattooUiOpen()
    return session.cam ~= nil
end

function m.OpenTattooUI()
    local ped = CPlayer().Ped
    local bodyParts, itemsById = buildBodyParts(ped, CPlayer().Skin.decorations, true)

    if #bodyParts == 0 then
        GAME.Notification(i18n(m.ERRORS[0x4]))
        return
    end

    local outfit <const> = m.GetClothes()

    inventory.SetInventoryOpenable(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    local cam = GAME.CreateRotatingEntityCamera(ped, { bone = FULL_BODY_CAM.bone, zOffset = FULL_BODY_CAM.zOffset, distFromEntity = FULL_BODY_CAM.dist, zoomMaxFactor = CAM_ZOOM_MAX_FACTOR })
    SetCamFov(cam, CAM_FOV_DEFAULT)

    session = {
        mode = "shop",
        gender = CPlayer.IsPedFemale() and "female" or "male",
        bodyParts = bodyParts,
        cam = cam,
        outfit = outfit,
        stopAnim = GAME.StartPedIdleShopAnim(ped),
        itemsById = itemsById,
        cart = {},
        removeAll = false,
        removePrice = eco.SA(CFG.RemoveTattooPrice, eco.AT.LIFE_COSTS),
        removeAllPrice = eco.SA(CFG.RemoveTattoosPrice, eco.AT.LIFE_COSTS),
        previewId = nil,
        hasPaid = false,
        paying = false,
        closeAfterPayment = false,
    }

    m:ThreadNow(function()
        while session.cam do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, 249 , true)
            Wait(0)
        end
    end)

    sendInterfaceData()
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "tattoo", data = { visible = true } })
    ui.vueUi:Focus(true, true)

    banking.GetPersonalBankAccounts(function(bankAccounts, selectedBankId)
        ui.vueUi:SendMessage({
            action = "tattoo_setBankAccounts",
            bankAccounts = bankAccounts,
            selectedBankId = selectedBankId
        })
    end)
end

local function showArtistSelection()
    local selected = session.itemsById[session.cart[1]]
    if selected then
        frameItem(selected)
    end

    local shown = selected and not selected.owned and selected or nil

    if shown then
        if session.previewId ~= shown.id then
            session.previewId = shown.id
            session.handlers.preview(shown)
        end
    elseif session.previewId then
        session.previewId = nil
        session.handlers.clearPreview()
    end
end

local function artistPreviewItem(itemId)
    local item = session.itemsById[tostring(itemId)]
    if not item then
        return
    end

    frameItem(item)

    if item.owned then
        if session.previewId then
            session.previewId = nil
            session.handlers.clearPreview()
        end

        return
    end

    if session.previewId ~= item.id then
        session.previewId = item.id
        session.handlers.preview(item)
    end
end

local function artistToggleItem(itemId)
    itemId = tostring(itemId)

    if not session.itemsById[itemId] then
        return
    end

    session.cart = session.cart[1] == itemId and {} or { itemId }

    syncCart()
    showArtistSelection()
end

local function artistConfirm(cb)
    if session.answerConfirm then
        cb({ success = false })
        return
    end

    local item = session.itemsById[session.cart[1]]
    if not item then
        GAME.Notification(i18n("tattoos_none_selected"))
        cb({ success = false })
        return
    end

    local proposing = session
    session.answerConfirm = cb

    session.handlers.propose(item, function(accepted)
        if session ~= proposing then
            return
        end

        session.answerConfirm = nil
        cb({ success = accepted })

        if not accepted then
            return
        end

        item.owned = not item.owned
        item.entry.owned = item.owned

        session.cart = {}
        session.previewId = nil

        sendInterfaceData()
    end)
end

function m.OpenTattooArtistUI(customerPed, customerTattoos, handlers)
    local bodyParts, itemsById = buildBodyParts(customerPed, customerTattoos, false)

    if #bodyParts == 0 then
        GAME.Notification(i18n(m.ERRORS[0x4]))
        return false
    end

    inventory.SetInventoryOpenable(false)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    local cam = GAME.CreateRotatingEntityCamera(customerPed, {
        bone = FULL_BODY_CAM.bone,
        zOffset = FULL_BODY_CAM.zOffset,
        distFromEntity = FULL_BODY_CAM.dist,
        zoomMaxFactor = CAM_ZOOM_MAX_FACTOR,
        enablePitch = true,
        pitch = 30.0
    })
    SetCamFov(cam, CAM_FOV_DEFAULT)

    local pedInfo = GlobalCFG.PedsByHash[GetEntityModel(customerPed)]

    session = {
        mode = "artist",
        gender = pedInfo and pedInfo.female and "female" or "male",
        bodyParts = bodyParts,
        cam = cam,
        itemsById = itemsById,
        cart = {},
        handlers = handlers,
        previewId = nil,
        answerConfirm = nil,
    }

    sendInterfaceData()
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "tattoo", data = { visible = true } })
    ui.vueUi:Focus(true, true)

    return true
end

function m.CloseTattooArtistUI()
    if session.mode ~= "artist" then
        return
    end

    session.handlers = nil
    closeUI()
end

local function confirmPurchase(data, cb)
    if not session.cam or session.paying then
        cb({ success = false })
        return
    end

    if #session.cart == 0 and not session.removeAll then
        GAME.Notification(i18n("tattoos_none_selected"))
        cb({ success = false })
        return
    end

    local tattoos, removals = {}, {}
    for i = 1, #session.cart do
        local item = session.itemsById[session.cart[i]]
        local list = item.owned and removals or tattoos
        list[#list + 1] = { collection = item.collection, preset = item.preset }
    end

    if session.removeAll then
        for _, item in pairs(session.itemsById) do
            if item.owned then
                removals[#removals + 1] = { collection = item.collection, preset = item.preset }
            end
        end
    end

    local gwMethod = data and data.paymentMethod or paymentGateway.Methods.CASH

    session.paying = true

    m:TriggerServerCallback("pay", function(errorCode)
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

        clearHoverPreview()

        local character = CPlayer.Get("GM").character
        for i = 1, #removals do
            local collection, preset = normalizeHash(removals[i].collection), normalizeHash(removals[i].preset)
            CPlayer.RemovePedDecoration(collection, preset)
            character.skin:RemoveDecoration(collection, preset)
        end

        for i = 1, #tattoos do
            local collection, preset = normalizeHash(tattoos[i].collection), normalizeHash(tattoos[i].preset)
            CPlayer.AddPedDecoration(collection, preset)
            character.skin:AddDecoration(collection, preset)
        end

        GAME.Notification(i18n("purchase_g_complete"))
        SEED.PlayUiSound("purchase")
        closeUI()
    end, gwMethod, tattoos, removals, session.removeAll)
end

local UiReceivers = {
    ["tattoo_hideUI"] = function(_, cb)
        if session.paying then
            session.closeAfterPayment = true
        else
            closeUI()
        end

        cb({})
    end,

    ["tattoo_toggleItem"] = function(data, cb)
        if session.mode == "artist" then
            if not session.answerConfirm then
                artistToggleItem(data.itemId)
            end
        elseif not session.paying then
            applyToggleItem(data.itemId)
        end

        cb({})
    end,

    ["tattoo_previewItem"] = function(data, cb)
        if session.mode == "artist" then
            artistPreviewItem(data.itemId)
        else
            applyHoverPreview(data.itemId)
        end

        cb({})
    end,

    ["tattoo_clearPreview"] = function(_, cb)
        if session.mode == "artist" then
            showArtistSelection()
        else
            clearHoverPreview()
        end

        cb({})
    end,

    ["tattoo_selectBodyPart"] = function(data, cb)
        applySelectBodyPart(data.bodyPartKey)
        cb({})
    end,

    ["tattoo_confirm"] = function(data, cb)
        if session.mode == "artist" then
            artistConfirm(cb)
        else
            confirmPurchase(data, cb)
        end
    end,

    ["tattoo_toggleRemoveAll"] = function(_, cb)
        if session.mode == "shop" and not session.paying then
            applyToggleRemoveAll()
        end

        cb({})
    end
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)
