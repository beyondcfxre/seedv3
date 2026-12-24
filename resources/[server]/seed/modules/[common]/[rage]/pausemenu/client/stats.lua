--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pausemenu")

local SAMPLE_DELAY <const> = 500
local MAX_SAMPLE_DISTANCE <const> = 100.0
local MIN_DRIVING_SPEED <const> = 1.0

local DAMAGE_TYPE_BULLET <const> = 3

local VEHICLE_TIME_STAT <const> = "vehicleTime:%d"

local VEHICLE_KINDS <const> = {
    [8] = "Bike",
    [13] = "Bicycle",
    [14] = "Boat",
    [15] = "Heli",
    [16] = "Plane"
}

local DEATH_CAUSE_STATS <const> = {
    [`WEAPON_EXPLOSION`] = "deathsExplosion",
    [`WEAPON_FALL`] = "deathsFall",
    [`WEAPON_FIRE`] = "deathsFire",
    [`WEAPON_RUN_OVER_BY_CAR`] = "deathsRoad",
    [`WEAPON_RAMMED_BY_CAR`] = "deathsRoad",
    [`WEAPON_DROWNING`] = "deathsDrowning",
    [`WEAPON_DROWNING_IN_VEHICLE`] = "deathsDrowning"
}

local function formatNumber(value)
    return Utils.Math.GroupDigits(tostring(math.floor(value)))
end

local function formatDistance(meters)
    if meters < 1000 then
        return ("%s m"):format(formatNumber(meters))
    end

    return ("%s km"):format(formatNumber(meters / 1000))
end

