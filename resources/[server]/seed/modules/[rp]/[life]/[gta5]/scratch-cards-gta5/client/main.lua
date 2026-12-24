--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("scratch-cards-gta5")

local ui = Modules.Get("ui")

local active = false

local function closeUI()
    if not active then
        return
    end

    active = false

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "scratchCard", data = { visible = false } })
    ui.vueUi:Unfocus()
end

m:OnNet("scratch:open", function(data)
    active = true

    ui.vueUi:SendMessage({
        action = "setInterfaceData",
        interfaceId = "scratchCard",
        data = {
            visible = true,
            theme = data.theme,
            boxes = data.boxes,
            prizes = data.prizes,
            prizesRecapStr = data.prizesRecapStr,
            jackpot = data.jackpot,
            remaining = data.remaining,
        },
    })

    ui.vueUi:Focus(true, false)
end)

m:OnNet("scratch:noMore", function()
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "scratchCard", data = { remaining = 0 } })
end)

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if data.action == "scratchCard_collectPrize" then
            m:EmitServer("scratch:collect")
            cb({})
        elseif data.action == "scratchCard_scratchAnother" then
            m:EmitServer("scratch:another")
            cb({})
        elseif data.action == "scratchCard_hideUI" then
            closeUI()
            m:EmitServer("scratch:closed")
            cb({})
        end
    end)
end)
