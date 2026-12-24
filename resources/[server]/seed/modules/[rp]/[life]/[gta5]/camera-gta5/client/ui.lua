--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local ui = Modules.Get("ui")

m.Pages = {
    VIEWFINDER = "camera",
    GALLERY = "gallery",
    PHOTO = "photo",
    VIEWER = "viewer"
}

m.page = m.Pages.VIEWFINDER

function m.SetHudHidden(hidden, keepHelp)
    local shown <const> = keepHelp and { [ui.HudComponent.HELP_CONTROLS] = true } or nil

    ui.SetHudHiddenBy("camera-gta5", hidden, shown)
end

m.UiReceivers = {}

local PRESETS_KVP <const> = "camera_looks"

local function loadPresets()
    return json.decode(GetResourceKvpString(PRESETS_KVP) or "[]")
end

function m.UiReceivers.camera_getPresets(_, cb)
    cb(loadPresets())
end

local function savePresets(presets)
    SetResourceKvp(PRESETS_KVP, json.encode(presets))
end

function m.UiReceivers.camera_savePresets(data, cb)
    savePresets(data.presets)

    cb({})
end

m.hasCursor = false

function m.SendToUi(action, data)
    data = data or {}
    data.action = action

    ui.vueUi:SendMessage(data)
end

function m.SetCursor(on)
    if m.hasCursor == on then
        return
    end

    m.hasCursor = on
    m.SendToUi("camera_cursor", { on = on })

    if on then
        ui.vueUi:Focus(true, false, "camera-gta5")

        SetCursorLocation(0.5, 0.5)
    else
        ui.vueUi:Unfocus("camera-gta5")
    end
end

function m.UiReceivers.camera_takeCursor(_, cb)
    if m.isOpen then
        m.SetCursor(true)
    end

    cb({})
end

function m.UiReceivers.camera_releaseCursor(_, cb)
    m.SetCursor(false)

    cb({})
end

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = m.UiReceivers[data.action]

        if receiver then
            receiver(data, cb)
        end
    end)
end)