local function formatDuration(ms)
    local minutes = math.floor(ms / 60000)
    if minutes < 60 then
        return ("%dmin"):format(minutes)
    end

    return ("%sh %02dmin"):format(formatNumber(minutes // 60), minutes % 60)
end

local function formatSpeed(metersPerSecond)
    return ("%s km/h"):format(formatNumber(metersPerSecond * 3.6))
end

local function formatMoney(value)
    return SEED.LocalizeCurrency(math.floor(value), "cash", true)
end

local function formatKilograms(value)
    return ("%.1f kg"):format(value)
end

local function formatModel(model)
    if model == 0 then
        return "-"
    end

    local displayName = GetDisplayNameFromVehicleModel(model)
    local label = GetLabelText(displayName)

    return label ~= "NULL" and label or displayName
end

m.RegisterStatCategory({
    id = "general",
    label = i18n("general"),
    title = i18n("pausemenu_stat_title_general"),
    icon = "chart",
    stats = {
        { id = "distance", label = i18n("pausemenu_stat_distance"), format = formatDistance, home = true },
        { id = "distanceWalking", label = i18n("distance_on_foot"), format = formatDistance },
        { id = "distanceRunning", label = i18n("pausemenu_stat_distance_running"), format = formatDistance },
        { id = "distanceSwimming", label = i18n("pausemenu_stat_distance_swimming"), format = formatDistance },
        { id = "timeUnderwater", label = i18n("pausemenu_stat_time_underwater"), format = formatDuration },
        { id = "longestSession", label = i18n("pausemenu_stat_longest_session"), format = formatDuration, home = true },
        { id = "deaths", label = i18n("deaths"), home = true },
        { id = "deathsExplosion", label = i18n("pausemenu_stat_deaths_explosion") },
        { id = "deathsFall", label = i18n("pausemenu_stat_deaths_fall") },
        { id = "deathsFire", label = i18n("pausemenu_stat_deaths_fire") },
        { id = "deathsRoad", label = i18n("pausemenu_stat_deaths_road") },
        { id = "deathsDrowning", label = i18n("pausemenu_stat_deaths_drowning") },
        { id = "organizations", label = i18n("pausemenu_stat_organizations") },
        { id = "ems_revives", label = i18n("pausemenu_stat_ems_revives") },
        { id = "food_kg", label = i18n("pausemenu_stat_food_kg"), format = formatKilograms }
    }
})

m.RegisterStatCategory({
    id = "vehicles",
    label = i18nU("vehicles"),
    title = i18n("pausemenu_stat_title_vehicles"),
    icon = "car",
    stats = {
        { id = "favoriteVehicle", label = i18n("pausemenu_stat_favorite_vehicle"), format = formatModel },
        { id = "topSpeed", label = i18n("pausemenu_stat_top_speed"), format = formatSpeed, home = true },
        { id = "topSpeedVehicle", label = i18n("pausemenu_stat_top_speed_vehicle"), format = formatModel },
        { id = "timeCar", label = i18n("pausemenu_stat_time_car"), format = formatDuration },
        { id = "distanceCar", label = i18n("pausemenu_stat_distance_car"), format = formatDistance },
        { id = "timeBike", label = i18n("pausemenu_stat_time_bike"), format = formatDuration },
        { id = "distanceBike", label = i18n("pausemenu_stat_distance_bike"), format = formatDistance },
        { id = "timeBicycle", label = i18n("pausemenu_stat_time_bicycle"), format = formatDuration },
        { id = "distanceBicycle", label = i18n("pausemenu_stat_distance_bicycle"), format = formatDistance },
        { id = "timeBoat", label = i18n("pausemenu_stat_time_boat"), format = formatDuration },
        { id = "distanceBoat", label = i18n("pausemenu_stat_distance_boat"), format = formatDistance },
        { id = "timeHeli", label = i18n("pausemenu_stat_time_heli"), format = formatDuration },
        { id = "distanceHeli", label = i18n("pausemenu_stat_distance_heli"), format = formatDistance },
        { id = "timePlane", label = i18n("pausemenu_stat_time_plane"), format = formatDuration },
        { id = "distancePlane", label = i18n("pausemenu_stat_distance_plane"), format = formatDistance }
    }
})

m.RegisterStatCategory({
    id = "combat",
    label = i18n("combat"),
    title = i18n("pausemenu_stat_title_combat"),
    icon = "combat",
    stats = {
        { id = "deathsByPlayer", label = i18n("pausemenu_stat_deaths_by_player") },
        { id = "shots", label = i18n("pausemenu_stat_shots") },
        { id = "hits", label = i18n("pausemenu_stat_hits") },
        {
            id = "accuracy",
            label = i18nU("accuracy"),
            max = 100,
            value = function()
                return math.min(100, m.GetStat("hits") / math.max(1, m.GetStat("shots")) * 100)
            end,
            format = function(value)
                return ("%d%%"):format(math.floor(value))
            end
        }
    }
})

m.RegisterStatCategory({
    id = "crimes",
    label = i18n("crimes"),
    title = i18n("pausemenu_stat_title_crimes"),
    icon = "siren",
    stats = {
        { id = "heists", label = i18n("pausemenu_stat_heists") },
        { id = "drug_bags_sold", label = i18n("pausemenu_stat_drug_bags_sold") },
        { id = "speeding_fines", label = i18n("pausemenu_stat_speeding_fines") },
        { id = "speeding_fined", label = i18n("pausemenu_stat_speeding_fined"), format = formatMoney }
    }
})

m.RegisterStatCategory({
    id = "money",
    label = i18n("money"),
    title = i18n("pausemenu_stat_title_money"),
    icon = "money",
    stats = {
        { id = "earned", label = i18n("pausemenu_stat_earned"), format = formatMoney },
        { id = "spent", label = i18n("pausemenu_stat_spent"), format = formatMoney },
        { id = "casino_wagered", label = i18n("pausemenu_stat_casino_wagered"), format = formatMoney },
        { id = "clothing_spent", label = i18n("pausemenu_stat_clothing_spent"), format = formatMoney },
        { id = "jobs", label = i18n("pausemenu_stat_jobs") }
    }
})

local function setStatIfHigher(id, value)
    if value > m.GetStat(id) then
        m.SetStat(id, value)
    end
end

local lastCoords = nil
local lastWeapon, lastAmmo = 0, 0

local function sampleVehicle(vehicle, distance, elapsed)
    local speed = GetEntitySpeed(vehicle)

    if speed < MIN_DRIVING_SPEED then
        return
    end

    local model = GetEntityModel(vehicle)
    local kind = VEHICLE_KINDS[GetVehicleClass(vehicle)] or "Car"

    m.AddStat("time" .. kind, elapsed)
    m.AddStat("distance" .. kind, distance)

    if speed > m.GetStat("topSpeed") then
        m.SetStat("topSpeed", speed)
        m.SetStat("topSpeedVehicle", model)
    end

    local modelTimeId = VEHICLE_TIME_STAT:format(model)
    local modelTime = m.GetStat(modelTimeId) + elapsed

    m.SetStat(modelTimeId, modelTime)

    if modelTime > m.GetStat(VEHICLE_TIME_STAT:format(m.GetStat("favoriteVehicle"))) then
        m.SetStat("favoriteVehicle", model)
    end
end

local function sampleOnFoot(ped, distance, elapsed)
    if IsPedSwimmingUnderWater(ped) then
        m.AddStat("timeUnderwater", elapsed)
    end

    if distance == 0.0 then
        return
    end

    if IsPedSwimming(ped) then
        m.AddStat("distanceSwimming", distance)
    elseif IsPedRunning(ped) or IsPedSprinting(ped) then
        m.AddStat("distanceRunning", distance)
    elseif IsPedWalking(ped) then
        m.AddStat("distanceWalking", distance)
    end
end

local function sampleShots(weapon, ped)
    local ammo = GetAmmoInPedWeapon(ped, weapon)

    if weapon == lastWeapon and ammo < lastAmmo and GetWeaponDamageType(weapon) == DAMAGE_TYPE_BULLET then
        m.AddStat("shots", lastAmmo - ammo)
    end

    lastWeapon = weapon
    lastAmmo = ammo
end

local function sample(elapsed)
    local player = CPlayer()
    local ped = player.Ped
    local coords = GetEntityCoords(ped)
    local distance = lastCoords and #(coords - lastCoords) or 0.0

    lastCoords = coords

    if player.Dead or distance > MAX_SAMPLE_DISTANCE then
        return
    end

    if distance > 0.0 then
        m.AddStat("distance", distance)
    end

    if player.IsDriver then
        sampleVehicle(player.Vehicle, distance, elapsed)
    elseif not player.InVehicle then
        sampleOnFoot(ped, distance, elapsed)
    end

    sampleShots(player.Weapon, ped)
end

SEED.On("playerDied", function(data)
    m.AddStat("deaths")

    if data.killedByPlayer then
        m.AddStat("deathsByPlayer")
    end

    local causeStat = DEATH_CAUSE_STATS[data.deathCause]
    if causeStat then
        m.AddStat(causeStat)
    end
end)

SEED.On("playerDealtDamage", function(data)
    if GetWeaponDamageType(data.weaponUsed) == DAMAGE_TYPE_BULLET then
        m.AddStat("hits")
    end
end)

SEED.On("playerSpawned", function(_, firstSpawn)
    if not firstSpawn then
        return
    end

    m:Thread(function()
        local lastSampleAt = GetGameTimer()

        while true do
            Wait(SAMPLE_DELAY)

            local now = GetGameTimer()

            sample(now - lastSampleAt)
            setStatIfHigher("longestSession", CPlayer.GetSessionPlayTime())

            lastSampleAt = now
        end
    end)
end)
