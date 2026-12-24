--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('ped')
if not m then
    return
end

CreateThread(function()
    while true do
        Wait(5000)

        for playerId, entry in pairs(m.knockedOut) do
            if entry.untilAt <= GetGameTimer() then
                m.knockedOut[playerId] = nil

                local player = SEED.GetPlayer(playerId)
                if player then
                    player:ClearSession('knockedOut')
                    m:EmitClient('ped:knockedOut', playerId, false)
                end
            end
        end
    end
end)
