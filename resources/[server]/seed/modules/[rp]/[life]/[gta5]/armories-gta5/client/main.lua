--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("armories-gta5")
local CFG = m:CFG()

local paymentGateway = Modules.Get("payment-gateway-gta5")

local weaponsMod = Modules.Get("weapons")

local eco = Modules.Get('economy')

local worldEditorMod = Modules.Get('world-editor')

local currentArmory = nil
local currentPreviewEntity, currentPreviewWeaponHash, currentPreviewCam, currentPreviewAnchor = nil, nil, nil, nil
local currentPreviewWeaponComponents = {}

local MK2_UPGRADE_COMPONENT_UHASH <const> = ujoaat(`COMPONENT_GUNRUN_MK2_UPGRADE`)

local Errors <const> = {
    [0x1] = i18n("generic_error"),
    [0x2] = i18n("armories_not_enough_money"),
    [0x3] = i18n("armories_inventory_full"),
    [0x4] = i18n("armories_weapon_license_required"),
    [0x7] = i18n("armories_weapon_license_required_custom"),
    [0x8] = i18n("armories_weapon_license_required_repair"),
    [0x9] = i18n("armories_weapon_not_damaged"),
    [0xA] = i18n("armories_too_far"),
    [0xB] = i18n("armories_no_access"),
    [0xC] = i18n("armories_play_time_required"),
    [0xD] = i18n("armories_no_weapon_to_repair"),
}

local function parachuteRank(kind)
    return ((CFG.PlayerRankFor or {}).parachute or {})[kind] or 'none'
end

local function errorMessage(err)
    if err == 0x5 then
        return i18n("armories_rank_required_buy", parachuteRank('buy'):upper())
    end

    if err == 0x6 then
        return i18n("armories_rank_required_custom", parachuteRank('custom'):upper())
    end

    return Errors[err]
end

local armoryMenu <const> = SEED.Classes.xMenu("armory_menu", i18n("gun_shop"), i18n("make_your_choice"), true, true)

local function getShopId(shop)
    return shop.id or shop.uniqueId
end

local function isLicenseMissing(action, err)
    if not m.IsMissingWeaponLicense(action, CPlayer.GetCharacterInventory()) then
        return false
    end

    currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
    GAME.Notification(errorMessage(err))
    return true
end

local function destroyPreviewStuff()
    if currentPreviewCam then
        RenderScriptCams(false, true, 280, true, true)
        GAME.DestroyCam(currentPreviewCam)
        currentPreviewCam = nil
    end

    if currentPreviewAnchor then
        DeleteEntity(currentPreviewAnchor)
        currentPreviewAnchor = nil
    end

    currentPreviewWeaponHash = nil

    if currentPreviewEntity then
        DeleteEntity(currentPreviewEntity)
        currentPreviewEntity = nil
    end
end

local PREVIEW_CAM_FOV <const> = 40.0
local PREVIEW_CAM_PITCH <const> = 12.0
local PREVIEW_CAM_DISTANCE <const> = 1.2
local PREVIEW_ANCHOR_MODEL <const> = `prop_golf_ball`

local function createPreviewAnchor(coords)
    local freeModel <const> = GAME.RequestModel(PREVIEW_ANCHOR_MODEL)
    local anchor <const> = CreateObjectNoOffset(PREVIEW_ANCHOR_MODEL, coords.x, coords.y, coords.z, false, false, false)
    freeModel()

    local gameplayCoords <const> = GetGameplayCamCoord()

    SetEntityVisible(anchor, false, false)
    SetEntityCollision(anchor, false, false)
    FreezeEntityPosition(anchor, true)
    SetEntityHeading(anchor, GetHeadingFromVector_2d(gameplayCoords.x - coords.x, gameplayCoords.y - coords.y))

    return anchor
end

local function createPreviewCam(anchor)
    local cam <const> = GAME.CreateRotatingEntityCamera(anchor, { distFromEntity = PREVIEW_CAM_DISTANCE, headingOffset = 0.0, pitch = PREVIEW_CAM_PITCH, enablePitch = true, autoRender = false, avoidObstacles = true })

    SetCamFov(cam, PREVIEW_CAM_FOV)
    SetCamActive(cam, true)

    return cam
end

local FOV_TUNING_DISTANCE <const> = 5.0

local function previewCamDistance(fov)
    return FOV_TUNING_DISTANCE * math.tan(math.rad(fov / 2)) / math.tan(math.rad(PREVIEW_CAM_FOV / 2))
end

local function placeCentered(entity, coords)
    local min <const>, max <const> = GetModelDimensions(GetEntityModel(entity))
    local center <const> = (min + max) / 2
    local centerOffset <const> = GetOffsetFromEntityInWorldCoords(entity, center.x, center.y, center.z) - GetEntityCoords(entity)
    local origin <const> = coords - centerOffset

    SetEntityCoordsNoOffset(entity, origin.x, origin.y, origin.z, false, false, true)
end

local function getNumberOfWeaponTints(weaponHash, includeParaTrails)
    weaponHash = normalizeHash(weaponHash)

    local noTintsWeapons = {
        [`WEAPON_KNUCKLE`] = true,
        [`WEAPON_DOUBLEACTION`] = true,
        [`WEAPON_SWITCHBLADE`] = true,
        [`WEAPON_NAVYREVOLVER`] = true,
        [`WEAPON_GADGETPISTOL`] = true,
        [`WEAPON_KNUCKLE`] = true,
    }

    if noTintsWeapons[weaponHash] then
        return 0
    end

    return GetWeaponTintCount(weaponHash)
end

