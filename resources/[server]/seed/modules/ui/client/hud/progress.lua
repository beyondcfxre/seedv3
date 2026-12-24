--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local ProgressBar = {}
local __instance = {
    __index = ProgressBar,
    __type = 'ProgressBar'
}

local ESCAPE <const> = 200

local function watchEscape(bar)
    m:Thread(function()
        while SEED.Classes.ProgressBar.Current == bar do
            if not IsNuiFocused() and (IsDisabledControlJustReleased(0, ESCAPE) or IsControlJustReleased(0, ESCAPE)) then
                bar:Cancel()
                bar:emit("cancel")

                return
            end

            Wait(0)
        end
    end)
end

local function showProgressBar(bar)
    m.SendHud({
        action = "hud_startProgress",
        progress = { label = bar.text, duration = bar.duration, cancelKey = bar.cancelable and 'Esc' or nil }
    })

    SEED.Classes.ProgressBar.Current = bar

    if bar.cancelable then
        watchEscape(bar)
    end
end

function ProgressBar.New(text, duration, options)
    if SEED.Classes.ProgressBar.Current then
        IO.Warn('ProgressBar: A progress bar is already visible.')
        return nil
    end

    if duration == nil then
        return nil
    end

    local self = setmetatable(EventBase(), __instance)

    self.text = text
    self.duration = duration
    self.cancelable = options?.cancelable == true

    self.ended = promise.new()
    self:on("done", function()
        self.ended:resolve(true)
    end)
    self:on("cancel", function()
        self.ended:resolve(false)
    end)

    showProgressBar(self)

    return self
end

function ProgressBar:Await()
    return Citizen.Await(self.ended)
end

function ProgressBar:Cancel()
    if SEED.Classes.ProgressBar.Current ~= self then
        return
    end

    m.SendHud({ action = "hud_stopProgress" })
    SEED.Classes.ProgressBar.Current = nil
end

function ProgressBar:AddProgress(progress)
    assert(type(progress) == 'number', 'ProgressBar:AddProgress expects progress to be a number')
    assert(progress > 0 and progress <= 100, 'ProgressBar:AddProgress expects progress to be between 1 and 100')

    if SEED.Classes.ProgressBar.Current ~= self then
        return
    end

    m.SendHud({ action = "hud_addProgress", progress = progress })
end

m:On("ready", function()
    m.vueUi:on("message", function(data, cb)
        if data.action ~= "hud_progressDone" then
            return
        end

        local currentBar <const> = SEED.Classes.ProgressBar.Current

        if currentBar then
            SEED.Classes.ProgressBar.Current = nil
            currentBar:emit("done")
        end

        cb({})
    end)
end)

setmetatable(ProgressBar, {
    __index = EventBase,
    __call = function(self, ...)
        return ProgressBar.New(...)
    end
})

SEED.Classes.ProgressBar = ProgressBar
