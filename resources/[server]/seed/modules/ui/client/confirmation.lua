--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

local FOCUS_OWNER <const> = "confirmation"

local ConfirmationIID = IID.NewFactory()

local pending = nil

m:On("ready", function()
    m.vueUi:on("message", function(data, cb)
        local answered = pending

        if data.action ~= "confirmation_closed" or not answered or data.id ~= answered.id then
            return
        end

        pending = nil

        m.vueUi:Unfocus(FOCUS_OWNER)
        answered.onAnswer(data.confirmed == true)

        cb({})
    end)
end)

function m.Confirm(options, onAnswer)
    pending = { id = ConfirmationIID:NextId(), onAnswer = onAnswer }

    m.vueUi:SendMessage({
        action = "confirmation_setInterfaceData",
        data = {
            visible = true,
            id = pending.id,
            title = options.title,
            description = options.description,
            confirmLabel = options.confirmLabel,
            cancelLabel = options.cancelLabel,
            icon = options.icon,
        },
    })

    m.vueUi:Focus(true, false, FOCUS_OWNER)
end
