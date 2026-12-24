--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')
local CFG = m:CFG()

local ui = Modules.Get('ui')

local eco = Modules.Get('economy')

local ACTION_PREFIX <const> = 'clothingShop_'

local function getTexturePriceInput(cb)
    local inputBox = SEED.Classes.InputBox(i18nU('amount'), {
        type = 'text',
        maxCharacters = 10
    })

    inputBox:on('confirmed', function(result)
        inputBox:Close()

        if result ~= '' then
            result = tonumber(result)

            if math.type(result) ~= 'integer' or result < 0 or result > 0xFFFFFFFF then
                GAME.Notification(i18nU('invalid_amount'))
                return
            end
        else
            result = nil
        end

        local unscaledPrice = nil
        if result then
            unscaledPrice = result / CFG.Multiplier
            unscaledPrice = eco.UnscaleAmount(unscaledPrice, eco.AT.LIFE_COSTS)
        end

        cb(result, unscaledPrice)
    end)
end

local clothesNuiMessages = {
    ['updateCategory'] = function(data, cb)
        if data.categoryId == 0x10000 then
            m.ResetShopCam()
            cb('ok')
            return
        end

        local drawableId = data.d
        local tex = data.h
        if not drawableId or not tex then
            IO.Debug("No drawableId or no tex when trying to select clothe")
            cb({ error = i18nU('generic_error') })
            return
        end

        local clotheCategory = m.GetClotheCategory(tex)
        if not clotheCategory then
            IO.Debug("No clothe category found for tex %s", tex)
            cb({ error = i18nU('generic_error') })
            return
        end

        m.UpdateShopCam(clotheCategory.boneId, clotheCategory.zOffset, clotheCategory.dist)
        m.SetShopTopHidden(clotheCategory.item == 'accessory' or clotheCategory.item == 'left_wrist' or clotheCategory.item == 'right_wrist')
        cb('ok')
    end,
    ['resetCamera'] = function(_, cb)
        m.ResetShopCam()
        cb('ok')
    end,
    ['getPersonalOutfits'] = function(_, cb)
        local outfits = m.RefreshPersonalOutfits()

        if outfits.errorMsg then
            cb({ error = i18nU(outfits.errorMsg) })
            return
        end

        cb(outfits)
    end,
    ['prepareWearOutfit'] = function(data, cb)
        if not data.outfitId then
            cb({ error = i18nU('generic_error') })
            return
        end

        local plan = m.PrepareWearOutfit(data.outfitId)

        if plan.errorMsg then
            cb({ error = i18nU(plan.errorMsg) })
            return
        end

        cb(plan)
    end,
    ['wearOutfit'] = function(data, cb)
        local paymentMethod = data.paymentMethod
        if not data.outfitId or (paymentMethod ~= nil and (type(paymentMethod) ~= 'number' or paymentMethod < 1 or paymentMethod > 3)) then
            cb({ error = i18nU('generic_error') })
            return
        end

        local result = m.WearOutfit(data.outfitId, data.deposit == true, paymentMethod, data.selectedBankId)

        if not result.success then
            cb({ error = i18nU(result.errorMsg) })
            return
        end

        local outfits = m.RefreshPersonalOutfits()
        cb(outfits.errorMsg and 'ok' or outfits)
    end,
    ['publishOutfit'] = function(data, cb)
        local result = data.outfitId and m.ManagePersonalOutfit('publish', data.outfitId)

        if not result or not result.success then
            cb({ error = i18nU(result and result.errorMsg or 'generic_error', result and result.errorMsgParam) })
            return
        end

        cb(m.RefreshPersonalOutfits())
    end,
    ['unpublishOutfit'] = function(data, cb)
        local result = data.outfitId and m.ManagePersonalOutfit('unpublish', data.outfitId)

        if not result or not result.success then
            cb({ error = i18nU(result and result.errorMsg or 'generic_error') })
            return
        end

        cb(m.RefreshPersonalOutfits())
    end,
    ['renameOutfit'] = function(data, cb)
        local result = data.outfitId and type(data.label) == 'string' and m.ManagePersonalOutfit('rename', data.outfitId, data.label)

        if not result or not result.success then
            cb({ error = i18nU(result and result.errorMsg or 'generic_error') })
            return
        end

        cb(m.RefreshPersonalOutfits())
    end,
    ['depositOutfit'] = function(data, cb)
        local result = data.outfitId and m.ManagePersonalOutfit('deposit', data.outfitId)

        if not result or not result.success then
            cb({ error = i18nU(result and result.errorMsg or 'generic_error') })
            return
        end

        Wait(300)
        m.RefreshOwnedSkin()

        cb(m.RefreshPersonalOutfits())
    end,
    ['buyOutfit'] = function(data, cb)
        local paymentMethod = data.paymentMethod
        if not data.outfitId or type(paymentMethod) ~= 'number' or paymentMethod < 1 or paymentMethod > 3 then
            cb({ error = i18nU('generic_error') })
            return
        end

        local p = promise.new()
        m:EmitServerCb("payClothesItems", function(err)
            p:resolve(err or false)
        end, paymentMethod, {}, { data.outfitId }, m.currentJobWardrobe and m.currentJobWardrobe.id or nil, data.selectedBankId)

        local err = Citizen.Await(p)
        if err then
            cb({ error = i18nU(m.PayErrorsMessage[err] or m.PayErrorsMessage[m.PAY_ERRORS.UNKNOWN]) })
            return
        end

        GAME.Notification(i18n("purchase_g_complete"))
        SEED.PlayUiSound("purchase")

        local outfits = m.RefreshPersonalOutfits()
        cb(outfits.errorMsg and 'ok' or outfits)
    end,
    ['deletePersonalOutfit'] = function(data, cb)
        local result = data.outfitId and m.ManagePersonalOutfit('delete', data.outfitId)

        if not result or not result.success then
            cb({ error = i18nU(result and result.errorMsg or 'generic_error') })
            return
        end

        cb(m.RefreshPersonalOutfits())
    end,
    ['selectClothe'] = function(data, cb)
        if data.outfitId then
            if not m.PreviewOutfit(data.outfitId, data.isBasketItem) then
                cb({
                    error = i18nU('generic_error')
                })

                return
            end

            cb('ok')
            return
        end

        local items = data.items
        if not items then
            cb({ error = i18nU('generic_error') })
            return
        end

        local ignoreTorsoProcess = false
        for i = 1, #items do
            local item = items[i]
            local drawableId = item.d
            local tex = item.h
            local uniqueCategoryId = item.categoryId
            if not drawableId or not tex or not uniqueCategoryId then
                IO.Debug("No drawableId or no tex when trying to select clothe")
                cb({
                    error = i18nU('generic_error')
                })

                return
            end

            local categoryUtils = m.categoriesUtils[uniqueCategoryId]
            if not categoryUtils then
                IO.Debug("No categoryUtils found for uniqueCategoryId %s", uniqueCategoryId)
                cb({ error = i18nU('generic_error') })
                return
            end
            if categoryUtils.componentId == rageE.PedComponent.Undershirt or categoryUtils.componentId == rageE.PedComponent.Decal then
                IO.Debug("Ignoring torso process")
                ignoreTorsoProcess = true
            end

            if not m.PreviewClothe(uniqueCategoryId, drawableId, tex, item.isBasketItem, ignoreTorsoProcess) then
                cb({
                    error = i18nU('generic_error')
                })

                return
            end
        end

        cb('ok')
    end,
    ['unselectClothe'] = function(data, cb)
        if data.outfitId then
            if not m.UnpreviewOutfit(data.outfitId, data.isBasketItem) then
                cb({
                    error = i18nU('generic_error')
                })

                return
            end

            cb('ok')
            return
        end

        local items = data.items
        if not items then
            cb({ error = i18nU('generic_error') })
            return
        end

        for i = 1, #items do
            local item = items[i]
            local uniqueCategoryId = item.categoryId
            if not uniqueCategoryId then
                IO.Debug("No categoryId when trying to unselect clothe")
                cb({
                    error = i18nU('generic_error')
                })

                return
            end

            m.UnpreviewClothe(uniqueCategoryId, item.isBasketItem)
        end

        cb('ok')
    end,
    ['getOutfits'] = function(data, cb)
        local pageIndex = data.pageIndex
        local sortMethod = data.sortMethod
        local sortDirection = data.sortDirection
        if not pageIndex or not sortMethod or not sortDirection then
            cb({ error = i18nU('generic_error') })
            return
        end

        local jobId = m.currentJobWardrobe and m.currentJobWardrobe.id or nil
        local result = m.GetOutfits(pageIndex, sortMethod, sortDirection, data.customCategories?.forced, data.customCategories?.blocked, data.searchString, jobId)
        if result.err then
            local errorMessage = m.PayErrorsMessage[result.err] or m.PayErrorsMessage[0x1]
            cb({ error = i18nU(errorMessage) })
            return
        end

        cb(result)
    end,
    ['removeOutfit'] = function(data, cb)
        local outfitId = data.outfitId
        if not outfitId then
            cb({ error = i18n('generic_error') })
            return
        end

        local result = m.RemoveOutfit(outfitId)
        if not result.success then
            cb({ error = i18nU(result.errorMsg) })
            return
        end

        cb('ok')
    end,
    ['checkRegisterOutfit'] = function(_, cb)
        local result = m.CanRegisterOutfit()

        if not result.success then
            cb({ error = i18nU(result.errorMsg) })
            return
        end

        cb('ok')
    end,
    ['registerOutfit'] = function(data, cb)
        local result = m.RegisterOutfit(data.label)

        if not result.success then
            cb({ error = i18nU(result.errorMsg, result.errorMsgParam) })
            return
        end

        cb(m.RefreshPersonalOutfits())
    end,
    ['setOutfitMinGrade'] = function(data, cb)
        if not m.currentJobWardrobe or not m.currentJobWardrobe.canManage then
            cb({ error = i18nU('generic_error') })
            return
        end

        m:EmitServerCb('setOutfitMinGrade', function(err, gradeLabel)
            if err then
                local errorMessage = i18nU(m.PayErrorsMessage[err] or 'generic_error')
                GAME.Notification(errorMessage)
                cb({ error = errorMessage })
                return
            end

            if gradeLabel then
                GAME.Notification(i18n('outfit_min_grade_applied', gradeLabel))
            else
                GAME.Notification(i18n('outfit_min_grade_removed'))
            end

            cb('ok')
        end, m.currentJobWardrobe.id, data.outfitId, data.gradeId)
    end,
    ['toggleFullFocus'] = function(data, cb)
        m.DisableRotation(data.prevent)
        cb('ok')
    end,
    ['ready'] = function(_, cb)
        m.SendShopUiData()
        cb('ok')
    end,
    ['buyBasket'] = function(data, cb)
        local clothes = data.clothes
        if type(clothes) ~= 'table' or #clothes == 0 then
            IO.Debug("No payload when trying to buy basket")
            cb({ error = i18nU('generic_error') })
            return
        end

        local paymentMethod = data.paymentMethod
        if type(paymentMethod) ~= 'number' or paymentMethod < 1 or paymentMethod > 3 then
            IO.Debug("Invalid payment method: ", paymentMethod)
            cb({ error = i18nU('generic_error') })
            return
        end

        local clothesItems = m.ProcessItems(clothes)
        m:EmitServerCb("payClothesItems", function(err)
            if err then
                local errorMessage = m.PayErrorsMessage[err] or m.PayErrorsMessage[0x1]
                IO.Debug("Error while buying clothes: ", errorMessage)
                cb({ error = i18nU(errorMessage) })
                return
            end

            GAME.Notification(i18n("purchase_g_complete"))
            cb('ok')
        end, paymentMethod, clothesItems, {}, m.currentJobWardrobe and m.currentJobWardrobe.id or nil, data.selectedBankId)
    end,
    ['setTexturesPrice'] = function(data, cb)
        getTexturePriceInput(function(price, unscaledPrice)
            m:EmitServerCb('setTexturesPrice', function(err, oldPrices)
                if err then
                    return
                end

                local payload = {
                    action = 'clothingShop_applyNewTexturesPrice',
                    hashes = data.hashes,
                    drawable = data.drawable
                }

                if unscaledPrice then
                    payload.newPrice = price
                else
                    payload.newPrices = oldPrices
                end

                ui.vueUi:SendMessage(payload)
            end, data.hashes, unscaledPrice)
        end)

        cb('ok')
    end,
    ['setTexturePrice'] = function(data, cb)
        getTexturePriceInput(function(price, unscaledPrice)
            m:EmitServerCb('setTexturePrice', function(err, oldPrice)
                if err then
                    return
                end

                ui.vueUi:SendMessage({
                    action = 'clothingShop_applyNewTexturesPrice',
                    hashes = { data.hash },
                    drawable = data.drawable,
                    newPrice = unscaledPrice and price or oldPrice
                })
            end, data.hash, unscaledPrice)
        end)

        cb('ok')
    end,
    ['beginClose'] = function(data, cb)
        m.BeginShopClose()
        cb('ok')
    end,
    ['hideUi'] = function(data, cb)
        m.CloseShop()
        cb('ok')
    end,
    ['requestCatalog'] = function(data, cb)
        if m.catalogReady then
            m:ThreadNow(function()
                m.StreamLoadCatalog(true)
            end)
        end

        cb('ok')
    end
}

clothesNuiMessages['hideUI'] = clothesNuiMessages['hideUi']

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local action = data?.action
        if type(action) ~= 'string' or action:sub(1, #ACTION_PREFIX) ~= ACTION_PREFIX then
            return
        end

        local handler = clothesNuiMessages[action:sub(#ACTION_PREFIX + 1)]
        if not handler then
            cb('ok')
            return
        end

        handler(data, cb)
    end)
end)
