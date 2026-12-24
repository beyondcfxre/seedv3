--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("cayo-perico")

if CHECK_SERVER_ID("hurricane") then
    function m.LoadCayoPerico()
    end

    function m.UnloadCayoPerico()
    end

    function m.IsIslandLoaded()
        return false
    end

    return
end

local CFG = m:CFG()

local requestedIpl = {
    "h4_islandairstrip",
    "h4_islandairstrip_props",
    "h4_islandx_mansion",
    "h4_islandx_mansion_props",
    "h4_islandx_props",
    "h4_islandxdock",
    "h4_islandxdock_props",
    "h4_islandxdock_props_2",
    "h4_islandxtower",
    "h4_islandx_maindock",
    "h4_islandx_maindock_props",
    "h4_islandx_maindock_props_2",
    "h4_IslandX_Mansion_Vault",
    "h4_islandairstrip_propsb",
    "h4_beach",
    "h4_beach_props",
    "h4_beach_bar_props",
    "h4_islandx_barrack_props",
    "h4_islandx_checkpoint",
    "h4_islandx_checkpoint_props",
    "h4_islandx_Mansion_Office",
    "h4_islandx_Mansion_LockUp_01",
    "h4_islandx_Mansion_LockUp_02",
    "h4_islandx_Mansion_LockUp_03",
    "h4_islandairstrip_hangar_props",
    "h4_IslandX_Mansion_B",
    "h4_islandairstrip_doorsclosed",
    "h4_Underwater_Gate_Closed",
    "h4_mansion_gate_closed",
    "h4_aa_guns",
    "h4_IslandX_Mansion_GuardFence",
    "h4_IslandX_Mansion_Entrance_Fence",
    "h4_IslandX_Mansion_B_Side_Fence",
    "h4_IslandX_Mansion_Lights",
    "h4_islandxcanal_props",
    "h4_beach_props_party",
    "h4_islandX_Terrain_props_06_a",
    "h4_islandX_Terrain_props_06_b",
    "h4_islandX_Terrain_props_06_c",
    "h4_islandX_Terrain_props_05_a",
    "h4_islandX_Terrain_props_05_b",
    "h4_islandX_Terrain_props_05_c",
    "h4_islandX_Terrain_props_05_d",
    "h4_islandX_Terrain_props_05_e",
    "h4_islandX_Terrain_props_05_f",
    "H4_islandx_terrain_01",
    "H4_islandx_terrain_02",
    "H4_islandx_terrain_03",
    "H4_islandx_terrain_04",
    "H4_islandx_terrain_05",
    "H4_islandx_terrain_06",
    "h4_ne_ipl_00",
    "h4_ne_ipl_01",
    "h4_ne_ipl_02",
    "h4_ne_ipl_03",
    "h4_ne_ipl_04",
    "h4_ne_ipl_05",
    "h4_ne_ipl_06",
    "h4_ne_ipl_07",
    "h4_ne_ipl_08",
    "h4_ne_ipl_09",
    "h4_nw_ipl_00",
    "h4_nw_ipl_01",
    "h4_nw_ipl_02",
    "h4_nw_ipl_03",
    "h4_nw_ipl_04",
    "h4_nw_ipl_05",
    "h4_nw_ipl_06",
    "h4_nw_ipl_07",
    "h4_nw_ipl_08",
    "h4_nw_ipl_09",
    "h4_se_ipl_00",
    "h4_se_ipl_01",
    "h4_se_ipl_02",
    "h4_se_ipl_03",
    "h4_se_ipl_04",
    "h4_se_ipl_05",
    "h4_se_ipl_06",
    "h4_se_ipl_07",
    "h4_se_ipl_08",
    "h4_se_ipl_09",
    "h4_sw_ipl_00",
    "h4_sw_ipl_01",
    "h4_sw_ipl_02",
    "h4_sw_ipl_03",
    "h4_sw_ipl_04",
    "h4_sw_ipl_05",
    "h4_sw_ipl_06",
    "h4_sw_ipl_07",
    "h4_sw_ipl_08",
    "h4_sw_ipl_09",
    "h4_islandx_mansion",
    "h4_islandxtower_veg",
    "h4_islandx",
    "h4_islandx_barrack_hatch",
    "h4_islandxdock_water_hatch",
    "h4_beach_party",
    "mmd_antigua_beach_props",
    "mmd_antigua_event_props",
    "mmd_atg_all_em",
    "mmd_atg_apt_pos_city_1",
    "mmd_atg_apt_pos_city_2",
    "mmd_atg_apt_pos_city_3",
    "mmd_atg_apt_pos_city_4",
    "mmd_atg_apt_pos_villa",
    "mmd_atg_barber",
    "mmd_atg_bunker_zone",
    "mmd_atg_bunker_zone_lod",
    "mmd_atg_bunker_zone_props",
    "mmd_atg_bunker_zone_slod",
    "mmd_atg_carmod3",
    "mmd_atg_cave_entry",
    "mmd_atg_cavern_milo_pos",
    "mmd_atg_cimtiary_props",
    "mmd_atg_city",
    "mmd_atg_city_connect",
    "mmd_atg_city_connect_lod",
    "mmd_atg_city_lod",
    "mmd_atg_city_props_a",
    "mmd_atg_city_props_b",
    "mmd_atg_city_props_c",
    "mmd_atg_city_props_oil",
    "mmd_atg_city_slod",
    "mmd_atg_clinic_isl",
    "mmd_atg_clothe",
    "mmd_atg_coast_props",
    "mmd_atg_coca",
    "mmd_atg_coca_lod",
    "mmd_atg_coca_props",
    "mmd_atg_coca_slod",
    "mmd_atg_connect_distantlights",
    "mmd_atg_connect_lodlights",
    "mmd_atg_critical_veg",
    "mmd_atg_drug_plants",
    "mmd_atg_ecletric_station_props",
    "mmd_atg_elec",
    "mmd_atg_escobar",
    "mmd_atg_event",
    "mmd_atg_event_lod",
    "mmd_atg_event_slod",
    "mmd_atg_fleeca",
    "mmd_atg_grass",
    "mmd_atg_grass_2",
    "mmd_atg_grass_2_low",
    "mmd_atg_grass_low",
    "mmd_atg_land",
    "mmd_atg_land_occl_01",
    "mmd_atg_land_occl_02",
    "mmd_atg_land_occl_03",
    "mmd_atg_land_occl_04",
    "mmd_atg_land_occl_bld_01",
    "mmd_atg_land_rd_lod",
    "mmd_atg_land_slod",
    "mmd_atg_light_main",
    "mmd_atg_ligth_distantlights",
    "mmd_atg_ligth_lodlights",
    "mmd_atg_mid_zone",
    "mmd_atg_mid_zone_lod",
    "mmd_atg_mid_zone_props",
    "mmd_atg_mid_zone_slod",
    "mmd_atg_military_props",
    "mmd_atg_rd",
    "mmd_atg_rest",
    "mmd_atg_ruins",
    "mmd_atg_ruins_lod",
    "mmd_atg_ruins_slod",
    "mmd_atg_shop_247",
    "mmd_atg_tatoo",
    "mmd_atg_veg_a",
    "mmd_atg_veg_a_lod",
    "mmd_atg_veg_a_sd",
    "mmd_atg_veg_a_sd_lod",
    "mmd_atg_veg_b",
    "mmd_atg_veg_b_lod",
    "mmd_atg_veg_b_sd",
    "mmd_atg_veg_b_sd_lod",
    "mmd_atg_veg_c",
    "mmd_atg_veg_c_lod",
    "mmd_atg_veg_c_sd",
    "mmd_atg_veg_c_sd_lod",
    "mmd_atg_veg_d",
    "mmd_atg_veg_d_lod",
    "mmd_atg_veg_d_sd",
    "mmd_atg_veg_d_sd_lod",
    "mmd_atg_veg_f",
    "mmd_atg_veg_f_lod",
    "mmd_atg_veg_f_sd",
    "mmd_atg_veg_f_sd_lod",
    "mmd_atg_villa",
    "mmd_atg_villa_lod",
    "mmd_atg_villa_props",
    "mmd_atg_villa_slod",
    "mmd_dlc01_map",
    "mmd_dlc01_props",
    "mmd_fw_props",
    "secret_illegall_bassement_lab_atg"
}

