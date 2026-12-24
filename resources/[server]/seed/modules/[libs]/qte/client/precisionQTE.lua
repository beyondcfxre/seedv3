--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('qte')

local ui = Modules.Get('ui')

local current = nil
local lastId = 0

local FEEDBACK_MS <const> = 450

local PrecisionQTE = {}
local __instance = {
    __index = PrecisionQTE,
    __type = 'PrecisionQTE'
}

function PrecisionQTE.New(neededPresses, maxDuration, aimZoneScale)
    local self = setmetatable(EventBase(), __instance)

    self.neededPresses = neededPresses or 1

    self.active = false
    self.completedTimes = 0
    self.control = rageE.Controls.INPUT_JUMP
    self.aimZoneScale = (type(aimZoneScale) == 'number' and aimZoneScale > 0) and aimZoneScale or 1.0

    self:Render()

    if type(maxDuration) == 'number' and maxDuration > 0 then
        SEED.SetTimeout(maxDuration, function()
            if self:IsActive() then
                self:emit('failed')
                self.active = false
            end
        end)
    end

    return self
end

function PrecisionQTE:Render()
    lastId += 1
    current = self

    self.id = lastId
    self.active = true

    ui.SendHud({ action = 'hud_setQte', qte = { id = self.id, presses = self.neededPresses, zoneScale = self.aimZoneScale } })

    SEED.Thread(function()
        while self.active do
            DisableControlAction(0, self.control, true)

            if IsDisabledControlJustPressed(0, self.control) then
                ui.SendHud({ action = 'hud_qtePress', id = self.id })
            end

            Wait(0)
        end

        if self.answered then
            Wait(FEEDBACK_MS)
        end

        if current == self then
            current = nil

            ui.SendHud({ action = 'hud_setQte' })
        end
    end)
end

function PrecisionQTE:IsActive()
    return self.active
end

function PrecisionQTE:Close()
    if not self.active then
        return
    end

    self.active = false
end

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action ~= 'hud_qteResult' then
            return
        end

        cb({})

        local qte <const> = current
        if not qte or not qte.active or data.id ~= qte.id then
            return
        end

        if not data.hit then
            qte.answered = true
            qte.active = false

            qte:emit('failed')

            return
        end

        qte.completedTimes += 1

        if qte.completedTimes >= qte.neededPresses then
            qte.answered = true
            qte.active = false

            qte:emit('completed')
        end
    end)
end)

setmetatable(PrecisionQTE, {
    __index = EventBase,
    __call = function(self, ...)
        return PrecisionQTE.New(...)
    end
})

m.PrecisionQTE = PrecisionQTE
