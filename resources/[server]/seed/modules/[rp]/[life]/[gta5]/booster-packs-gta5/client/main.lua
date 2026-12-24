--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("booster-packs-gta5")

local ui = Modules.Get("ui")

local active = false
local pendingCards = nil

local function closeUI()
    if not active then
        return
    end

    active = false
    pendingCards = nil

    ui.vueUi:SendMessage({ action = "boosterPacks_setInterfaceData", interfaceId = "boosterPacks", data = { visible = false } })
    ui.vueUi:Unfocus()
end

m:OnNet("boosterPack:open", function(pack)
    active = true
    pendingCards = pack.cards

    ui.vueUi:SendMessage({
        action = "boosterPacks_setInterfaceData",
        interfaceId = "boosterPacks",
        data = {
            visible = true,
            pack = {
                id = pack.id,
                label = pack.label,
                theme = pack.theme,
                accentColor = pack.accentColor,
            },
        },
    })

    ui.vueUi:Focus(true, false)
end)

m:OnNet("boosterPack:viewCard", function(card)
    active = true

    ui.vueUi:SendMessage({
        action = "boosterPacks_setInterfaceData",
        interfaceId = "boosterPacks",
        data = {
            visible = true,
            card = card,
        },
    })

    ui.vueUi:Focus(true, false)
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == "boosterPack_collectCards" then
            m:EmitServer("boosterPack:collect")
            cb({ cards = pendingCards or {} })
        elseif data.action == "boosterPacks_hideUI" then
            closeUI()
            m:EmitServer("boosterPack:closed")
            cb({})
        end
    end)
end)
