--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')
local CFG = m:CFG()

local npcs = Modules.Get('npcs')

local worldEditorMod = Modules.Get('world-editor')

local ui = Modules.Get('ui')

local inventory = Modules.Get('inventory')

local banking = Modules.Get('banking-gta5')

local shopCam = nil
local isShopOpen = false
local isShopOpening = false
local isShopClosing = false
local CAMERA_EXIT_DURATION <const> = 500
local DEFAULT_CAM <const> = { zOffset = 0.0, dist = 1.8, pitch = 4.0 }
local CATEGORY_CAM_PITCH <const> = 4.0
local hideTimer = nil
local stopPedIdleShopAnim = nil
local previewPed = nil
local shopUiData = nil
local clothesInfos = nil

local brandBlockers = {}

local scareZones = {}

local INTERFACE_ID <const> = 'clothingShop'

local function setShopInterfaceVisible(visible)
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = INTERFACE_ID, data = { visible = visible } })
end

function m.IsShopBusy()
    return isShopOpen or isShopOpening or isShopClosing
end

function m.SetBrandBlocker(brand, blocker)
    brandBlockers[brand] = blocker
end

function m.IsBrandBlocked(brand)
    local blocker = brandBlockers[brand]
    return blocker ~= nil and blocker() == true
end

function m.SetScareZone(id, zone)
    scareZones[id] = zone
    local manager <const> = worldEditorMod.GetNodeManager('clothes-shops')
    if not manager then
        return
    end

    for _, shop in pairs(manager:GetAllNodes()) do
        shop:UpdateFear()
    end
end

function m.IsShopScared(shop)
    for _, zone in pairs(scareZones) do
        if zone.brand == shop.brand and #(shop.npc.coords - zone.coords) <= zone.radius then
            return true
        end
    end

    return false
end

local function canChangeClothes()
    if CPlayer.IsPedFreemode() then
        return true
    end

    GAME.Notification(i18nU(m.PayErrorsMessage[m.PAY_ERRORS.NOT_FREEMODE]))
    return false
end

function m.SendShopUiData()
    if isShopOpen and shopUiData then
        ui.vueUi:SendMessage(shopUiData)
    end
end

local partialSkinIdsToDump = Utils.Table.Concat(CPlayer.GetPartialSkinIdsFromType('component'), CPlayer.GetPartialSkinIdsFromType('prop'))

local disableRotationTick = false

m.currentShopSpot = nil
m.currentHome = nil
m.PartialSkin = nil

function m.RefreshOwnedSkin()
    m.PartialSkin = CPlayer.GetPartialSkin(partialSkinIdsToDump)
end

local function getPlayerCashAmount()
    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = playerInventory.items

    for i = 1, #invItems do
        local invItem = invItems[i]
        if invItem.name == 'cash' then
            return invItem.amount
        end
    end

    return 0
end

local function disableControls()
    m:ThreadNow(function()
        while isShopOpen or (hideTimer and ((GetGameTimer() - hideTimer) < CAMERA_EXIT_DURATION)) do
            if previewPed then
                SetEntityHeading(previewPed.id, previewPed.heading)
            end

            if disableRotationTick then
                GAME.DisableRotatingCameraThisFrame(true)
            end

            DisableFrontendThisFrame()
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()
            EnableControlAction(0, 249 , true)
            Wait(0)
        end
    end)
end

local function getShopBrandImgUrl(shopBrandInfo)
    local blipInfo = shopBrandInfo.blipInfo
    if not blipInfo then
        local defaultBrandInfo = m.GetShopBrandInfo(m.ShopBrands.BINCO)
        blipInfo = defaultBrandInfo and defaultBrandInfo.blipInfo
    end

    if not blipInfo then
        return nil
    end

    return ("https://nui-img/%s/%s"):format(blipInfo.dict, blipInfo.tex)
end

function m.DisableRotation(state)
    disableRotationTick = state
end

