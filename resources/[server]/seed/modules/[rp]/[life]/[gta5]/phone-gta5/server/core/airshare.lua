--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

local AIRSHARE_RANGE <const> = 10.0
local SHARE_TYPES <const> = { image = true, contact = true, location = true, note = true, voicememo = true, album = true }

local pending = {}

local function inReach(a, b)
    local pedA, pedB = GetPlayerPed(a), GetPlayerPed(b)

    if pedA == 0 or pedB == 0 then
        return false
    end

    return #(GetEntityCoords(pedA) - GetEntityCoords(pedB)) <= AIRSHARE_RANGE
end

m.cb.Register('airShare:share', function(source, number, target, device, data)
    target = tonumber(target)

    if not target or target == source or device ~= 'phone' or type(data) ~= 'table' or not SHARE_TYPES[data.type] then
        return false
    end

    if not GetPlayerName(target) or not m.GetEquippedNumber(target) or not inReach(source, target) then
        return false
    end

    local share = {}

    for key, value in pairs(data) do
        share[key] = value
    end

    local phone = m.GetPhone(number)

    share.sender = (phone and phone.name) or (type(data.sender) == 'string' and data.sender:sub(1, 50)) or number
    share.source = source
    share.device = 'phone'
    share.number = number

    pending[target] = pending[target] or {}
    pending[target][source] = share

    m:EmitClient('phone:airShare:received', target, share)

    return true
end, { default = false })

m:OnNet('phone:airShare:interacted', function(source, sender, _, accepted)
    sender = tonumber(sender)

    local share = sender and pending[source] and pending[source][sender]

    if not share then
        return
    end

    pending[source][sender] = nil

    if accepted and share.type == 'album' and type(share.album) == 'table' then
        local number = m.GetEquippedNumber(source)

        if number and m.sv.ShareAlbum then
            m.sv.ShareAlbum(share.number, share.album.id, number)
        end
    end

    if GetPlayerName(sender) then
        m:EmitClient('phone:airShare:interacted', sender, source, accepted == true)
    end
end)

AddEventHandler('playerDropped', function()
    pending[source] = nil
end)

m.cb.Register('backup:getBackups', function()
    return {}
end, { default = {} })

m.cb.Register('backup:deleteBackup', function()
    return false
end, { default = false })

m.cb.Register('backup:applyBackup', function()
    return false
end, { default = false })
