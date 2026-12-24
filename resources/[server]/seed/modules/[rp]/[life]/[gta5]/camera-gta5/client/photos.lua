--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

function m.UiReceivers.camera_getUploadUrl(_, cb)
    m:EmitServerCb("getUploadUrl", cb, m.itemUniqueId)
end

function m.UiReceivers.camera_savePhoto(data, cb)
    m:EmitServerCb("savePhoto", cb, m.itemUniqueId, data.link)
end

function m.UiReceivers.camera_deletePhoto(data, cb)
    m:EmitServerCb("deletePhoto", cb, m.itemUniqueId, data.index)
end

local SHARE_RANGE <const> = 7.5
local UNKNOWN_PHONE_NAME <const> = "??"

local function getNearbyPhones()
    local phones <const> = {}
    local localPlayer <const> = CPlayer()

    for _, player in ipairs(GetActivePlayers()) do
        local serverId <const> = GetPlayerServerId(player)
        local state <const> = Player(serverId).state
        local ped <const> = GetPlayerPed(player)

        if player ~= localPlayer.ID and state.phoneOpen and #(localPlayer.Coords - GetEntityCoords(ped)) <= SHARE_RANGE then
            phones[#phones + 1] = {
                name = state.phoneName or UNKNOWN_PHONE_NAME,
                source = serverId
            }
        end
    end

    return phones
end

function m.UiReceivers.camera_getNearby(_, cb)
    cb(getNearbyPhones())
end

function m.UiReceivers.camera_share(data, cb)
    m:EmitServerCb("sharePhoto", cb, m.itemUniqueId, data.index, data.target)
end
