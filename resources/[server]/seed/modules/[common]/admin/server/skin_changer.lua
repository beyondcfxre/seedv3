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

local function isPlainData(value, depth)
    depth = depth or 0

    if value == nil or type(value) == 'string' or type(value) == 'number' or type(value) == 'boolean' then
        return true
    end

    local valueType = type(value)

    if valueType == 'vector2' or valueType == 'vector3' or valueType == 'vector4' or valueType == 'quat' then
        return true
    end

    if type(value) ~= 'table' or depth > 4 then
        return false
    end

    for key, entry in pairs(value) do
        if type(key) ~= 'string' and type(key) ~= 'number' then
            return false
        end

        if not isPlainData(entry, depth + 1) then
            return false
        end
    end

    return true
end

local function sanitizeSkin(skin)
    if type(skin) ~= 'table' then
        return nil
    end

    if not isPlainData(skin) then
        return nil
    end

    local model = skin.model

    if type(model) ~= 'string' and type(model) ~= 'number' then
        return nil
    end

    local clean = {
        model = model,
        head = skin.head,
        faceFeatures = skin.faceFeatures,
        headOverlays = skin.headOverlays,
        components = skin.components,
        props = skin.props,
        extra = skin.extra,
        decorations = skin.decorations,
        appearance = skin.appearance,
        whistle = skin.whistle,
    }

    return clean
end

m:OnNetCb('trySaveSkin', function(playerId, reply, skin)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.HasPermission(player, 'change_appearance') then
        return reply(ERR.NO_PERMISSION)
    end

    local character = player:GetCharacter()

    if not character then
        return reply(ERR.GENERIC)
    end

    local sanitized = sanitizeSkin(skin)

    if not sanitized then
        return reply(ERR.INVALID_PARAM)
    end

    character.skin = sanitized
    character.updatedAt = os.time()

    SEED.SaveCharacter(character)

    SEED.Emit('admin:skinSaved', player, sanitized)
    reply(nil)
end)
