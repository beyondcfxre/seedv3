--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("rageshit")
local CFG = m:CFG()

local isRunSprintMultiplierPausedNextFrame = false
local isRadarZoomPausedNextFrame = false

local FPS_BOOST_SETTING <const> = "graphics.fpsBoost"
local DEFAULT_LOD_SCALE <const> = 0.90
local LOD_SCALE_MIN <const> = 0.90
local LOD_SCALE_MAX <const> = 1.50
local FLASHLIGHT_FADE_BOOST <const> = 10.0
local FLASHLIGHT_FADE_DEFAULT <const> = 100.0
local LIGHTS_CUTOFF_BOOST <const> = 10.0
local LIGHTS_CUTOFF_DEFAULT <const> = 0.0

local fpsBoostEnabled = true
local fpsBoostApplied = false
local targetLodScale = DEFAULT_LOD_SCALE
local effectiveLodScale = DEFAULT_LOD_SCALE
local lodBypassUntil = 0
local lastLodCoords = nil
local lodScaleConvarListener = nil

local function readLodScale()
    local v = tonumber(GetConvar("lod_scale", tostring(DEFAULT_LOD_SCALE)))
    if not v then
        return DEFAULT_LOD_SCALE
    end

    return math.max(LOD_SCALE_MIN, math.min(LOD_SCALE_MAX, v))
end

local function applyFpsBoostState(enabled)
    if enabled == fpsBoostApplied then
        return
    end

    fpsBoostApplied = enabled
    SetReducePedModelBudget(enabled)
    SetReduceVehicleModelBudget(enabled)
    DisableVehicleDistantlights(enabled)
    SetFlashLightFadeDistance(enabled and FLASHLIGHT_FADE_BOOST or FLASHLIGHT_FADE_DEFAULT)
    SetLightsCutoffDistanceTweak(enabled and LIGHTS_CUTOFF_BOOST or LIGHTS_CUTOFF_DEFAULT)
    CascadeShadowsEnableEntityTracker(enabled)
end

local function setFpsBoost(enabled)
    fpsBoostEnabled = enabled == true
    if fpsBoostEnabled then
        local player = CPlayer()
        lastLodCoords = player and player.Coords or nil
        lodBypassUntil = 0
        effectiveLodScale = targetLodScale
    end
    applyFpsBoostState(fpsBoostEnabled)
end

local function teleportPlayerToGround()
    local playerCoords = CPlayer().Coords
    local zCoords = GAME.GetLowestGroundZForCoords(playerCoords)
    local groundCoords = vec3(playerCoords.x, playerCoords.y, zCoords + 0.5)
    m:TriggerServerCallback("askForUnstuck", function(err)
        if err then
            return
        end

        GAME.Teleport(CPlayer().Ped, groundCoords, { withVehicle = true })
    end, groundCoords)
end

