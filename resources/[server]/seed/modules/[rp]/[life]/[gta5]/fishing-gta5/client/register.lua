--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")

local ui = Modules.Get('ui')

local inventory = Modules.Get('inventory')

local INTERFACE_ID <const> = 'fishingRegister'

local isOpen = false

local function pushData(data)
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = INTERFACE_ID, data = data })
end

local function closeRegister()
    if not isOpen then return end

    isOpen = false
    ui.vueUi:Unfocus(INTERFACE_ID)
    pushData({ visible = false })
end

m:OnNet('openFieldNotebook', function(species)
    if isOpen or not ui.vueUi then return end

    inventory.CloseInventory()

    isOpen = true
    ui.vueUi:Focus(true, false, INTERFACE_ID)
    pushData({ visible = true, species = species })
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == INTERFACE_ID .. '_hideUI' then
            closeRegister()
            cb({})
        end
    end)
end)
