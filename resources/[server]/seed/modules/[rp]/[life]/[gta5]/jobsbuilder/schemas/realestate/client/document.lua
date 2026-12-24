--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local inventory = Modules.Get('inventory')
local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local FOCUS_OWNER <const> = 'realEstateDocument'

local isDocumentOpened = false

local function handleControls()
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 1, true)
    DisableControlAction(0, 2, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 140, true)
    DisableControlAction(0, 257, true)
end

local function closeDocument()
    if not isDocumentOpened then
        return
    end

    isDocumentOpened = false

    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'realEstateDocument', data = { visible = false } })
    ui.vueUi:Unfocus(FOCUS_OWNER)
end

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action == 'realEstateDocument_hideUI' then
            pauseMenu.SwallowEscape()
            closeDocument()
            cb('ok')
        end
    end)
end)

m:OnNet('realestate:watchDocument', function(itemData)
    if inventory.IsUiVisible() then
        inventory.ToggleInventoryUi(false)

        while IsPauseMenuActive() do
            Wait(0)
        end
    end

    ui.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'realEstateDocument',
        data = {
            visible = true,
            buyerFirstName = itemData.buyerFirstName,
            buyerLastName = itemData.buyerLastName,
            sellerFirstName = itemData.sellerFirstName,
            sellerLastName = itemData.sellerLastName,
            propertyName = itemData.propertyName,
            dateTime = itemData.dateTime,
            isUnity = CHECK_SERVER(eServerType.UNITY),
            locale = SEED.GetLanguageCode(),
            labels = {
                title = i18n('realestate_doc_title'),
                intro = i18n('realestate_doc_intro'),
                buyer = i18n('realestate_doc_buyer'),
                property = i18n('realestate_doc_property'),
                seller = i18n('realestate_doc_seller'),
                date = i18n('realestate_doc_date')
            }
        }
    })
    ui.vueUi:Focus(true, true, FOCUS_OWNER)
    isDocumentOpened = true

    m:Thread(function()
        while isDocumentOpened do
            handleControls()

            Wait(0)
        end
    end)
end)

m:OnStart(function()
    inventory.RegisterHandContext('realestate-document', function()
        return {
            label = i18n('show'),
            onInteract = function(targetServerId)
                m:EmitServer('realestate:showPlayerDocument', targetServerId)

                return true
            end
        }
    end)
end)