local UNLOAD_DELAY <const> = 200

local islandLoaded = false

local CAYO_TUNNEL_RESOURCE <const> = 'tstudio_cayo_tunnel'

local LS_CAYO_GPS_RESOURCE <const> = 'uni_ls_cayo_gps'

local function isPlayerInCayoTunnel()
    return GetResourceState(CAYO_TUNNEL_RESOURCE) == 'started' and exports[CAYO_TUNNEL_RESOURCE]:isPlayerInTunnel()
end
local islandHopperEnabled = false

local function setIslandHopperEnabled(toggle)
    if islandHopperEnabled == toggle or isPlayerInCayoTunnel() then
        return
    end

    islandHopperEnabled = toggle
    SetIslandHopperEnabled("HeistIsland", toggle)
end

AddEventHandler('tstudio_cayo_tunnel:leavingTunnel', function()
    setIslandHopperEnabled(islandLoaded)
end)

function m.LoadCayoPerico()
    m:Emit('islandLoading', true)
    TriggerEvent('cayoperico:loading', true)

    setIslandHopperEnabled(true)

    for i = 1, #requestedIpl do
        RequestIpl(requestedIpl[i])
    end

    if not isPlayerInCayoTunnel() then
        LoadGlobalWaterType(1)
    end

    SetScenarioGroupEnabled('Heist_Island_Peds', true)
    if GetResourceState(LS_CAYO_GPS_RESOURCE) ~= 'started' then
        SetAiGlobalPathNodesType(1)
    end
    SetAudioFlag("PlayerOnDLCHeist4Island", true)
    SetAmbientZoneListStatePersistent('AZL_DLC_Hei4_Island_Zones', true, true)
    SetAmbientZoneListStatePersistent('AZL_DLC_Hei4_Island_Disabled_Zones', false, true)
    RequestScriptAudioBank("DLC_HEI4/DLCHEI4_GENERIC_01", false, -1)

    m:Emit('islandLoaded', true)
    TriggerEvent('cayoperico:loaded', true)

    islandLoaded = true
