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

local FOCUS_OWNER <const> = 'visitCard'

local isVisitCardOpened = false

local function handleControls()
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 1, true)
    DisableControlAction(0, 2, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 140, true)
    DisableControlAction(0, 257, true)
end

local function closeVisitCard()
    if not isVisitCardOpened then
        return
    end

    isVisitCardOpened = false

    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'visitCard', data = { visible = false } })
    ui.vueUi:Unfocus(FOCUS_OWNER)
end

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action == 'visitCard_hideUI' then
            pauseMenu.SwallowEscape()
            closeVisitCard()
            cb('ok')
        end
    end)
end)

m:OnNet('delivery:watchVisitCard', function(itemData)
    if inventory.IsUiVisible() then
        inventory.ToggleInventoryUi(false)

        while IsPauseMenuActive() do
            Wait(0)
        end
    end

    ui.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'visitCard',
        data = {
            visible = true,
            firstName = itemData.firstName,
            lastName = itemData.lastName,
            gradeName = itemData.gradeName,
            societyName = itemData.societyName,
            phoneNumber = itemData.phoneNumber,
            logoUrl = itemData.logoUrl,
            colorRGB = itemData.colorRGB
        }
    })
    ui.vueUi:Focus(true, true, FOCUS_OWNER)
    isVisitCardOpened = true

    m:Thread(function()
        while isVisitCardOpened do
            handleControls()

            Wait(0)
        end
    end)
end)

m:OnStart(function()
    inventory.RegisterHandContext('visitcard', function()
        return {
            label = i18n('show'),
            onInteract = function(targetServerId)
                m:EmitServer('delivery:showPlayerVisitCard', targetServerId)

                return true
            end
        }
    end)
end)
