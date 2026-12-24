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

local TIMER_BAR_TIMEOUT <const> = 250

local SYNC_DELAY <const> = 100

local lastId = 0

local drawnBars = {}

local shownKey = ""
local syncing = false

local TimerBar = {}
TimerBar.__index = TimerBar

local function newTimerBar(label, tone)
    lastId = lastId + 1

    return setmetatable({ id = lastId, label = label or "", tone = tone or "default", enabled = true, position = 0, positionSince = 0, drawnAt = 0 }, TimerBar)
end

function TimerBar:Label(label)
    if label == nil then
        return self.label
    end

    self.label = label
end

function TimerBar:Caption(caption)
    if caption == nil then
        return self.caption
    end

    self.caption = caption
end

function TimerBar:Color(tone)
    if tone == nil then
        return self.tone
    end

    self.tone = tone
end

function TimerBar:Percentage(percentage)
    if percentage == nil then
        return self.progress
    end

    self.progress = percentage
end

function TimerBar:Enabled(enabled)
    if enabled == nil then
        return self.enabled
    end

    self.enabled = enabled
end

local function sync()
    local now <const> = GetGameTimer()
    local bars = {}

    for id, bar in pairs(drawnBars) do
        if now - bar.drawnAt > TIMER_BAR_TIMEOUT then
            drawnBars[id] = nil
        else
            bars[#bars + 1] = bar
        end
    end

    table.sort(bars, function(a, b)
        if a.position ~= b.position then
            return a.position > b.position
        end

        if a.positionSince ~= b.positionSince then
            return a.positionSince > b.positionSince
        end

        return a.id < b.id
    end)

    local payload, keys = {}, {}

    for i = 1, #bars do
        local bar <const> = bars[i]
        local progress <const> = bar.progress and math.floor(math.min(1, math.max(0, bar.progress)) * 200 + 0.5) / 200
        local caption <const> = not progress and tostring(bar.caption or "") or nil

        payload[i] = { id = bar.id, label = bar.label, value = caption, progress = progress, tone = bar.tone }
        keys[i] = ("%d|%s|%s|%s|%s"):format(bar.id, bar.label, caption or "", progress or "", bar.tone)
    end

    local key <const> = table.concat(keys, "\n")

    if key ~= shownKey then
        shownKey = key
        m.SendHud({ action = "hud_setTimerBars", bars = payload })
    end

    return #bars > 0
end

function TimerBar:Draw(position)
    if not self.enabled then
        return
    end

    local now <const> = GetGameTimer()
    position = position or 0

    if position ~= self.position or not drawnBars[self.id] then
        self.positionSince = now
    end

    self.position = position
    self.drawnAt = now
    drawnBars[self.id] = self

    if syncing then
        return
    end

    syncing = true

    m:Thread(function()
        while sync() do
            Wait(SYNC_DELAY)
        end

        syncing = false
    end)
end

function SEED.TextTimerBar(label, caption, tone)
    local bar <const> = newTimerBar(label, tone)
    bar.caption = caption
    return bar
end

function SEED.ProgressTimerBar(label, tone)
    local bar <const> = newTimerBar(label, tone)
    bar.progress = 0
    return bar
end