local function createPreviewWeaponObject(weaponHash, coords, customModel)
    local freeCustomModel = nil

    if customModel ~= 0 then
        freeCustomModel = GAME.RequestModel(customModel)
    end

    local freeWeaponAsset <const> = GAME.RequestWeaponAsset(weaponHash)
    local weaponObject = CreateWeaponObject(weaponHash, 1, coords.x, coords.y, coords.z, false, 1.0, customModel, false, true)
    freeWeaponAsset()

    if freeCustomModel then
        freeCustomModel()
    end

    ActivatePhysics(weaponObject)
    FreezeEntityPosition(weaponObject, true)
    SetEntityCollision(weaponObject, false, false)
    SetEntityHeading(weaponObject, GetEntityHeading(currentPreviewAnchor))
    placeCentered(weaponObject, coords)

    return weaponObject
end

local function unequipAllPreviewWeaponComponents(weapon)
    if not next(currentPreviewWeaponComponents) then
        return
    end

    for componentHash in pairs(currentPreviewWeaponComponents) do
        if m.IsWeaponCompEngraved(componentHash) then
            local oldPreviewEntity = currentPreviewEntity

            currentPreviewEntity = createPreviewWeaponObject(weapon.hash, currentArmory.gunPreviewCoords, 0)
            SetEntityHeading(currentPreviewEntity, GetEntityHeading(oldPreviewEntity))

            if oldPreviewEntity then
                DeleteEntity(oldPreviewEntity)
            end

            table.wipe(currentPreviewWeaponComponents)
            return
        else
            RemoveWeaponComponentFromWeaponObject(currentPreviewEntity, componentHash)
        end
    end

    table.wipe(currentPreviewWeaponComponents)
end

local function equipPreviewWeaponComponent(weapon, weaponComponent, onlyOne)
    local componentHash = weaponComponent.hash
    if currentPreviewWeaponComponents[componentHash] then
        return
    end

    if m.IsWeaponCompEngraved(componentHash) then
        for otherComponentHash, otherWeaponComponent in pairs(currentPreviewWeaponComponents) do
            if otherWeaponComponent.attachBone == weaponComponent.attachBone then
                currentPreviewWeaponComponents[otherComponentHash] = nil
            end
        end

        currentPreviewWeaponComponents[componentHash] = weaponComponent

        local oldPreviewEntity = currentPreviewEntity

        local weaponComponentModel = GetWeaponComponentTypeModel(componentHash)
        currentPreviewEntity = createPreviewWeaponObject(weapon.hash, currentArmory.gunPreviewCoords, weaponComponentModel)
        SetEntityHeading(currentPreviewEntity, GetEntityHeading(oldPreviewEntity))

        for otherComponentHash in pairs(currentPreviewWeaponComponents) do
            if componentHash ~= otherComponentHash then
                local otherWeaponComponentModel = GetWeaponComponentTypeModel(otherComponentHash)
                local freeModel = GAME.RequestModel(otherWeaponComponentModel)
                GiveWeaponComponentToWeaponObject(currentPreviewEntity, otherComponentHash)
                freeModel()
            end
        end

        if oldPreviewEntity then
            DeleteEntity(oldPreviewEntity)
        end

        return
    end

    if onlyOne then
        unequipAllPreviewWeaponComponents(weapon)
    else
        for otherComponentHash, otherWeaponComponent in pairs(currentPreviewWeaponComponents) do
            if otherWeaponComponent.attachBone == weaponComponent.attachBone then
                RemoveWeaponComponentFromWeaponObject(currentPreviewEntity, otherComponentHash)
                currentPreviewWeaponComponents[otherComponentHash] = nil
            end
        end
    end

    currentPreviewWeaponComponents[componentHash] = weaponComponent

    local weaponComponentModel = GetWeaponComponentTypeModel(componentHash)
    local freeModel = GAME.RequestModel(weaponComponentModel)
    GiveWeaponComponentToWeaponObject(currentPreviewEntity, componentHash)
    freeModel()
end

local function previewWeapon(weaponHash, coords, fov)
    if not weaponHash then
        destroyPreviewStuff()
        return
    end

    if not currentPreviewCam then
        currentPreviewAnchor = createPreviewAnchor(coords)
        currentPreviewCam = createPreviewCam(currentPreviewAnchor)

        m:ThreadNow(function()
            while currentPreviewCam do
                SetEntityLocallyInvisible(CPlayer().Ped, true)
                Wait(0)
            end

            SetEntityLocallyInvisible(CPlayer().Ped, false)
        end)
    end

    if fov then
        GAME.SetRotatingEntityCameraTarget(nil, 0.0, previewCamDistance(fov))
    end

    if currentPreviewWeaponHash == weaponHash then
        FreezeEntityPosition(currentPreviewEntity, true)
        placeCentered(currentPreviewEntity, coords)

        RenderScriptCams(true, false, 0, true, true)

        return
    end

    local oldPreviewEntity = currentPreviewEntity
    currentPreviewWeaponHash = weaponHash

    currentPreviewEntity = createPreviewWeaponObject(weaponHash, coords, 0)

    if oldPreviewEntity then
        DeleteEntity(oldPreviewEntity)
    end

    RenderScriptCams(true, false, 0, true, true)
end

