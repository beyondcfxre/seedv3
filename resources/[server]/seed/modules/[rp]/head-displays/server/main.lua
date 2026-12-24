--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('head-displays')

if not m then
    return
end

local MAX_TAG_LENGTH <const> = 32

m.AdminTags = {}

local function sanitizeTag(text)
    if type(text) ~= 'string' then
        return nil
    end

    text = text:gsub('[%c]', ''):gsub('[<>]', '')
    text = Utils.String.Trim(text)

    if text == '' then
        return nil
    end

    return text:sub(1, MAX_TAG_LENGTH)
end

local function publish()
    GlobalState.AdminTags = m.AdminTags
end

function m.SetAdminTag(playerId, text)
    local player = SEED.GetPlayer(playerId)
    local tag = sanitizeTag(text)

    if not player or not tag then
        return false
    end

    m.AdminTags[playerId] = tag
    publish()

    return true
end

function m.RemoveAdminTag(playerId)
    if m.AdminTags[playerId] == nil then
        return false
    end

    m.AdminTags[playerId] = nil
    publish()

    return true
end

function m.GetAdminTag(playerId)
    return m.AdminTags[playerId]
end

function m.GetAdminTags()
    return m.AdminTags
end

function m.ClearAdminTags()
    table.wipe(m.AdminTags)
    publish()
end

AddEventHandler('playerDropped', function()
    local src = source

    if m.AdminTags[src] then
        m.AdminTags[src] = nil
        publish()
    end
end)

m:OnStart(function()
    publish()
end)
