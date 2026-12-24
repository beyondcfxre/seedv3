--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('peds')
if not m then
    return
end

local MAX_ENTRIES <const> = 256

local function isValidTable(value)
    if type(value) ~= 'table' then
        return false
    end

    local count = 0

    for key, entry in pairs(value) do
        if type(key) ~= 'string' and type(key) ~= 'number' then
            return false
        end

        count = count + 1

        if count > MAX_ENTRIES then
            return false
        end

        if type(entry) ~= 'table' and type(entry) ~= 'number' and type(entry) ~= 'string' then
            return false
        end
    end

    return true
end

m:OnNet('saveTiedHaircuts', function(playerId, tiedHaircuts)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or not isValidTable(tiedHaircuts) then
        return
    end

    character.extra = character.extra or {}
    character.extra.tiedHaircuts = tiedHaircuts

    player:SaveCharacter()
end)
