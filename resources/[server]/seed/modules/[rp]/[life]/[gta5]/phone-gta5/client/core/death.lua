--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

function m.impl.OnDeath()
    local live = impl('IsWatchingLive')
    impl('EndLive')

    if live then
        m.UI.Send('instagram:liveEnded', live)
    end

    impl('ToggleFlashlight', false)
    impl('EndCall')
    m.impl.ToggleOpen(false)
end

local alreadyDead = false

local function justDied()
    alreadyDead = true
    m.impl.OnDeath()

    while IsPedDeadOrDying(PlayerPedId(), false) do
        Wait(500)
    end

    alreadyDead = false
end

AddEventHandler('CEventDeath', function(entities)
    if entities[1] == PlayerPedId() and not alreadyDead then
        justDied()
    end
end)

AddEventHandler('CEventEntityDamaged', function()
    if not alreadyDead and IsPedDeadOrDying(PlayerPedId(), false) then
        justDied()
    end
end)