local function openWeaponComponentsMenu(shop, category, itemIdx, weaponMenu, weapon, weaponComponents)
    local weaponComponentsMenu <const> = SEED.Classes.xMenu(("armory_%s_category_%s_%u_comps"):format(tostring(shop), category.id, itemIdx), i18n("attachments"), i18n("make_your_choice"), true, true)
    weaponComponentsMenu:SetMouseFocus(true)

    if weaponComponents[1] then
        equipPreviewWeaponComponent(weapon, weaponComponents[1], true)
    end

    for i = 1, #weaponComponents do
        local weaponComponent <const> = weaponComponents[i]

        local weaponComponentType = m.GetWeaponComponentAttachBoneType(weaponComponent.attachBone)
        if weaponComponentType == 'suppressor' and not currentArmory.sellsSuppressors then
            goto continue
        end

        local weaponComponentName = weapon:GetComponentName(weaponComponent.hashKey) or weaponComponent.hashKey
        local price = m.GetWeaponComponentPrice(weaponComponent.hash, weapon.hash)
        if price == nil then
            IO.Warn(("No price found for weapon component '%s' (%s)"):format(weaponComponentName, weaponComponent.hash))
            goto continue
        end

        local weaponComponentDesc = weapon:GetComponentDescription(weaponComponent.hashKey)
        local button = weaponComponentsMenu:AddButton(weaponComponentName):SetIcon('puzzle')
        if weaponComponentDesc then
            button:SetDescription(weaponComponentDesc)
        end

        local priceStr = eco.SLA(price, eco.AT.LIFE_COSTS, 'cash', true)
        button:SetRightText(priceStr)
        button:on("hovered", function()
            equipPreviewWeaponComponent(weapon, weaponComponent, true)
        end)

        button:on("buttonPress", function()
            if isLicenseMissing('customization', 0x7) then
                return
            end

            local isBlackMarket = shop.cashOnly == true
            paymentGateway.OpenPaymentMenu(price, not isBlackMarket, weaponComponentsMenu, function(paymentMethod)
                if not paymentMethod then
                    return
                end

                m:TriggerServerCallback("payAccessory", function(err)
                    if err then
                        currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                        GAME.Notification(errorMessage(err))
                        return
                    end

                    GAME.Notification(i18n("purchase_g_complete"))
                    SEED.PlayUiSound("purchase")
                    currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")
                end, paymentMethod, getShopId(shop), category.id, itemIdx, weaponComponent.hashKey)
            end, true, false, isBlackMarket)
        end)

        ::continue::
    end

    weaponComponentsMenu:on('close', function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer then return end
        unequipAllPreviewWeaponComponents(weapon)
    end)

    weaponMenu:SwitchTo(weaponComponentsMenu)
end

