--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local callbacks = {}

function m.impl.AddComponentCallback(fn)
    local id = math.random(999999999)

    while callbacks[id] do
        id = math.random(999999999)
    end

    callbacks[id] = fn

    return id
end

local function consume(id, data)
    local fn = callbacks[id]

    if not fn then
        return false
    end

    callbacks[id] = nil
    fn(data)

    return true
end

m.UI.On('PopUp', function(id, cb)
    if callbacks[id] then
        cb('ok')
        consume(id)
    end
end)

m.UI.On('ContextMenu', function(id, cb)
    if consume(id) then
        cb('ok')
    end
end)

m.UI.On('PopUpInputChanged', function(data, cb)
    local fn = type(data) == 'table' and callbacks[data.id]

    if fn then
        cb('ok')
        fn(data.value)
    end
end)

m.UI.On('UsedComponent', function(data, cb)
    if type(data) == 'table' and consume(data.id, data) then
        cb('ok')
    end
end)
