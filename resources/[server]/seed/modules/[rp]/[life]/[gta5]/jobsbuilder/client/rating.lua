--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local ratingPopup = nil
local currentRatingSocietyId = nil

function m.OpenRatingPopup(societyId)
    if not ratingPopup then return end

    currentRatingSocietyId = societyId
    ratingPopup:Show()
end

m:OnStart(function()
    local popup = SEED.Classes.Popup('center', i18n('rate_the_society'))
    local ratingItemId = popup:AddRating(5, false)

    popup:on('submitted', function(values)
        if not currentRatingSocietyId then return end

        local ratingValue = values[ratingItemId]

        m:TriggerServerCallback('rateSociety', function(errorCode)
            if errorCode then
                GAME.Notification(i18n(m.Errors[errorCode]))
                return
            end

            GAME.Notification(i18n('successfully_rated_society'))
        end, currentRatingSocietyId, ratingValue)

        currentRatingSocietyId = nil
    end)

    popup:on('closed', function()
        currentRatingSocietyId = nil
    end)

    ratingPopup = popup
end)