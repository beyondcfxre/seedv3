--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("advent-calendar")

local inventory = Modules.Get("inventory")

local frame = nil

local function close()
    frame:Unfocus()
    frame:Hide()

    PlaySoundFrontend(-1, "BACK", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
end

local function claim(calendarId, day)
    inventory.feedMuted = true

    m:EmitServerCb("claim", function(isClaimed, result)
        inventory.feedMuted = false

        if not isClaimed then
            PlaySoundFrontend(-1, "ERROR", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
        end

        frame:SendMessage({
            action = "claimed",
            day = day,
            claimed = isClaimed == true,
            reward = isClaimed and result or nil,
            error = not isClaimed and result or nil,
        })
    end, calendarId, day)
end

local function unseal(calendarId)
    inventory.feedMuted = true

    m:EmitServerCb("unseal", function(isUnsealed)
        inventory.feedMuted = false

        if isUnsealed then
            return
        end

        PlaySoundFrontend(-1, "ERROR", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)

        frame:SendMessage({ action = "hide" })

        close()
    end, calendarId)
end

local function ensureFrame()
    if frame then
        return
    end

    local p = promise.new()
    frame = SEED.AddFrame("advent-calendar", ("%s/html/index.html"):format(m:GetCfxNuiPath()), false)

    frame:once("load", function()
        p:resolve()
    end)

    frame:on("message", function(data, cb)
        if data.action == "close" then
            close()
        elseif data.action == "claim" then
            claim(data.calendar, data.day)
        elseif data.action == "unseal" then
            unseal(data.calendar)
        end

        cb({})
    end)

    Citizen.Await(p)
end

m:OnNet("open", function(calendar)
    inventory.CloseInventory()

    ensureFrame()

    frame:Show()
    frame:Focus(true, false)
    frame:SendMessage({
        action = "open",
        calendar = calendar,
        volume = SEED.NormalizeVolumeBySoundType(E.SoundTypes.EFFECT, 1.0),
    })
end)