local function openChoosePersonalWeaponMenu(parentMenu, weaponItemName, cb, validateCb, options)
    local subtitle = options and options.subtitle or i18n("armories_choose_weapon_to_modify")
    local personalWeaponsMenu <const> = SEED.Classes.xMenu("armory_personal_weapons", i18n("armories_personal_weapons"), subtitle, true, true)

    local weapon = weaponsMod.GetWeapon(weaponItemName)

    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = playerInventory:GetItems(weaponItemName)

    local oldPreviewWeaponComponents = {}
    local oldPreviewTintIndex = GetWeaponObjectTintIndex(currentPreviewEntity)

    for componentHash, component in pairs(currentPreviewWeaponComponents) do
        oldPreviewWeaponComponents[#oldPreviewWeaponComponents + 1] = component
    end

    unequipAllPreviewWeaponComponents(weapon)

    if invItems[1] then
        local invItemExtra = invItems[1].extra
        local weaponComponents, weaponComponentsLen = weaponsMod.GetInventoryItemExtraWeaponComponents(weapon, invItemExtra)
        for i = 1, weaponComponentsLen do
            local weaponComponent = weaponComponents[i]
            equipPreviewWeaponComponent(weapon, weaponComponent, false)
        end

        SetWeaponObjectTintIndex(currentPreviewEntity, invItemExtra.tintIdx or 0)
    end

    for i = 1, #invItems do
        local invItem <const> = invItems[i]
        local button = personalWeaponsMenu:AddButton(invItem.label, i18n('armories_serial_number', invItem.uniqueId)):SetIcon('crosshair')
        button:SetRightText('➤')

        if options and options.setupButton then
            options.setupButton(button, invItem)
        end

        button:on("hovered", function()
            unequipAllPreviewWeaponComponents(weapon)

            local weaponComponents, weaponComponentsLen = weaponsMod.GetInventoryItemExtraWeaponComponents(weapon, invItem.extra)
            for j = 1, weaponComponentsLen do
                local weaponComponent = weaponComponents[j]
                equipPreviewWeaponComponent(weapon, weaponComponent, false)
            end

            SetWeaponObjectTintIndex(currentPreviewEntity, invItem.extra.tintIdx or 0)
        end)

        button:on("buttonPress", function()
            if validateCb then
                local err = validateCb(invItem)
                if err then
                    GAME.Notification(err)
                    return
                end
            end

            cb(personalWeaponsMenu, invItem, button)
        end)
    end

    personalWeaponsMenu:on('close', function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer and goingToMenu ~= parentMenu then return end
        unequipAllPreviewWeaponComponents(weapon)

        for i = 1, #oldPreviewWeaponComponents do
            equipPreviewWeaponComponent(weapon, oldPreviewWeaponComponents[i], false)
        end

        table.wipe(oldPreviewWeaponComponents)

        SetWeaponObjectTintIndex(currentPreviewEntity, oldPreviewTintIndex ~= -1 and oldPreviewTintIndex or 0)

        personalWeaponsMenu:Reset()
    end)

    parentMenu:SwitchTo(personalWeaponsMenu)
end

local function openWeaponTintsMenu(shop, category, itemIdx, weaponMenu, weapon)
    local weaponTintsMenu <const> = SEED.Classes.xMenu(("armory_%s_category_%s_%u_tints"):format(tostring(shop), category.id, itemIdx), i18n("tints"), i18n("make_your_choice"), true, true)
    weaponTintsMenu:SetMouseFocus(true)
    local weaponTints = m.GetWeaponTintData(weapon.hash)

    local function equipPreviewWeaponTint(weaponTint)
        if m.IsWeaponAnMK2Variant(weapon.hash) then
            return
        end

        SetWeaponObjectTintIndex(currentPreviewEntity, weaponTint.index)
    end

    if weaponTints[1] then
        equipPreviewWeaponTint(weaponTints[1])
    end

    for i = 1, #weaponTints do
    local blockedTints <const> = shop:GetBlockedTints()

        local weaponTint <const> = weaponTints[i]

        local weaponTintName = weaponTint.nameLabel and weaponTint.nameLabel ~= '' and SEED.GetLabelText(weaponTint.nameLabel, true) or ('#%u'):format(i)
        if blockedTints[weaponTint.nameLabel] then
            goto continue
        end

        local button = weaponTintsMenu:AddButton(weaponTintName ~= 'NULL' and weaponTintName or ('#%u'):format(i)):SetIcon('paintbrush')

        local weaponTintDesc = weaponTint.descLabel and weaponTint.descLabel ~= '' and SEED.GetLabelText(weaponTint.descLabel, true) or nil
        if weaponTintDesc and weaponTintDesc ~= 'NULL' then
            button:SetDescription(weaponTintDesc)
        end

        local priceStr = eco.SLA(weaponTint.price, eco.AT.LIFE_COSTS, "cash", true)
        button:SetRightText(priceStr)

        button:on("hovered", function()
            equipPreviewWeaponTint(weaponTint)
        end)

        button:on("buttonPress", function()
            if isLicenseMissing('customization', 0x7) then
                return
            end

            openChoosePersonalWeaponMenu(weaponTintsMenu, weapon.hashKey, function(choosePersonalWeaponsMenu, chosenItem)
                local isBlackMarket = shop.cashOnly == true
                paymentGateway.OpenPaymentMenu(weaponTint.price, not isBlackMarket, choosePersonalWeaponsMenu, function(paymentMethod)
                    if not paymentMethod then
                        return
                    end

                    weaponTintsMenu:Show(true)

                    m:TriggerServerCallback("payTint", function(err)
                        if err then
                            currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                            GAME.Notification(errorMessage(err))
                            return
                        end

                        GAME.Notification(i18n("purchase_g_complete"))
                        SEED.PlayUiSound("purchase")
                        currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")
                    end, paymentMethod, getShopId(shop), category.id, itemIdx, i, chosenItem and chosenItem.uniqueId)
                end, true, true, isBlackMarket)
            end, function(invItem)
                if invItem.extra.tintIdx == weaponTint.index then
                    return i18n('armories_tint_already_applied')
                end

                return nil
            end)
        end)

        ::continue::
    end

    weaponTintsMenu:on('close', function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer then return end

        if m.IsWeaponAnMK2Variant(weapon.hash) then
            return
        end

        SetWeaponObjectTintIndex(currentPreviewEntity, 0)
    end)

    weaponMenu:SwitchTo(weaponTintsMenu)
end

local function openWeaponRepairMenu(shop, category, itemIdx, item, weaponMenu, weapon)
    if isLicenseMissing('repair', 0x8) then
        return
    end

    if not CPlayer.GetCharacterInventory():HasItem(item.item) then
        GAME.Notification(i18n('armories_no_weapon_to_repair'))
        return
    end

    local function setupButton(button, invItem)
        local durability, maxDurability = m.GetWeaponDurability(weapon, invItem.extra)
        local price = m.GetWeaponRepairPrice(weapon, invItem.extra, item.price)
        local percentage = durability and math.floor(durability / maxDurability * 100) or 100

        button:SetDescription(('%s - %s'):format(i18n('armories_serial_number', invItem.uniqueId), i18n('armories_durability', percentage)))
        button:SetRightText(price and eco.SLA(price, eco.AT.LIFE_COSTS, 'cash', true) or nil)
    end

    openChoosePersonalWeaponMenu(weaponMenu, item.item, function(choosePersonalWeaponsMenu, invItem, button)
        local price = m.GetWeaponRepairPrice(weapon, invItem.extra, item.price)
        local isBlackMarket = shop.cashOnly == true

        paymentGateway.OpenPaymentMenu(eco.SA(price, eco.AT.LIFE_COSTS), not isBlackMarket, choosePersonalWeaponsMenu, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:TriggerServerCallback("payRepair", function(err)
                if err then
                    currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                    GAME.Notification(errorMessage(err))
                    return
                end

                GAME.Notification(i18n("armories_weapon_repaired"))
                SEED.PlayUiSound("purchase")
                currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")

                setupButton(button, invItem)
            end, paymentMethod, getShopId(shop), category.id, itemIdx, invItem.uniqueId)
        end, true, false, isBlackMarket)
    end, function(invItem)
        if not m.GetWeaponRepairPrice(weapon, invItem.extra, item.price) then
            return errorMessage(0x9)
        end

        return nil
    end, {
        subtitle = i18n('armories_choose_weapon_to_repair'),
        setupButton = setupButton
    })
end

local function openOwnedWeaponsRepairMenu(shop)
    if isLicenseMissing('repair', 0x8) then
        return
    end

    local wornWeapons = CPlayer.GetCharacterInventory():GetItems(function(invItem)
        local weapon = weaponsMod.GetWeapon(invItem.name)
        if not weapon then
            return false
        end

        local durability, maxDurability = m.GetWeaponDurability(weapon, invItem.extra or {})
        return durability ~= nil and durability < maxDurability
    end)

    if #wornWeapons == 0 then
        GAME.Notification(i18n('armories_no_weapon_to_repair'))
        return
    end

    local repairMenu <const> = SEED.Classes.xMenu("armory_repair_owned", i18n("repair"), i18n("armories_choose_weapon_to_repair"), true, true)
    local isBlackMarket = shop.cashOnly == true

    local function getPrice(weapon, invItem)
        return m.GetWeaponRepairPrice(weapon, invItem.extra, m.FindWeaponCategoryPrice(invItem.name))
    end

    local function setupButton(button, weapon, invItem)
        local durability, maxDurability = m.GetWeaponDurability(weapon, invItem.extra)
        local price = getPrice(weapon, invItem)
        local percentage = durability and math.floor(durability / maxDurability * 100) or 100

        button:SetDescription(('%s - %s'):format(i18n('armories_serial_number', invItem.uniqueId), i18n('armories_durability', percentage)))
        button:SetRightText(price and eco.SLA(price, eco.AT.LIFE_COSTS, 'cash', true) or nil)
    end

    for i = 1, #wornWeapons do
        local invItem <const> = wornWeapons[i]
        local weapon <const> = weaponsMod.GetWeapon(invItem.name)
        local button = repairMenu:AddButton(invItem.label):SetIcon('wrench')

        setupButton(button, weapon, invItem)

        button:on('buttonPress', function()
            local price = getPrice(weapon, invItem)
            if not price then
                GAME.Notification(errorMessage(0x9))
                return
            end

            paymentGateway.OpenPaymentMenu(eco.SA(price, eco.AT.LIFE_COSTS), not isBlackMarket, repairMenu, function(paymentMethod)
                if not paymentMethod then
                    return
                end

                m:TriggerServerCallback("payOwnedRepair", function(err)
                    if err then
                        currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                        GAME.Notification(errorMessage(err))
                        return
                    end

                    GAME.Notification(i18n("armories_weapon_repaired"))
                    SEED.PlayUiSound("purchase")
                    currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")

                    setupButton(button, weapon, invItem)
                end, paymentMethod, getShopId(shop), invItem.name, invItem.uniqueId)
            end, true, false, isBlackMarket)
        end)
    end

    repairMenu:on('close', function(triggeredByPlayer)
        if not triggeredByPlayer then return end
        repairMenu:Reset()
    end)

    armoryMenu:SwitchTo(repairMenu)
end

local function addBuyAmmoButton(shop, category, itemIdx, item, menu, weaponClipName)
    local clipPrice = m.GetClipPrice(weaponClipName)
    local weaponClipCfg = GlobalCFG.WeaponsClips[weaponClipName]
    local weaponClipLabel = weaponClipCfg.label
    local buyAmmoClipBtn = menu:AddNumeralList(i18n("armories_buy_clip", weaponClipLabel:lowerFirst()), 1, 100):SetIcon('shopping-cart')

    local price = nil

    if category.isAmmoCategory then
        price = item.price
    else
        price = clipPrice
    end

    local clipPriceStr = eco.SLA(price, eco.AT.LIFE_COSTS, "cash", true)
    buyAmmoClipBtn:SetDescription(i18n('armories_price', clipPriceStr))

    local amount = 1

    buyAmmoClipBtn:on('buttonPress', function()
        local isBlackMarket = shop.cashOnly == true
        paymentGateway.OpenPaymentMenu(price * amount, not isBlackMarket, menu, function(paymentMethod)
            if not paymentMethod then
                return
            end

            m:TriggerServerCallback("payAmmoClip", function(err)
                if err then
                    currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                    GAME.Notification(errorMessage(err))
                    return
                end

                GAME.Notification(i18n("purchase_g_complete"))
                SEED.PlayUiSound("purchase")
                currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")
            end, paymentMethod, getShopId(shop), category.id, itemIdx, weaponClipName, amount)
        end, true, false, isBlackMarket)
    end)

    buyAmmoClipBtn:on("listChange", function(listIndex)
        amount = listIndex

        local ammoPrice = eco.SLA(price * amount, eco.AT.LIFE_COSTS, "cash", true)
        buyAmmoClipBtn:SetDescription(i18n('armories_price', ammoPrice))
    end)
end

local function openParachuteConfigMenu(item, parentMenu)
    local menuId = "armory_gadget_parachute"
    local parachuteMenu <const> = SEED.Classes.xMenu("armory_gadget_parachute", i18n("parachute"), i18n("armories_configure_parachute"), true, true)

    local previewActive = false
    local selectedBagTint = CFG.Parachute.default.bagTint
    local currentBagTint = selectedBagTint
    local selectedSailTint = CFG.Parachute.default.sailTint
    local selectedSmokeRgb = CFG.Parachute.default.smokeRgb

    local PARACHUTE_SMOKE_OPTIONS <const> = {
        { label = i18n("armories_smoke_none"), rgb = nil },
        { label = i18nU("red"), rgb = { 255, 0, 0 } },
        { label = i18nU("orange"), rgb = { 255, 165, 0 } },
        { label = i18nU("yellow"), rgb = { 255, 255, 0 } },
        { label = i18nU("blue"), rgb = { 0, 0, 255 } },
        { label = i18nU("black"), rgb = { 20, 20, 20 } },
    }

    local parachuteBags = m.GetParachuteBags()
    table.sort(parachuteBags, function(a, b) return a.price < b.price end)

    local parachuteSails = m.GetParachuteSails()
    table.sort(parachuteSails, function(a, b) return a.price < b.price end)

    local ped = CPlayer().Ped
    local partialSkin = CPlayer.GetPartialSkin({ "bag", "bagTexture" })

    local function getParachuteSailComponentForPed(iBagIndex)
        return m.GetParachuteBagComponent(
            CPlayer().GetModel() == `mp_m_freemode_01`,
            GetPedDrawableVariation(ped, 11),
            GetPedDrawableVariation(ped, 9) ~= 0,
            iBagIndex
        )
    end

    local function startParachutePreview()
        if previewActive then return end
        previewActive = true
        destroyPreviewStuff()
        local drawable, texture = getParachuteSailComponentForPed(CFG.Parachute.default.bagTint)
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, drawable, texture, 0)
        currentArmory.npc:SetFocused(true)
    end

    local function stopParachutePreview()
        if not previewActive then return end
        previewActive = false
        currentArmory.npc:SetFocused(false)
    end

    local function updateBagPreview(iBagIndex, isSelected)
        if iBagIndex == currentBagTint and not isSelected then return end
        if isSelected then
            selectedBagTint = iBagIndex
        end

        currentBagTint = iBagIndex
        local drawable, texture = getParachuteSailComponentForPed(iBagIndex)
        CPlayer.SetPedComponentVariation(rageE.PedComponent.Bag, drawable, texture, 0)
    end

    local function restoreSkinPreview()
        stopParachutePreview()
        CPlayer.ApplyPartialSkin(partialSkin, true)
    end

    local function findPriceByIndex(list, index)
        for i = 1, #list do
            if list[i].index == index then
                return list[i].price
            end
        end

        return 0
    end

    local function getTotalPrice()
        local bagPrice = findPriceByIndex(parachuteBags, selectedBagTint)
        local sailPrice = findPriceByIndex(parachuteSails, selectedSailTint)
        return item.price + bagPrice + sailPrice
    end

    local function getGameLabel(labelName, fallbackIndex)
        if not labelName or labelName == '' then
            return ('#%s'):format(fallbackIndex)
        end

        local text = SEED.GetLabelText(labelName, true)
        if not text or text == 'NULL' then
            return ('#%s'):format(fallbackIndex)
        end

        return text
    end

    local refreshBuyBtnPrice
    local bagMenu <const> = SEED.Classes.xMenu(menuId .. "_bag", i18n("backpack"), i18n("armories_choose_bag_texture"), true, true)

    for i = 1, #parachuteBags do
        local bag <const> = parachuteBags[i]
        local bagBtn = bagMenu:AddButton(getGameLabel(bag.nameLabel, i)):SetIcon('backpack')

        if bag.price > 0 then
            bagBtn:SetRightText(eco.SLA(bag.price, eco.AT.LIFE_COSTS, "cash", true))
        else
            bagBtn:SetRightText(i18nU('free'))
        end

        bagBtn:on("hovered", function()
            updateBagPreview(bag.index, false)
        end)

        bagBtn:on("buttonPress", function()
            if CFG.PlayerRankFor.parachute.custom ~= "none" and not CPlayer.IsRank(CFG.PlayerRankFor.parachute.custom) then
                GAME.Notification(errorMessage(0x6))
                return
            end

            updateBagPreview(bag.index, true)
            refreshBuyBtnPrice()
            bagMenu:Show(false)
        end)
    end

    local bagSubmenuBtn = parachuteMenu:AddButton(i18n("backpack")):SetIcon('backpack')
    bagSubmenuBtn:SetRightText('➤')
    bagSubmenuBtn:on("buttonPress", function()
        parachuteMenu:SwitchTo(bagMenu)
    end)

    local sailMenu <const> = SEED.Classes.xMenu(menuId .. "_sail", i18n("canopy"), i18n("armories_choose_sail_tint"), true, true)

    for i = 1, #parachuteSails do
        local sail <const> = parachuteSails[i]
        local sailBtn = sailMenu:AddButton(getGameLabel(sail.nameLabel, i)):SetIcon('palette')

        local sailDesc = sail.descLabel ~= '' and SEED.GetLabelText(sail.descLabel, true) or nil
        if sailDesc and sailDesc ~= 'NULL' then
            sailBtn:SetDescription(sailDesc)
        end

        if sail.price > 0 then
            sailBtn:SetRightText(eco.SLA(sail.price, eco.AT.LIFE_COSTS, "cash", true))
        else
            sailBtn:SetRightText(i18nU('free'))
        end

        sailBtn:on("buttonPress", function()
            if CFG.PlayerRankFor.parachute.custom ~= "none" and not CPlayer.IsRank(CFG.PlayerRankFor.parachute.custom) then
                GAME.Notification(errorMessage(0x6))
                return
            end

            selectedSailTint = sail.index
            refreshBuyBtnPrice()
            sailMenu:Show(false)
        end)
    end

    local sailSubmenuBtn = parachuteMenu:AddButton(i18n("canopy")):SetIcon('wind')
    sailSubmenuBtn:SetRightText('➤')
    sailSubmenuBtn:on("buttonPress", function()
        parachuteMenu:SwitchTo(sailMenu)
    end)

    local smokeMenu <const> = SEED.Classes.xMenu(menuId .. "_smoke", i18n("armories_smoke"), i18n("armories_choose_smoke_color"), true, true)

    for i = 1, #PARACHUTE_SMOKE_OPTIONS do
        local smoke <const> = PARACHUTE_SMOKE_OPTIONS[i]
        local smokeBtn = smokeMenu:AddButton(smoke.label):SetIcon('cloud')

        smokeBtn:on("buttonPress", function()
            if CFG.PlayerRankFor.parachute.custom ~= "none" and not CPlayer.IsRank(CFG.PlayerRankFor.parachute.custom) then
                GAME.Notification(errorMessage(0x6))
                return
            end

            selectedSmokeRgb = smoke.rgb
            smokeMenu:Show(false)
        end)
    end

    parachuteMenu:AddButton(i18n("armories_smoke")):SetRightText('➤'):SetIcon('cloud'):on("buttonPress", function()
        parachuteMenu:SwitchTo(smokeMenu)
    end)

    local buyBtn = parachuteMenu:AddButton(i18n("armories_buy_parachute")):SetIcon('shopping-cart'):on("buttonPress", function()
        if CFG.PlayerRankFor.parachute.buy ~= "none" and not CPlayer.IsRank(CFG.PlayerRankFor.parachute.buy) then
            GAME.Notification(errorMessage(0x5))
            return
        end

        paymentGateway.OpenPaymentMenu(getTotalPrice(), true, parachuteMenu, function(paymentMethod)
            if not paymentMethod then return end

            local drawable, texture = getParachuteSailComponentForPed(selectedBagTint)
            local hash = GAME.GetHashNameForComponent(ped, rageE.PedComponent.Bag, drawable, texture)
            local fakeHash = hash == 0 and GAME.GetFakeHashNameForComponent(ped, rageE.PedComponent.Bag, drawable, texture) or nil

            restoreSkinPreview()

            m:EmitServerCb("payParachute", function(err)
                if err then
                    currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                    GAME.Notification(errorMessage(err) or err)
                    return
                end

                GAME.Notification(i18n("purchase_g_complete"))
                SEED.PlayUiSound("purchase")
                currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")
            end, paymentMethod, getShopId(currentArmory), hash, fakeHash, selectedBagTint, selectedSailTint, selectedSmokeRgb)
        end, true, true, false)
    end)

    parachuteMenu:on("open", function()
        currentArmory.npc:PlaySpeech("SHOP_BANTER", "SPEECH_PARAMS_FORCE")
        startParachutePreview()
    end)

    parachuteMenu:on("close", function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer then return end
        restoreSkinPreview()
    end)

    bagMenu:on("close", function(triggeredByPlayer, goingToMenu)
        if not triggeredByPlayer then return end
        updateBagPreview(selectedBagTint)
    end)

    refreshBuyBtnPrice = function()
        buyBtn:SetRightText(eco.SLA(getTotalPrice(), eco.AT.LIFE_COSTS, "cash", true))
    end

    refreshBuyBtnPrice()
    parentMenu:SwitchTo(parachuteMenu)
