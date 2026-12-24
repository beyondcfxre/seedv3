--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local cachedPin
local cachedFace
local identifier

local obstructingHelmets <const> = {
    female = {
        [16] = true, [17] = true, [18] = true, [19] = true, [37] = true, [46] = true, [47] = true, [48] = true,
        [49] = true, [50] = true, [51] = true, [52] = true, [59] = true, [62] = true, [66] = true, [67] = true,
        [68] = true, [69] = true, [70] = true, [71] = true, [72] = true, [73] = true, [77] = true, [78] = true,
        [79] = true, [80] = true, [81] = true, [90] = true, [91] = true, [110] = true, [114] = true, [115] = true,
        [116] = true, [117] = true, [118] = true, [122] = true, [123] = true, [124] = true, [126] = true, [127] = true,
        [128] = true, [132] = true, [133] = true, [143] = true,
    },
    male = {
        [16] = true, [17] = true, [18] = true, [19] = true, [38] = true, [47] = true, [48] = true, [49] = true,
        [50] = true, [51] = true, [52] = true, [53] = true, [57] = true, [62] = true, [67] = true, [68] = true,
        [69] = true, [70] = true, [71] = true, [72] = true, [73] = true, [74] = true, [78] = true, [79] = true,
        [80] = true, [81] = true, [82] = true, [91] = true, [92] = true, [111] = true, [115] = true, [116] = true,
        [117] = true, [118] = true, [119] = true, [123] = true, [124] = true, [125] = true, [126] = true, [127] = true,
        [128] = true, [129] = true, [133] = true, [134] = true, [144] = true,
    },
}

local function isFaceObstructed()
    local ped = PlayerPedId()

    if GetPedDrawableVariation(ped, 1) > 0 then
        return true
    end

    local gender = GetEntityModel(ped) == `mp_m_freemode_01` and 'male' or 'female'

    return obstructingHelmets[gender][GetPedPropIndex(ped, 0)] == true
end

local function isPin(pin)
    return type(pin) == 'string' and pin:match('^%d%d%d%d$') ~= nil
end

function m.impl.ResetSecurity(silent)
    cachedPin, cachedFace, identifier = nil, nil, nil

    if not silent then
        m.UI.Send('resetSecurity')
    end
end

function m.impl.GetIdentifier()
    if not identifier then
        identifier = m.AwaitCallback('security:getIdentifier')
    end

    return identifier or 'unknown'
end

local function refetchLocked()
    m.TriggerCallback('maps:getSavedLocations', function(locations)
        m.phoneState.savedLocations = locations or {}
    end)
end

local actions <const> = {
    setPin = function(data, cb)
        if data.pin == cachedPin or not isPin(data.pin) then
            return cb(false)
        end

        local ok = m.AwaitCallback('security:setPin', data.pin, cachedPin)
        if ok then
            cachedPin = data.pin
        end

        cb(ok)
    end,

    removePin = function(_, cb)
        local ok = m.AwaitCallback('security:removePin', cachedPin)
        if ok then
            m.impl.ResetSecurity()
        end

        cb(ok)
    end,

    verifyPin = function(data, cb)
        if cachedPin then
            return cb(cachedPin == data.pin)
        end

        if not isPin(data.pin) then
            return cb(false)
        end

        local ok = m.AwaitCallback('security:verifyPin', data.pin)
        if ok then
            cachedPin = data.pin
            refetchLocked()
        end

        cb(ok)
    end,

    setFaceId = function(data, cb)
        if not cachedPin or cachedPin ~= data.pin then
            return cb(false)
        end

        m.TriggerCallback('security:enableFaceUnlock', cb, data.pin)
    end,

    removeFaceId = function(data, cb)
        if not cachedPin or cachedPin ~= data.pin then
            return cb(false)
        end

        m.TriggerCallback('security:disableFaceUnlock', cb, data.pin)
    end,

    verifyFace = function(_, cb)
        if isFaceObstructed() then
            return cb(false)
        end

        local face = m.impl.GetIdentifier()

        if cachedFace then
            return cb(cachedFace == face)
        end

        local ok = m.AwaitCallback('security:verifyFace')
        if ok then
            cachedFace = face
            refetchLocked()
        end

        cb(ok)
    end,

    factoryReset = function(_, cb)
        m.TriggerCallback('security:factoryReset', cb, cachedPin)
    end,
}

m.UI.On('Security', function(data, cb)
    local action = type(data) == 'table' and actions[data.action]

    if action then
        action(data, cb)
    end
end)

m:OnNet('phone:factoryReset', function()
    m.impl.OnDeath()
    m.impl.ResetSecurity()
    m.impl.FetchPhone()
end)

m:OnNet('phone:security:reset', function(number)
    if number == m.phoneState.number then
        m.impl.ResetSecurity()
        Wait(500)
        m.impl.FetchPhone()
    end
end)
