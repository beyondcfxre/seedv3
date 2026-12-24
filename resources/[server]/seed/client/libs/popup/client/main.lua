--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local popupFrame = nil
local currentPopup = nil

local VALID_VERTICAL_POSITIONS <const> = {
    ['top'] = true,
    ['center'] = true,
    ['bottom'] = true
}

local Popup = {}
local __instance = {
    __index = Popup,
    __type = 'Popup'
}

function Popup.New(verticalPosition, title)
    assert(VALID_VERTICAL_POSITIONS[verticalPosition] == true, ('%s is not a valid popup vertical position'):format(verticalPosition))

    local self = setmetatable(EventBase(), __instance)

    self.verticalPosition = verticalPosition or 'center'
    self.title = title
    self.elements = {}
    self.visible = false

    return self
end

function Popup:Show()
    if currentPopup then
        IO.Warn('Popup: A Popup is already visible.')
        return
    end

    self.visible = true

    popupFrame:SendMessage({ action = 'popup_show', verticalPosition = self.verticalPosition, title = self.title, elements = self.elements })
    popupFrame:Focus(true, false, 'popup')

    currentPopup = self
end

function Popup:Close()
    if not self.visible then
        return
    end

    self.visible = false
    popupFrame:SendMessage({ action = 'popup_clear' })
    popupFrame:Unfocus('popup')

    currentPopup = nil
end

function Popup:IsVisible()
    return self.visible
end

function Popup:GetNextElementId()
    return ('element_%d'):format(#self.elements + 1)
end

function Popup:AddRating(length, readonly)
    local elementId = self:GetNextElementId()

    self.elements[#self.elements + 1] = {
        id = elementId,
        type = 'rating',
        readonly = readonly,
        length = length,
        value = 0
    }

    return elementId
end

function Popup:AddPagination(length)
    local elementId = self:GetNextElementId()

    self.elements[#self.elements + 1] = {
        id = elementId,
        type = 'pagination',
        length = length,
        value = 1
    }

    return elementId
end


setmetatable(Popup, {
    __index = EventBase,
    __call = function(self, ...)
        return Popup.New(...)
    end
})

SEED.Classes.Popup = Popup

CreateThread(function()
    local ui = nil

    repeat
        Wait(0)
        ui = Modules.Get('ui')
    until ui and ui.IsReady() and ui.vueUi

    local frame = ui.vueUi

    frame:on('message', function(data, cb)
        if not currentPopup then return end

        if data.action == 'popup_submitted' then
            currentPopup:emit('submitted', data.values)
            currentPopup:Close()
        elseif data.action == 'popup_close' then
            currentPopup:emit('closed')
            currentPopup:Close()
        elseif data.action == 'popup_valueChange' then
            currentPopup:emit('valueChange', data.itemId, data.value)
        else
            return
        end

        cb({})
    end)

    popupFrame = frame
end)