--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local ERR = m.ErrorCodes or {}
local COLLECTION <const> = 'admin_panel_config'

local ALLOWED_KEYS <const> = {
    defaultPage = true,
    playersPerPage = true,
    confirmActions = true,
    keepMenuOpen = true,
    reportsNotifications = true,
    advancedIds = true,
    blipsRefreshRate = true,
}

local DEFAULTS <const> = {
    playersPerPage = 30,
    confirmActions = true,
    keepMenuOpen = false,
    reportsNotifications = true,
    advancedIds = false,
    blipsRefreshRate = 5000,
}

function m.GetPanelConfig(accountId)
    local document = DB.Get(COLLECTION, accountId)

    if not document then
        return table.clone(DEFAULTS)
    end

    local config = table.clone(DEFAULTS)

    for key, value in pairs(document) do
        if ALLOWED_KEYS[key] then
            config[key] = value
        end
    end

    return config
end

function m.SetPanelConfigEntry(accountId, key, value)
    if not ALLOWED_KEYS[key] then
        return false
    end

    local document = DB.Get(COLLECTION, accountId) or { id = accountId }

    if key == 'playersPerPage' or key == 'blipsRefreshRate' then
        value = tonumber(value)
        if not value or value ~= value or value < 1 or value > 100000 then
            value = DEFAULTS[key]
        end
        value = math.floor(value)
    elseif type(value) ~= 'boolean' then
        value = value == true
    end

    document[key] = value
    document.updatedAt = os.time()

    DB.Set(COLLECTION, accountId, document)
    return true
end

m:OnNetCb('getPanelConfig', function(playerId, reply)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.IsStaff(caller) then
        return reply(ERR.NO_PERMISSION)
    end

    local accountId = caller:GetAccountId()

    if not accountId then
        return reply(ERR.GENERIC)
    end

    reply(nil, m.GetPanelConfig(accountId))
end)

m:OnNet('setPanelConfig', function(playerId, key, value)
    local caller = SEED.GetPlayer(playerId)

    if not caller or not m.IsStaff(caller) then
        return
    end

    local accountId = caller:GetAccountId()

    if accountId then
        m.SetPanelConfigEntry(accountId, key, value)
    end
end)
