--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local AIRSHARE_RANGE <const> = 7.5

local function getNearbyDevices()
    local devices = {}
    local coords = GetEntityCoords(PlayerPedId())
    local players = m.impl.GetNearbyPlayers()

    for i = 1, #players do
        local player = players[i]

        if #(coords - GetEntityCoords(player.ped)) <= AIRSHARE_RANGE then
            local state = Player(player.source).state

            if state.phoneOpen then
                devices[#devices + 1] = { name = state.phoneName or '??', source = player.source, device = 'phone' }
            end
        end
    end

    return devices
end

m.UI.On('AirShare', function(data, cb)
    local action = type(data) == 'table' and data.action

    if not m.phoneState.number then
        return cb(false)
    end

    if action == 'getNearby' then
        cb(getNearbyDevices())
    elseif action == 'share' then
        m.TriggerCallback('airShare:share', cb, data.source, data.device, data.data)
    elseif action == 'accept' or action == 'deny' then
        m:EmitServer('phone:airShare:interacted', data.source, data.device, action == 'accept')
        cb('ok')
    end
end)

m:OnNet('phone:airShare:received', function(share)
    m.UI.Send('airShare:received', share)
end)

m:OnNet('phone:airShare:interacted', function(recipient, accepted)
    m.UI.Send('airShare:interacted', { source = recipient, accepted = accepted })
end)
