--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local hiddenApps = {}

function m.impl.GetHiddenApps()
    return hiddenApps
end

function m.impl.OpenApp(name, data)
    m.UI.Send('setApp', { name = name, data = data })
end

function m.impl.CloseApp(options)
    options = options or {}
    m.UI.Send('closeApp', { app = options.app, closeCompletely = options.closeCompletely == true })
end

function m.impl.SetAppHidden(app, hidden)
    hiddenApps[app] = hidden == true
    m.UI.Send('app:setHidden', { app = app, hidden = hidden == true })
end

function m.impl.SetAppInstalled(app, installed)
    m.UI.Send('app:setInstalled', { app = app, installed = installed == true })
end

function m.impl.ToggleLandscape(landscape)
    m.UI.Send('toggleLandscape', landscape)
end

function m.impl.ToggleHomeIndicator(visible)
    m.UI.Send('toggleShowHomeIndicator', visible)
end
