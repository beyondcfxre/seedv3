--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")

local contracts = Modules.Get("contracts-gta5")

m:OnNet("invited", function(autoEventId, label, invitationDetails, contractId)
    if contracts.IsMuted(contractId) then
        return
    end

    local message = i18n("illegal_events_invitation")
    if invitationDetails then
        message = message .. "~n~~r~" .. invitationDetails
    end

    GAME.ChoiceNotification("Lester Crest", "~r~" .. label, message, "CHAR_LESTER", nil, function()
        contracts.Open(contractId)
    end, function()
    end, nil, nil, m.NOTIFICATION_DURATION)

    SEED.PlayUiSound("notify")
end)