m:OnStart(function()
    if IS_GTA5 then
        targetLodScale = readLodScale()
        effectiveLodScale = targetLodScale
        lodScaleConvarListener = AddConvarChangeListener("lod_scale", function()
            targetLodScale = readLodScale()
            if fpsBoostEnabled and GetGameTimer() >= lodBypassUntil then
                effectiveLodScale = targetLodScale
            end
        end)

        local pausemenu = Modules.Get("pausemenu")
        local initialFpsBoost = not pausemenu or pausemenu.RegisterSetting(FPS_BOOST_SETTING, true, setFpsBoost) ~= false
        setFpsBoost(initialFpsBoost)
    end

    m:Thread(function()
        if IS_GTA5 then
            local MELEE_DAMAGE_MODIFIER <const> = 0.5

            SetAudioFlag("DisableFlightMusic", true)
            DisableIdleCamera(true)
            SetMaxWantedLevel(0)

            if SetKeyMappingHideResources then
                SetKeyMappingHideResources(true)
            end

            StatSetInt(`MP0_SHOOTING_ABILITY`, 100, true)
            StatSetInt(`MP0_STEALTH_ABILITY`, 100, true)
            StatSetInt(`MP0_FLYING_ABILITY`, 100, true)
            StatSetInt(`MP0_WHEELIE_ABILITY`, 100, true)
            StatSetInt(`MP0_LUNG_CAPACITY`, 100, true)
            StatSetInt(`MP0_STRENGTH`, 100, true)
            StatSetInt(`MP0_STAMINA`, 0, true)
            StatSetFloat(`MP0_PLAYER_MENTAL_STATE`, 100.0, true)

            StatSetInt(`MP0_WALLET_BALANCE`, 0, true)
            StatSetInt(`BANK_BALANCE`, 0, true)

            local aimTurningThresholdsSet = false
            local nextHeldValues = 0
            local nextStatsReset = 0

            while true do
                local Player = CPlayer()

                SetAiMeleeWeaponDamageModifier(MELEE_DAMAGE_MODIFIER)

                DisablePlayerVehicleRewards(Player.ID)
                SetPlayerHealthRechargeMultiplier(Player.ID, 0.0)

                if isRunSprintMultiplierPausedNextFrame then
                    isRunSprintMultiplierPausedNextFrame = false
                else
                    SetRunSprintMultiplierForPlayer(Player.ID, 1.0)
                end

                SetSwimMultiplierForPlayer(Player.ID, 1.0)

                InvalidateVehicleIdleCam()

                if SetPedTurningThresholds then
                    if Player.InVehicle then
                        if aimTurningThresholdsSet then
                            SetPedTurningThresholds(-45.0, 135.0)
                            aimTurningThresholdsSet = false
                        end
                    else
                        if not aimTurningThresholdsSet then
                            SetPedTurningThresholds(-135.0, 135.0)
                            aimTurningThresholdsSet = true
                        end
                    end
                end

                local now = GetGameTimer()

                if now >= nextHeldValues then
                    nextHeldValues = now + 250

                    SetPlayerMeleeWeaponDamageModifier(Player.ID, MELEE_DAMAGE_MODIFIER)
                    SetWeaponDamageModifier(`weapon_unarmed`, MELEE_DAMAGE_MODIFIER)

                    if GetPlayerWantedLevel(Player.ID) > 0 then
                        ClearPlayerWantedLevel(Player.ID)
                        SetMaxWantedLevel(0)
                    end

                    if fpsBoostEnabled then
                        local coords = Player.Coords
                        if (lastLodCoords and #(coords - lastLodCoords) > 100.0) or IsPlayerSwitchInProgress() or IsScreenFadedOut() then
                            lodBypassUntil = now + 3500
                        end
                        lastLodCoords = coords
                        effectiveLodScale = now < lodBypassUntil and 1.0 or targetLodScale
                    end
                end

                if now >= nextStatsReset then
                    nextStatsReset = now + 1000

                    StatSetInt(`MPPLY_KILLS_PLAYERS`, 0, true)
                    StatSetInt(`MP0_KILLS_ARMED`, 0, true)
                    StatSetFloat(`MP0_KILLS_IN_FREE_AIM`, 0.0, true)
                    StatSetInt(`MP0_KILLS`, 0, true)
                    StatSetInt(`MP0_DEATHS`, 0, true)
                    StatSetInt(`MP0_DEATHS_PLAYER`, 0, true)
                    StatSetInt(`MP0_SHOTS`, 0, true)
                    StatSetFloat(`MP0_WEAPON_ACCURACY`, 0.0, true)
                    StatSetInt(`MP0_HITS`, 0, true)
                    StatSetInt(`MP0_HITS_PEDS_VEHICLES`, 0, true)
                    StatSetInt(`MP0_HEADSHOTS`, 0, true)
                    StatSetInt(`MP0_PLAYER_HEADSHOTS`, 0, true)
                    StatSetInt(`MP0_PLAYER_KILLS_ON_SPREE`, 0, true)
                    StatSetInt(`MP0_LONGEST_KILLING_SPREE`, 0, true)
                    StatSetInt(`MP0_LONGEST_KILLING_SPREE_TIME`, 0, true)
                    StatSetInt(`MP0_KILLS_PLAYERS`, 0, true)
                    StatSetInt(`MP0_KILLS_STEALTH`, 0, true)
                    StatSetInt(`MP0_KILLS_INNOCENTS`, 0, true)
                end

                if isRadarZoomPausedNextFrame then
                    isRadarZoomPausedNextFrame = false
                else
                    SetRadarZoomToDistance(75.0)
                end

                if HAS_ASSET('amb-roxwood-map') then

                    ExtendWorldBoundaryForPlayer(-16000.0, -16000.0, -1700.0)
                    ExtendWorldBoundaryForPlayer(16000.0, 16000.0, 2700.0)
                end

                if IS_PROJECT_ATTRIBUTE('wl') and not CHECK_SERVER_ID("hurricane") then
                    if not Player.InVehicle then
                        HideHudAndRadarThisFrame()
                    end
                end

                if MAP == 'london' and Player.Coords.z < -90.0 then
                    teleportPlayerToGround()
                end

                if fpsBoostEnabled and effectiveLodScale ~= 1.0 then
                    OverrideLodscaleThisFrame(effectiveLodScale)
                end

                Wait(0)
            end
        elseif IS_RDR3 then
            do
                local doorHashes = {
                    -408139633,
                    -1652509687,
                    -977211145,
                    -1206757990,
                    -1477943109,
                    2089945615,
                    -2136681514,
                    1733501235,
                    531022111,
                }

                for i = 1, #doorHashes do
                    AddDoorToSystemNew(doorHashes[i], true, true, false, 0, 0, false)
                    DoorSystemSetDoorState(doorHashes[i], 0)
                end
            end

            while true do
                local Player = CPlayer()

                SetPlayerHealthRechargeMultiplier(Player.ID, 0.0)
                SetPlayerStaminaRechargeMultiplier(Player.ID, 1.0)
                SetSwimMultiplierForPlayer(Player.ID, 1.0)

                if GetPlayerWantedLevel(Player.ID) ~= 0 then
                    ClearPlayerWantedLevel(Player.ID)
                end

                Wait(0)
            end
        end
    end)

end)

m:OnStop(function()
    if IS_GTA5 then
        if lodScaleConvarListener then
            RemoveConvarChangeListener(lodScaleConvarListener)
            lodScaleConvarListener = nil
        end

        applyFpsBoostState(false)
    end
end)

function m.PauseRunSprintMultiplierNextFrame()
    isRunSprintMultiplierPausedNextFrame = true
end

function m.PauseRadarZoomNextFrame()
    isRadarZoomPausedNextFrame = true
end

if DEV or MAP == "london" then
    m:Thread(function()
        RegisterCommand("stuck", function(src, args)
            teleportPlayerToGround()
        end, false)

        TriggerEvent('chat:addSuggestion', '/stuck', i18nU("stuck_command_help_text"), {})
    end)
end