end

function m.UnloadCayoPerico()
    islandLoaded = false

    m:Emit('islandLoading', false)
    TriggerEvent('cayoperico:loading', false)

    ReleaseNamedScriptAudioBank("DLC_HEI4/DLCHEI4_GENERIC_01")
    SetAmbientZoneListStatePersistent('AZL_DLC_Hei4_Island_Disabled_Zones', true, true)
    SetAmbientZoneListStatePersistent('AZL_DLC_Hei4_Island_Zones', false, true)
    SetAudioFlag("PlayerOnDLCHeist4Island", false)
    SetAiGlobalPathNodesType(0)
    SetToggleMinimapHeistIsland(false)
    SetScenarioGroupEnabled('Heist_Island_Peds', false)

    if not isPlayerInCayoTunnel() then
        LoadGlobalWaterType(0)
    end

    for i = 1, #requestedIpl do
        RemoveIpl(requestedIpl[i])
    end

    setIslandHopperEnabled(false)

    m:Emit('islandLoaded', false)
    TriggerEvent('cayoperico:loaded', false)
end

m:Thread(function()
    SetMinimapInPrologue(false)
    SetZoneEnabled(GetZoneFromNameId("PROL"), false)
    SetZoneEnabled(GetZoneFromNameId("PRLOG"), false)

    local outsideSince = nil

    while true do
        local coords = GetFinalRenderedCamCoord()

        if m.IsCoordsInIsland(coords) then
            outsideSince = nil

            if not islandLoaded then
                m.LoadCayoPerico()
            end
        else
            if islandLoaded then
                outsideSince = outsideSince or GetGameTimer()

                if GetGameTimer() - outsideSince >= UNLOAD_DELAY then
                    outsideSince = nil
                    m.UnloadCayoPerico()
                end
            end
        end

        Wait(0)
    end
end)

