--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm("emotes-gta5")

local FAVOURITES_KVP_KEY <const> = "favourite_anims"

function m.GetFavouriteEmotes()
    local emoteIds = {}

    for emoteId in pairs(m.GetCharacterKvpTable(FAVOURITES_KVP_KEY)) do
        emoteIds[#emoteIds + 1] = emoteId
    end

    return emoteIds
end

function m.UiReceivers.emotes_favourite(data)
    local favourites = m.GetCharacterKvpTable(FAVOURITES_KVP_KEY)

    favourites[data.id] = data.favourite and true or nil

    m.SetCharacterKvpTable(FAVOURITES_KVP_KEY, favourites)
    m.RefreshUiState()
end
