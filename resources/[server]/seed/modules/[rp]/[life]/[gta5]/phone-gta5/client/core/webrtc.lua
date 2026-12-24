--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local actions <const> = {
    createdPeer = function(data) m:EmitServer('phone:webrtc:createdPeer', data.peerId) end,
    deletedPeer = function(data) m:EmitServer('phone:webrtc:deletedPeer', data.peerId) end,
    signal = function(data) m:EmitServer('phone:webrtc:signal', data.from, data.target, data.signalData) end,
}

m.UI.On('WebRTC', function(data, cb)
    local action = type(data) == 'table' and actions[data.action]

    if action then
        action(data)
    else
        IO.Debug(('WebRTC: unknown action %s'):format(tostring(type(data) == 'table' and data.action)))
    end

    cb('ok')
end)

m.UI.On('Realtime', function(_, cb)
    cb(false)
end)

m:OnNet('phone:webrtc:signal', function(data)
    m.UI.Send('webrtc:signal', data)
end)

m:OnNet('phone:webrtc:endCall', function(from)
    m.UI.Send('webrtc:endCall', { from = from })
end)
