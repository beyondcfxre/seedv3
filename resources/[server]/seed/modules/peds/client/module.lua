--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('peds')

m.BlacklistedAnimations = {
    { dict = 'melee@hatchet@streamed_core', anim = 'plyr_rear_takedown_b'},
    { dict = 'melee@large_wpn@streamed_core', anim = 'ground_attack_on_spot'},
    { dict = 'timetable@gardener@clean_pool@', anim = 'idle_b_gardener'},
    { dict = 'amb@prop_human_bum_bin@base', anim = 'base'},
    { dict = 'anim@heists@box_carry@', anim = 'idle'},
    { dict = 'anim@arena@celeb@flat@paired@no_props@', anim = 'piggyback_c_player_a'}
}

m.aboveMaxPlayersForPopulation = GlobalState.AboveMaxPlayersForPopulation

AddStateBagChangeHandler('AboveMaxPlayersForPopulation', 'global', function(bagName, key, value, reserved, replicated)
    m.aboveMaxPlayersForPopulation = value
end)

function m.IsAboveMaxPlayersForPopulation()
    return m.aboveMaxPlayersForPopulation
end

m.purgeEvent = GlobalState.PurgeEvent == true

AddStateBagChangeHandler('PurgeEvent', 'global', function(bagName, key, value, reserved, replicated)
    m.purgeEvent = value == true
end)