function m.ProcessItems(itemsToProcess)
    local processItems = {}

    for i = 1, #itemsToProcess do
        local item = itemsToProcess[i]

        local found, componentId, isProp, isFake = m.GetClotheInfo(item.h)
        if not found or not componentId then
            IO.Debug("No tex found for drawableId %s and hash %s", item.d, item.h)
            goto continue
        end

        local clothCategory = (not isProp and m.ClothesCategories.Components[componentId])
            or (isProp and m.ClothesCategories.Props[componentId])
        local itemName = clothCategory and clothCategory.item

        local itemData = {
            h = (not isFake) and item.h or nil,
            fh = isFake and item.h or nil,
            n = m.GetClotheLabel(item.h, isProp, isFake)
        }

        local optionnalComponents = item.oc

        if itemName and itemName == 'top' and optionnalComponents then
            for j = 1, #optionnalComponents do
                local optionnalComponentData = optionnalComponents[j]

                local optFound, optionnalComponentId, optIsProp, optIsFake = m.GetClotheInfo(optionnalComponentData.h)
                if optFound and not optIsProp then
                    if optionnalComponentId == rageE.PedComponent.Undershirt then
                        itemData.uh = (not optIsFake) and optionnalComponentData.h or nil
                        itemData.ufh = optIsFake and optionnalComponentData.h or nil
                    elseif optionnalComponentId == rageE.PedComponent.Decal then
                        itemData.dh = (not optIsFake) and optionnalComponentData.h or nil
                        itemData.dfh = optIsFake and optionnalComponentData.h or nil
                    end
                end
            end
        end

        processItems[#processItems + 1] = {
            name = itemName,
            data = itemData
        }

        ::continue::
    end

    return processItems
end

function m.GetClotheCategory(hash)
    local found, componentId, isProp = m.GetClotheInfo(hash)
    if not found or not componentId then
        IO.Debug("No tex found")
        return nil
    end

    if not isProp and m.ClothesCategories.Components[componentId] then
        return m.ClothesCategories.Components[componentId]
    elseif isProp and m.ClothesCategories.Props[componentId] then
        return m.ClothesCategories.Props[componentId]
    else
        IO.Debug("No category cfg found")
        return nil
    end
end

function m.UpdateShopCam(boneId, zOffset, dist, pitch)
    if isShopClosing then return end

    zOffset = zOffset or 0.0
    dist = dist or 1.0
    pitch = pitch or CATEGORY_CAM_PITCH

    if shopCam then
        GAME.SetRotatingEntityCameraTarget(boneId, zOffset, dist, nil, nil, pitch)
    else
        shopCam = GAME.CreateRotatingEntityCamera(CPlayer().Ped, { bone = boneId, zOffset = zOffset, distFromEntity = dist, headingOffset = 0.0, pitch = pitch, sideOffset = GAME.PANEL_CAM_SIDE_OFFSET, maxDist = DEFAULT_CAM.dist })
    end

    GAME.ZoomEntityCameraBy(1)
end

function m.ResetShopCam()
    m.SetShopTopHidden(false)
    m.UpdateShopCam(nil, DEFAULT_CAM.zOffset, DEFAULT_CAM.dist, DEFAULT_CAM.pitch)
end

function m.BeginShopClose()
    if not isShopOpen or isShopClosing or not shopCam then return end
    isShopClosing = true
    hideTimer = GetGameTimer()

    GAME.DestroyCamSmooth(shopCam, CAMERA_EXIT_DURATION, function()
        isShopClosing = false
    end)
    shopCam = nil
end

function m.CloseShop()
    if not isShopOpen then return end
    m.BeginShopClose()
    isShopOpen = false
    shopUiData = nil

    setShopInterfaceVisible(false)
    ui.vueUi:Unfocus(INTERFACE_ID)

    DisplayRadar(true)
    ui.ChangeRoleplayHudVisibility(true)

    m.ClearBasket()

    m.currentShopSpot = nil

    if m.currentJobWardrobe and m.currentJobWardrobe.onClosed then
        m.currentJobWardrobe.onClosed()
    end

    if m.currentHome and m.currentHome.onClosed then
        m.currentHome.onClosed()
    end

    m.currentJobWardrobe = nil
    m.currentHome = nil

    if stopPedIdleShopAnim then
        stopPedIdleShopAnim()
        stopPedIdleShopAnim = nil
    end

    if previewPed then
        FreezeEntityPosition(previewPed.id, previewPed.wasFrozen)
        previewPed = nil
    end

    inventory.SetInventoryOpenable(true)
end

