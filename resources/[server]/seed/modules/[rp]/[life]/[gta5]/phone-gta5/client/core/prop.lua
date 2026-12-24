--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local PROP_GROUP <const> = `phoneProp`

local phoneObject

local propRequested = false
local propLandscape = false

local propTint = 0

function m.impl.CreatePhoneObject()
    if not propRequested then
        propRequested = true
        m:EmitServer('phone:createProp', propTint)
    end
end

function m.impl.DeletePhoneObject()
    if propRequested then
        propRequested = false
        propLandscape = false
        phoneObject = nil
        m:EmitServer('phone:deleteProp')
    end
end

function m.impl.HasPhoneObject()
    return propRequested
end

function m.impl.SetPhoneObjectLandscape(landscape)
    if propRequested and propLandscape ~= landscape then
        propLandscape = landscape
        m:EmitServer('phone:setPropLandscape', landscape)
    end
end

function m.impl.GetPhoneObject()
    return phoneObject
end

m.UI.On('setPropTint', function(tint, cb)
    cb('ok')

    if propTint == tint then
        return
    end

    propTint = tint

    if propRequested then
        m:EmitServer('phone:setPropTint', tint)
    end
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= PROP_GROUP then
        return
    end

    SetObjectTextureVariation(netAttachedEntity.handle, netAttachedEntity.state)

    if netAttachedEntity.toPlayerServerId == CPlayer().ServerID then
        phoneObject = netAttachedEntity.handle
    end
end)

SEED.On('netAttachedEntity:stateUpdated', function(netAttachedEntity)
    if netAttachedEntity.group == PROP_GROUP then
        SetObjectTextureVariation(netAttachedEntity.handle, netAttachedEntity.state)
    end
end)

SEED.On('netAttachedEntity:deleted', function(netAttachedEntity)
    if netAttachedEntity.group == PROP_GROUP and netAttachedEntity.handle == phoneObject then
        phoneObject = nil
    end
end)
