--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("jobsbuilder")
local s = m.Schema("police")
local CFG = s:Get("cfg")

local netEventMod = Modules.Get("net-event")

m.PrivacyGlassNetEvents = {}

m:OnStart(function()
    for i = 1, #CFG.PrivacyGlasses do
        local zone = CFG.PrivacyGlasses[i]
        local states = {}

        for j = 1, #zone.rooms do
            local roomStates = {}

            for k = 1, #zone.rooms[j].glasses do
                roomStates[k] = false
            end

            states[j] = roomStates
        end

        m.PrivacyGlassNetEvents[i] = netEventMod.NetEvent(("privacy-glass:%s"):format(zone.id), zone.coords, 0, { states = states }, CFG.PrivacyGlassSyncDistance, true)
    end
end)
