--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('shop')

if IS_PROJECT_ATTRIBUTE('no_shop') then
    return
end

local adminMod = Modules.Get('admin')

local ui = Modules.Get('ui')

function m.SetShopManagementDisplay(visible, products, statistics, serverMetadata)
    if not ui.vueUi then
        return
    end

    if visible then
        if not products and CPlayer.HasPermission('shop_lookup') then
            m:EmitServerCb('managementGetData', function(data)
                if not data then
                    GAME.Notification(i18n("shop_management_load_failed"))
                    return
                end

                m.SetShopManagementDisplay(true, data.products, data.statistics, data.serverMetadata)
            end)
            return
        end

        ui.vueUi:Focus(true, false)

        local isAdmin = CPlayer.HasPermission('manage_shop')

        ui.vueUi:SendMessage({
            action = "shopManagement_setInterfaceData",
            interfaceId = 'shopManagement',
            data = {
                visible = true,
                products = products,
                statistics = statistics,
                serverMetadata = serverMetadata,
                isAdmin = isAdmin,
                canLookup = isAdmin or CPlayer.HasPermission('shop_lookup')
            }
        })
    else
        ui.vueUi:Unfocus()

        ui.vueUi:SendMessage({
            action = "shopManagement_setInterfaceData",
            interfaceId = 'shopManagement',
            data = {
                visible = false
            }
        })
    end
end

m.ShopManagementUiReceivers = {
    ['shopManagement_hideUI'] = function(data, cb)
        m.SetShopManagementDisplay(false)
        cb({ success = true })
    end,

    ['shopManagement_saveProducts'] = function(data, cb)
        if not data.products then
            GAME.Notification("~r~" .. i18n("shop_management_missing_products"))
            cb({ success = false })
            return
        end

        m:EmitServerCb('managementSaveProducts', function(err, updatedIds)
            if err then
                if err == 0x1 then
                    GAME.Notification("~r~" .. i18n("shop_management_permission_denied"))
                elseif err == 0x2 then
                    GAME.Notification("~r~" .. i18n("shop_management_invalid_data"))
                else
                    GAME.Notification("~r~" .. i18n("shop_management_save_error"))
                end

                cb({ success = false })
                return
            end

            GAME.Notification(i18n("shop_management_products_saved"))
            cb({ success = true, updatedIds = updatedIds })
        end, data.products)
    end,

    ['shopManagement_saveSettings'] = function(data, cb)
        if not data.serverMetadata then
            GAME.Notification("~r~" .. i18n("shop_management_missing_data"))
            cb({ success = false })
            return
        end

        m:EmitServerCb('managementSaveSettings', function(err)
            if err then
                if err == 0x1 then
                    GAME.Notification("~r~" .. i18n("shop_management_permission_denied"))
                elseif err == 0x2 then
                    GAME.Notification("~r~" .. i18n("shop_management_invalid_data"))
                else
                    GAME.Notification("~r~" .. i18n("shop_management_save_error"))
                end

                cb({ success = false })
                return
            end

            GAME.Notification(i18n("shop_management_settings_saved"))
            cb({ success = true })
        end, data.serverMetadata)
    end,

    ['shopManagement_getStatistics'] = function(data, cb)
        m:EmitServerCb('managementGetStatistics', function(result)
            cb({ statistics = result })
        end, data.dateRange)
    end,

    ['shopManagement_lookupTransactions'] = function(data, cb)
        m:EmitServerCb('managementLookupTransactions', function(result)
            cb({ transactions = result and result.transactions or {} })
        end, { query = data.query, type = data.type })
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.ShopManagementUiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n('shop_management_menu')):SetRightText("➤"):SetIcon('store'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_shop') and not CPlayer.HasPermission('shop_lookup') then
            GAME.Notification(i18n('shop_management_not_allowed'))
            return
        end

        adminMod.adminServerManagementMenu:Show(false, true)
        m.SetShopManagementDisplay(true, nil, nil)
    end)
end)
