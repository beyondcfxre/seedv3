--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm("emotes-gta5")

function m.GetCharacterKvpTable(key)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(key)

    if not kvpKey then
        return {}
    end

    local value = GetResourceKvpString(kvpKey)

    return value and json.decode(value) or {}
end

function m.SetCharacterKvpTable(key, value)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(key)

    if not kvpKey then
        return
    end

    SetResourceKvp(kvpKey, json.encode(value))
end