function m.GetWardrobeUiContext()
    if m.currentJobWardrobe then
        return { kind = 'job', canBrowse = true, canRegister = true, canPublish = m.currentJobWardrobe.canManage == true }
    end

    if m.currentHome then
        return { kind = 'home', canBrowse = false, canRegister = true, canPublish = false }
    end

    return { kind = 'shop', canBrowse = true, canRegister = true, canPublish = true }
end

local function sendBankAccounts()
    if not banking then
        return
    end

    banking.GetBankAccounts(function(bankAccounts)
        bankAccounts = bankAccounts or {}

        ui.vueUi:SendMessage({
            action = 'clothingShop_setBankAccounts',
            bankAccounts = bankAccounts,
            selectedBankId = bankAccounts[1] and bankAccounts[1].id or ''
        })
    end)
end

local function openShopUI(data, payloadOverrides)
    if data.clothes then
        clothesInfos = data.clothes
    end

    local clothesOverrides = nil
    if clothesInfos then
        clothesOverrides = m.BuildClothesOverrides(clothesInfos)
    end

    isShopOpen = true
    disableRotationTick = false

    local isVip = CPlayer.IsRank('vip+')
    local wornCategories = m.GetCategoriesOfWornComponent()

    local ped = CPlayer().Ped
    previewPed = { id = ped, heading = GetEntityHeading(ped), wasFrozen = IsEntityPositionFrozen(ped) }
    FreezeEntityPosition(ped, true)
    disableControls()

    local stopAnim = GAME.StartPedIdleShopAnim(ped)
    if not isShopOpen then
        stopAnim()
        return
    end

    stopPedIdleShopAnim = stopAnim
    SetEntityHeading(ped, previewPed.heading)
    m.ResetShopCam()

    m.PartialSkin = CPlayer.GetPartialSkin(partialSkinIdsToDump)

    ui.ChangeRoleplayHudVisibility(false)
    Wait(0)

    DisplayRadar(false)

    local message = {
        action = 'clothingShop_setInfos',
        isAdmin = false,
        clothesOverrides = clothesOverrides,
        outfits = {
            registerPrice = CFG.RegisterOutfitPrice,
            data = m.outfits
        },
        personalOutfits = m.SetPersonalOutfits(data.personalOutfits or {}),
        maxOutfits = data.maxOutfits or 20,
        context = m.GetWardrobeUiContext(),
        isVip = isVip,
        playerMoney = {
            cash = getPlayerCashAmount(),
            bank = data.bankAmount
        },
        worn = {
            categories = wornCategories
        },
        categoriesOrder = m.categoriesOrder
    }

    for key, value in pairs(payloadOverrides) do
        message[key] = value
    end

    shopUiData = message
    setShopInterfaceVisible(true)
    ui.vueUi:Focus(true, true, INTERFACE_ID)

    inventory.SetInventoryOpenable(false)

    sendBankAccounts()
end

function m.OpenShop(shopSpot, wardrobeOnly)
    if isShopOpen or isShopOpening or isShopClosing then return end
    if SEED.Classes.xMenu.IsAnyMenuOpened() or not canChangeClothes() then
        return
    end

    local shopBrandInfo = m.GetShopBrandInfo(shopSpot.brand)
    if not shopBrandInfo then
        IO.Debug("No shop brand info found for brand", shopSpot.brand)
        GAME.Notification(i18nU('generic_error'))
        return
    end

    local shopInfosData = {
        name = shopBrandInfo.name or i18n("node_type_clothes_shops_label"),
        img = getShopBrandImgUrl(shopBrandInfo)
    }

    if shopBrandInfo.blipInfo then
        shopInfosData.description = shopBrandInfo.blipInfo.content[2].leftText
    else
        shopInfosData.description = i18n("clothes_shops_default_description")
    end

    local brand = shopSpot.restricted and shopSpot.brand
    isShopOpening = true

    m.EnsureCatalogStreamed(CPlayer.GetModel())

    m:TriggerServerCallback('getClothesOutfitsInfos', function(data)
        isShopOpening = false
        if data.err then
            local errorMessage = m.PayErrorsMessage[data.err]
            if errorMessage then
                GAME.Notification(i18nU(errorMessage))
            end

            return
        end

        if not data.bankAmount then
            IO.Debug("No bank amount found when opening clothes shop")
            GAME.Notification(i18nU('generic_error'))
            return
        end

        if data.outfits then
            local noUsed = nil
            noUsed, m.outfits, m.outfitsById = m.FormatOutfitsForNui(data.outfits, true)
            m.UpdateLastOutfitsFetchOptions(m.SORT_METHODS.POPULARITY, m.SORT_DIRECTION.DESC)
        end

        m.currentShopSpot = shopSpot

        if wardrobeOnly then
            shopInfosData.description = i18nU('job_wardrobe_description')
        end

        openShopUI(data, {
            isAdmin = not wardrobeOnly and CPlayer.HasPermission('set_clothes_prices') or false,
            shopInfos = shopInfosData,
            catalogFilter = {
                ped = CPlayer.GetModel(),
                brand = shopSpot.brand
            },
            wardrobe = wardrobeOnly and { kind = 'shop', mode = 'outfits', canManage = false } or nil
        })
    end, brand)