function m.IsIslandLoaded()
    return islandLoaded
end

local currencyCodes = {}

local function indexSettings()
    table.wipe(currencyCodes)

    for _, entry in ipairs(CFG.CurrenciesCode or {}) do
        currencyCodes[entry.currency] = entry.code
    end
end

m:On('settingsInit', indexSettings)

m:On('settingsChanged', function(changed)
    indexSettings()
end)

local function openExchangeMenu(mainMenu, office, exchangeIdx)
    local exchange <const> = office.exchanges[exchangeIdx]
    local fromCode <const>, toCode <const> = currencyCodes[exchange.from], currencyCodes[exchange.to]
    local exchangeRate <const> = m.ExchangeRate(exchange.from, exchange.to)
    local minimumForInt <const> = math.max(math.floor(1 / exchangeRate), 1)
    local amountExchanging = 0

    local menu <const> = SEED.Classes.xMenu('cayo_exchange', exchange.label, i18n('currency_exchange'), true, true)

    local amountBtn <const> = menu:AddButton(i18nU('amount'), i18n('cayo_minimum', Utils.Math.GroupDigits(minimumForInt), fromCode))
        :SetIcon('coins')
        :SetRightText(SEED.LocalizeCurrency(0, exchange.from, true))

    local convertedBtn <const> = menu:AddButton(i18n('cayo_converted_to'))
        :SetIcon('arrow-right-left')
        :SetRightText(SEED.LocalizeCurrency(0, exchange.to, true))
        :SetLocked(true)

    local confirmBtn <const> = menu:AddButton(i18n('confirm')):SetIcon('check')

    menu:AddButton(i18n('rate'))
        :SetIcon('percent')
        :SetRightText(('1 %s = %s %s'):format(fromCode, Utils.Math.GroupDigits(exchangeRate), toCode))
        :SetLocked(true)

    amountBtn:on('buttonPress', function()
        local inputBox = SEED.Classes.InputBox(i18n('cayo_amount_input'), { type = 'number', maxCharacters = 12 })
        inputBox:on('confirmed', function(result)
            inputBox:Close()

            if not result or result < 0 then
                GAME.Notification(i18n("cayo_invalid_amount"), 6)
                return
            end

            local amountAfterTax = result - (result * CFG.TaxPercentage)
            local amountConverted = math.floor(amountAfterTax * exchangeRate)

            if amountConverted > 0 then
                amountExchanging = result
                amountBtn:SetRightText(SEED.LocalizeCurrency(result, exchange.from, true))
                convertedBtn:SetRightText(SEED.LocalizeCurrency(amountConverted, exchange.to, true))
            end
        end)
    end)

    confirmBtn:on('buttonPress', function()
        if amountExchanging == 0 then
            GAME.Notification(i18n("cayo_invalid_amount"), 6)
            return
        end

        m:EmitServer("exchange", office.id, exchangeIdx, amountExchanging)
    end)

    mainMenu:SwitchTo(menu)
end

function m.OpenExchangeOfficeMenu(office)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local menu <const> = SEED.Classes.xMenu('cayo_exchange_office', i18n('currency_exchange'), SERVER_NAME, true, true)

    for i = 1, #office.exchanges do
        menu:AddButton(office.exchanges[i].label)
            :SetIcon('arrow-left-right')
            :SetRightText('→')
            :on('buttonPress', function()
                openExchangeMenu(menu, office, i)
            end)
    end

    menu:Show(true)
end
