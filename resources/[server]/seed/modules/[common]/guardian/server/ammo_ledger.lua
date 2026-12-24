--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('guardian')

if not m then
    return
end

local AmmoLedger = {}
local __instance = { __index = AmmoLedger, __type = 'AmmoLedger' }

function AmmoLedger.New(now)
    return setmetatable({ entries = {}, now = now or GetGameTimer }, __instance)
end

function AmmoLedger:Track(weapon, ammo)
    local now = self.now()
    local entry = self.entries[weapon]
    local gain = 0

    if not entry then
        self.entries[weapon] = { ammo = ammo, at = now, gains = {} }
        return 0
    end

    if ammo > entry.ammo then
        gain = ammo - entry.ammo
        entry.gains[#entry.gains + 1] = { at = now, amount = gain }
    end

    entry.ammo = ammo
    entry.at = now

    return gain
end

function AmmoLedger:TotalGain(weapon, windowMs)
    local entry = self.entries[weapon]

    if not entry then
        return 0
    end

    local now = self.now()
    local total = 0

    for i = #entry.gains, 1, -1 do
        local gain = entry.gains[i]

        if now - gain.at > windowMs then
            break
        end

        total = total + gain.amount
    end

    return total
end

function AmmoLedger:Get(weapon)
    local entry = self.entries[weapon]
    return entry and entry.ammo or 0
end

function AmmoLedger:Reset(weapon)
    if weapon then
        self.entries[weapon] = nil
    else
        self.entries = {}
    end
end

function AmmoLedger:Prune()
    local now = self.now()
    local window = 5 * 60 * 1000

    for weapon, entry in pairs(self.entries) do
        local kept = {}

        for i = 1, #entry.gains do
            if now - entry.gains[i].at <= window then
                kept[#kept + 1] = entry.gains[i]
            end
        end

        entry.gains = kept

        if entry.ammo <= 0 and #kept == 0 and now - entry.at > window then
            self.entries[weapon] = nil
        end
    end
end

m.AmmoLedger = AmmoLedger