end

function m.OpenJobWardrobe(job, mode, onClosed, catalogBrand)
    local function abort()
        if onClosed then
            onClosed()
        end
    end

    if isShopOpen or isShopOpening or isShopClosing then
        abort()
        return
    end

    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        abort()
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n("getting_changed"))
        abort()
        return
    end

    if not canChangeClothes() then
        abort()
        return
    end

    isShopOpening = true
    m.EnsureCatalogStreamed(CPlayer.GetModel())

    m:TriggerServerCallback('getJobWardrobeInfos', function(data)
        isShopOpening = false
        if data.err then
            local errorMessage = m.PayErrorsMessage[data.err]
            if errorMessage then
                GAME.Notification(i18nU(errorMessage))
            end

            abort()
            return
        end

        local noUsed = nil
        noUsed, m.outfits, m.outfitsById = m.FormatOutfitsForNui(data.outfits, true)
        m.UpdateLastOutfitsFetchOptions(m.SORT_METHODS.POPULARITY, m.SORT_DIRECTION.DESC)

        m.currentHome = nil
        m.currentJobWardrobe = { id = job.id, mode = mode, canManage = data.canManage, onClosed = onClosed }

        openShopUI(data, {
            shopInfos = {
                name = job.name,
                description = i18nU('job_wardrobe_description'),
                img = getShopBrandImgUrl({})
            },
            catalogFilter = { ped = CPlayer.GetModel(), brand = mode == 'full' and catalogBrand or m.ShopBrands.BINCO },
            wardrobe = {
                kind = 'job',
                jobId = job.id,
                mode = mode,
                canManage = data.canManage,
                grades = data.grades,
                outfitsCount = data.outfitsCount or #(data.outfits or {})
            }
        })
    end, job.id)
end

function m.OpenHomeWardrobe(onClosed)
    local function abort()
        if onClosed then
            onClosed()
        end
    end

    if isShopOpen or isShopOpening or isShopClosing or SEED.Classes.xMenu.IsAnyMenuOpened() then
        abort()
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.DisableClothesChanges) then
        GAME.Notification(i18n("getting_changed"))
        abort()
        return
    end

    if not canChangeClothes() then
        abort()
        return
    end

    isShopOpening = true
    m:TriggerServerCallback('getHomeWardrobeInfos', function(data)
        isShopOpening = false
        if not data or data.err then
            local errorMessage = data and m.PayErrorsMessage[data.err]
            if errorMessage then
                GAME.Notification(i18nU(errorMessage))
            end

            abort()
            return
        end

        m.outfits, m.outfitsById = {}, {}
        m.UpdateLastOutfitsFetchOptions(m.SORT_METHODS.POPULARITY, m.SORT_DIRECTION.DESC)

        m.currentJobWardrobe = nil
        m.currentHome = { onClosed = onClosed }

        openShopUI(data, {
            shopInfos = {
                name = i18nU('cloakroom'),
                description = i18nU('job_wardrobe_description'),
                img = getShopBrandImgUrl({})
            },
            catalogFilter = { ped = CPlayer.GetModel(), brand = m.ShopBrands.BINCO },
            wardrobe = { kind = 'home', mode = 'outfits', canManage = false, outfitsCount = 0 }
        })
    end)
end

SEED.On('playerDied', function()
    if not isShopOpen then
        return
    end

    m.CloseShop()
end)