end

local function createCategoriesMenu(shop)
    armoryMenu:Reset()

    if not shop.exclusiveParachutes then
        local categoryManager = worldEditorMod.GetNodeManager('weapon-categories')

        for _, category in pairs(categoryManager and categoryManager:GetAllNodes() or {}) do
            category.menu = nil

local GROUP_ICONS <const> = {
    group_melee = "sword",
    group_pistol = "pistol",
    group_stungun = "zap",
    group_smg = "smg",
    group_shotgun = "shotgun",
    group_rifle = "rifle",
    group_mg = "rifle",
    group_sniper = "crosshair",
    group_heavy = "rocket",
    group_thrown = "bomb",
    group_fireextinguisher = "fire-extinguisher",
    group_petrolcan = "fuel",
}

local function getCategoryIcon(category)
    if category.isAmmoCategory then
        return "boxes"
    end

    if not category.isWeaponCategory then
        return "package"
    end

    local counts = {}
    local topGroup, topCount = nil, 0

    for i = 1, #category.items do
        local weapon = weaponsMod.GetWeapon(category.items[i].item)

        if weapon then
            local count = (counts[weapon.group] or 0) + 1

            counts[weapon.group] = count

            if count > topCount then
                topGroup, topCount = weapon.group, count
            end
        end
    end

    return GROUP_ICONS[topGroup] or "crosshair"
