--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pausemenu")

local ui = Modules.Get("ui")

local SETTINGS_KVP_PREFIX <const> = "pausemenu:settings:"

local settings = {}

local function valueOf(setting)
    if setting.read then
        return setting.read()
    end

    return setting.value
end

function m.RegisterSetting(id, default, onChange, read)
    if read then
        settings[id] = { value = default, onChange = onChange, read = read }
        return read()
    end

    local stored = GetResourceKvpString(SETTINGS_KVP_PREFIX .. id)
    local value = stored and json.decode(stored)
    if type(value) ~= type(default) then
        value = default
    end

    settings[id] = { value = value, onChange = onChange }

    return value
end

function m.GetSetting(id)
    local setting = settings[id]
    return setting and valueOf(setting)
end

function m.UpdateSetting(id, value)
    local setting = settings[id]
    if not setting or type(value) ~= type(setting.value) or value == valueOf(setting) then
        return
    end

    if not setting.read then
        setting.value = value
        SetResourceKvp(SETTINGS_KVP_PREFIX .. id, json.encode(value))
    end

    if setting.onChange then
        setting.onChange(value)
    end
end

function m.SendSettings()
    local values = {}

    for id, setting in pairs(settings) do
        values[id] = valueOf(setting)
    end

    ui.SendHud({ action = "pauseMenu_setSettings", settings = values })
end
