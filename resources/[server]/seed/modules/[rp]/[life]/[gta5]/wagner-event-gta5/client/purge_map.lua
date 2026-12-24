--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')
local CFG = m:CFG()

local PURGE_IPLS <const> = {
    '_lodlights_medium015',
    'w_lodlights_large000',
    'brother_rivia_ambientale_settore_2_onlygrass',
    'brother_rivia_ambientale_settore_2',
    'brother_rivia_greenzone_city',
    'brother_rivia_greenzone_sandy',
    'brother_rivia_mlo_settore_1_milo_',
    'brother_rivia_settore_1_onlygrass',
    'brother_rivia_settore_1',
    'brother_rivia_settore_10_onlygrass',
    'brother_rivia_settore_10',
    'brother_rivia_settore_19_onlygrass',
    'brother_rivia_settore_19',
    'brother_rivia_settore_20_onlygrass',
    'brother_rivia_settore_20',
    'brother_rivia_settore_21_onlygrass',
    'brother_rivia_settore_21',
    'brother_rivia_settore_22_onlygrass',
    'brother_rivia_settore_22',
    'brother_rivia_settore_23_onlygrass',
    'brother_rivia_settore_23',
    'brother_rivia_settore_26_onlygrass',
    'brother_rivia_settore_26',
    'brother_rivia_settore_27_onlygrass',
    'brother_rivia_settore_27',
    'brother_rivia_settore_28_onlygrass',
    'brother_rivia_settore_28',
    'brother_rivia_settore_29_fix_road_miniera',
    'brother_rivia_settore_29_onlygrass',
    'brother_rivia_settore_29',
    'brother_rivia_settore_32_onlygrass',
    'brother_rivia_settore_32',
    'brother_rivia_settore_33_onlygrass',
    'brother_rivia_settore_33',
    'brother_rivia_settore_4_onlygrass',
    'brother_rivia_settore_4',
    'brother_rivia_settore_5_onlygrass',
    'brother_rivia_settore_5',
    'brother_rivia_settore_6_lunapark',
    'brother_rivia_settore_6_molo_farm',
    'brother_rivia_settore_6_onlygrass',
    'brother_rivia_settore_6',
    'brother_rivia_settore_8_onlygrass',
    'brother_rivia_settore_8',
    'brother_rivia_settore_9',
    'abandoned-road',
    'portcity1',
    'car-wrecks-highway',
    'destroyed-railroad',
    'los-santos-destroyed',
    'post-apocalypse-vinewood',
    'highway',
    'highway2',
    'highwayb',
    'ls_freeway_01a',
    'ls_freeway_01b',
    'ls_freeway_01c',
    'ls_freeway_01d',
    'road',
    'road2',
    'road3',
    'road4',
    'road5',
    'road6',
    'mirrorroads',
    'kate_rivia_ambientale_paleto_alberi_1',
    'kate_rivia_ambientale_paleto_alberi_2',
    'kate_rivia_ambientale_paleto_alberi_3',
    'kate_rivia_ambientale_paleto_alberi_4',
    'kate_rivia_ambientale_paleto_alberi_5',
    'kate_rivia_ambientale_sheriff',
    'kate_rivia_paleto_ambientale_buildings_1',
    'kate_rivia_paleto_ambientale_buildings_2',
    'kate_rivia_paleto_ambientale_buildings_3',
    'kate_rivia_paleto_ambientale_buildings_4',
    'kate_rivia_paleto_ambientale_carcassa',
    'kate_rivia_paleto_paradiso_fence',
    'kate_rivia_paleto_paradiso',
    'kate_rivia_settore_11_a',
    'kate_rivia_settore_11_b',
    'kate_rivia_settore_12_a_onlygrass',
    'kate_rivia_settore_12_a',
    'kate_rivia_settore_12_b_onlygrass',
    'kate_rivia_settore_12_b',
    'kate_rivia_settore_12_c_onlygrass',
    'kate_rivia_settore_12_c',
    'kate_rivia_settore_12_d_onlygrass',
    'kate_rivia_settore_12_d',
    'kate_rivia_settore_14_a_onlygrass',
    'kate_rivia_settore_14_a',
    'kate_rivia_settore_14_b_onlygrass',
    'kate_rivia_settore_14_b',
    'kate_rivia_settore_15_a_onlygrass',
    'kate_rivia_settore_15_a',
    'kate_rivia_settore_15_b_onlygrass',
    'kate_rivia_settore_15_b',
    'kate_rivia_settore_15_c_onlygrass',
    'kate_rivia_settore_15_c',
    'kate_rivia_settore_16_onlygrass',
    'kate_rivia_settore_16',
    'kate_rivia_settore_17_a_onlygrass',
    'kate_rivia_settore_17_a',
    'kate_rivia_settore_17_b_onlygrass',
    'kate_rivia_settore_17_b',
    'kate_rivia_settore_18_a_onlygrass',
    'kate_rivia_settore_18_a',
    'kate_rivia_settore_18_b',
    'kate_rivia_settore_21_observatory_props',
    'kate_rivia_settore_24_a',
    'kate_rivia_settore_24_b',
    'kate_rivia_settore_25',
    'kate_rivia_settore_30',
    'kate_rivia_settore_31',
    'kate_rivia_settore_34_a',
    'kate_rivia_settore_34_b',
    'kate_rivia_settore_35',
    'kate_rivia_settore_36',
    'kate_rivia_settore_37_bridge',
    'kate_rivia_settore_37',
    'kate_rivia_settore_38_a',
    'kate_rivia_settore_38_b',
    'kate_rivia_settore_39_a',
    'kate_rivia_settore_39_b',
    'kate_rivia_settore_40_a',
    'casinolot',
    'Savfactory',
    'pillbox-rubble-replacement',
    'player_rivia_settore_13_onlygrass',
    'player_rivia_settore_13',
    'post_apocalyptic_airbase',
    'settore_7_ambientale_player_onlygrass',
    'settore_7_ambientale_player',
    'The',
    'theplayer_rivia_zonaloot_sandy',
    'turiak_loot_rivia_setcinematografico',
    'turiak_rivia_settore_3_onlygrass',
    'turiak_rivia_settore_3'
}

local loadedIpls = {}

function m.SetPurgeMap(enabled)
    if not CFG.PurgeMapEnabled then
        return
    end

    if not enabled then
        for i = 1, #loadedIpls do
            if IsIplActive(loadedIpls[i]) then
                RemoveIpl(loadedIpls[i])
            end
        end

        loadedIpls = {}
        return
    end

    for i = 1, #PURGE_IPLS do
        local name = PURGE_IPLS[i]
        if not IsIplActive(name) then
            RequestIpl(name)
            loadedIpls[#loadedIpls + 1] = name
        end
    end
end

SEED.On('playerSpawned', function(_, firstSpawn)
    if firstSpawn and GlobalState.PurgeEvent then
        m.SetPurgeMap(true)
    end
end)