end

            local categoryItemsFiltered = {}

            for itemIdx = 1, #category.items do
                local item <const> = category.items[itemIdx]

                if shop:HasCategory(category.id) then
                    categoryItemsFiltered[#categoryItemsFiltered + 1] = item

                    if not category.menu then
                        local categoryMenu <const> = SEED.Classes.xMenu(("armory_%s_category_%s"):format(tostring(shop), category.id), category.label, i18n("make_your_choice"), true, true)
                        categoryMenu:SetMouseFocus(category.isWeaponCategory == true)

                        category.menu = categoryMenu
                        armoryMenu:AddSubmenu(categoryMenu):SetIcon(getCategoryIcon(category))
                    end

                    local button = nil
                    local weapon = category.isWeaponCategory and weaponsMod.GetWeapon(item.item) or nil

                    if weapon then
                        button = category.menu:AddButton(weapon:GetName() or item.item):SetIcon('crosshair')

                        local weaponDesc = weapon:GetDescription()
                        if weaponDesc then
                            button:SetDescription(weaponDesc)
                        end

                        button:SetRightText('➤')

                        button:on("hovered", function()
                            category.lastHoveredItem = item
                            previewWeapon(weapon.hash, currentArmory.gunPreviewCoords, item.fov)
                        end)
                    elseif category.isAmmoCategory then
                        addBuyAmmoButton(shop, category, itemIdx, item, category.menu, item.item)
                    else
                        button = category.menu:AddButton(item.label):SetIcon('package')

                        local priceStr = eco.SLA(item.price, eco.AT.LIFE_COSTS, "cash", true)
                        button:SetRightText(priceStr)

                        button:on("hovered", function()
                            category.lastHoveredItem = item
                            previewWeapon(nil)
                        end)
                    end

                    if not button then
                        goto skip
                    end

                    button:on("buttonPress", function()
                        local function buyWeapon(menu)
                            local isBlackMarket = shop.cashOnly == true
                            paymentGateway.OpenPaymentMenu(item.price, not isBlackMarket, category.menu, function(paymentMethod)
                                if not paymentMethod then
                                    return
                                end

                                m:TriggerServerCallback("pay", function(err)
                                    if err then
                                        currentArmory.npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                                        GAME.Notification(errorMessage(err))
                                        return
                                    end

                                    GAME.Notification(i18n("purchase_g_complete"))
                                    SEED.PlayUiSound("purchase")
                                    currentArmory.npc:PlaySpeech("SHOP_SELL", "SPEECH_PARAMS_FORCE")
                                end, paymentMethod, getShopId(shop), category.id, itemIdx)
                            end, true, false, isBlackMarket)
                        end

                        if weapon then
                            local weaponMenu = SEED.Classes.xMenu(("armory_%s_category_%s_%u"):format(tostring(shop), category.id, itemIdx), weapon:GetName() or item.item, i18n("make_your_choice"), true, true)
                            weaponMenu:SetMouseFocus(true)

                            local weaponName = weapon:GetName()
                            local buyWeaponBtn = weaponMenu:AddButton(i18n("armories_buy_item", weaponName and weaponName:lowerFirst() or item.item)):SetIcon('shopping-cart')

                            local weaponDesc = weapon:GetDescription()
                            if weaponDesc then
                                buyWeaponBtn:SetDescription(weaponDesc)
                            end

                            local priceStr = eco.SLA(item.price, eco.AT.LIFE_COSTS, "cash", true)
                            buyWeaponBtn:SetRightText(priceStr)

                            buyWeaponBtn:on("buttonPress", function()
                                buyWeapon(weaponMenu)
                            end)

                            local weaponClipName = m.GetWeaponClipNameFromAmmoType(weapon.ammo)
                            local clipPrice = m.GetClipPrice(weaponClipName)

                            if clipPrice then
                                addBuyAmmoButton(shop, category, itemIdx, item, weaponMenu, weaponClipName)
                            end

                            local weaponComponents = weapon:GetComponents(true)
                            local hasRealComponent = false

                            for i = #weaponComponents, 1, -1 do
                                local weaponComponent <const> = weaponComponents[i]

                                if weaponComponent.hash == MK2_UPGRADE_COMPONENT_UHASH then
                                    table.remove(weaponComponents, i)
                                    goto continue
                                end

                                if shop:GetBlockedComponents()[weaponComponent.hashKey] then
                                    table.remove(weaponComponents, i)
                                    goto continue
                                end
                                if weaponComponent.hash == MK2_UPGRADE_COMPONENT_UHASH then
                                    table.remove(weaponComponents, i)
                                    goto continue
                                end

                                if not weaponComponent.isDefault then
                                    hasRealComponent = true
                                end

                                ::continue::
                            end

                            if hasRealComponent then
                                local componentsBtn = weaponMenu:AddButton(i18n('attachments')):SetIcon('puzzle')
                                componentsBtn:SetRightText('➤')

                               componentsBtn:on('buttonPress', function()
                                    table.sort(weaponComponents, function(a, b)
                                        if a.type and b.type and a.type ~= b.type then
                                            return a.type < b.type
                                        end

                                        local aCompName = weapon:GetComponentName(a.hashKey)
                                        local bCompName = weapon:GetComponentName(b.hashKey)

                                        if aCompName then
                                            if bCompName then
                                                return aCompName < bCompName
                                            end

                                            return true
                                        end

                                        if bCompName then
                                            return false
                                        end

                                        return a.hashKey < b.hashKey
                                    end)

                                    openWeaponComponentsMenu(shop, category, itemIdx, weaponMenu, weapon, weaponComponents)
                                end)
                            end

                            local tintsNumber = getNumberOfWeaponTints(weapon.hash, false)

                            if tintsNumber > 0 then
                                local tintsBtn = weaponMenu:AddButton(i18n('tints')):SetIcon('palette')
                                tintsBtn:SetRightText('➤')

                                tintsBtn:on('buttonPress', function()
                                    openWeaponTintsMenu(shop, category, itemIdx, weaponMenu, weapon)
                                end)
                            end

                            if weapon.parameters.durability and m.GetRepairOptions() then
                                local repairBtn = weaponMenu:AddButton(i18n('repair')):SetIcon('wrench')
                                repairBtn:SetRightText('➤')

                                repairBtn:on('buttonPress', function()
                                    openWeaponRepairMenu(shop, category, itemIdx, item, weaponMenu, weapon)
                                end)
                            end

                            weaponMenu:on('close', function(triggeredByPlayer, goingToMenu)
                                if not triggeredByPlayer then return end
                                weaponMenu:Reset()
                            end)

                            category.menu:SwitchTo(weaponMenu)
                        else
                            buyWeapon(category.menu)
                        end
                    end)
                end

                :: skip ::
            end

            if category.menu and category.isWeaponCategory then
                category.menu:on("open", function()
                    currentArmory.npc:PlaySpeech("SHOP_BANTER", "SPEECH_PARAMS_FORCE")

                    if categoryItemsFiltered[1] then
                        local item <const> = category.lastHoveredItem or categoryItemsFiltered[1]
                        local weapon = weaponsMod.GetWeapon(item.item)
                        previewWeapon(weapon and weapon.hash, currentArmory.gunPreviewCoords, item.fov)
                    end
                end)

                category.menu:on("close", function(triggeredByPlayer, goingToMenu)
                    if not triggeredByPlayer then return end
                    destroyPreviewStuff()
                    shop.npc:SetFocused(true)
                end)
            end
        end
    end

    if shop.exclusiveParachutes or shop.canSellParachutes then
        local button = armoryMenu:AddButton(i18n("parachute")):SetIcon('umbrella')
        local priceStr = eco.SLA(CFG.Parachute.item.price, eco.AT.LIFE_COSTS, "cash", true)
        button:SetRightText('➤')
        button:SetDescription(i18n('armories_from_price', priceStr))
        button:on("buttonPress", function()
            openParachuteConfigMenu(CFG.Parachute.item, armoryMenu)
        end)
    end

    local repairsEnabled, soldWeaponsOnly = m.GetRepairOptions()
    if repairsEnabled and not soldWeaponsOnly and not shop.exclusiveParachutes then
        armoryMenu:AddButton(i18n("armories_repair_a_weapon")):SetIcon('wrench'):SetRightText('➤'):on("buttonPress", function()
            openOwnedWeaponsRepairMenu(shop)
        end)
    end

    armoryMenu:Refresh()
end

function m.OpenArmory(shop)
    if not armoryMenu:Show(true) then
        return
    end

    currentArmory = shop

    createCategoriesMenu(shop)

    shop.npc:SetFocused(true)

    local function onClose(_, goingToMenu)
        if goingToMenu then return end
        shop.npc:SetFocused(false)
        armoryMenu:removeListener("close", onClose)
    end

    armoryMenu:on("close", onClose)
end