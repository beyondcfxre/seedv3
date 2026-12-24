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

local L = m.LazyClothes

if not L then
    return
end

local packName = GetConvar(L.PACK_CONVAR, L.DEFAULT_PACK)
local packAvailable = GetResourceState(packName) == 'started' or GetResourceState(packName) == 'starting'

local function isValidKey(key)
    return type(key) == 'number' and key >= 0
end

m:OnNet(L.EVENT, function(playerId, ...)
    local player = SEED.GetPlayer(playerId)
    local keys = { ... }

    if not player then
        return
    end

    if #keys > L.MAX_KEYS then
        return
    end

    local reply = {}

    for i = 1, #keys do
        local key = keys[i]

        if isValidKey(key) then
            reply[#reply + 1] = key
            reply[#reply + 1] = false
        end
    end

    m:EmitClient(L.EVENT, playerId, table.unpack(reply))
end)

function m.HasLazyClothesPack()
    return packAvailable
end
