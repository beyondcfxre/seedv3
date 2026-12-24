--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local HEALTH_FLOOR <const> = 99
local HUD_STATUSES <const> = { hunger = true, thirst = true }

local function getPlayerHealthPercent()
    local health <const> = CPlayer().Health - HEALTH_FLOOR
    local maxHealth <const> = GetEntityMaxHealth(CPlayer().Ped) - HEALTH_FLOOR

    return math.max(0.0, health / maxHealth * 100.0)
end

local function getPermanentDamagePercent()
    local maxHealth <const> = GetEntityMaxHealth(CPlayer().Ped) - HEALTH_FLOOR
    return maxHealth > 0 and SEED.GetPlayerPermanentDamage() / maxHealth * 100.0 or 0.0
end

local function getPlayerArmorPercent()
    return CPlayer().Armor * (100 / GetPlayerMaxArmour(CPlayer().ID))
end

local function sendStatuses(statuses)
    m.SendHud({ action = "setStatuses", statuses = statuses })
end

local statusesInitialized = false

function m.AreStatusesInitialized()
    return statusesInitialized
end

local lastHealthPercent, lastArmorPercent = nil, nil
function m.PushInitialStatuses()
    lastHealthPercent = getPlayerHealthPercent()
    lastArmorPercent = getPlayerArmorPercent()

    local statusesPayload = {
        { id = "health", value = lastHealthPercent },
        { id = "armor", value = lastArmorPercent },
        { id = "permanentDamage", value = getPermanentDamagePercent() }
    }

    for statusType in pairs(HUD_STATUSES) do
        local status <const> = CPlayer.GetCharacterStatus(statusType)
        if status then
            statusesPayload[#statusesPayload + 1] = {
                id = statusType,
                value = status.amount * (100 / status.maximum),
                boostLevel = status.isBoostActivated and (status.boostLevel or 1) or 0
            }
        end
    end

    sendStatuses(statusesPayload)

    statusesInitialized = true
end

function m.UpdateStatuses()
    local statusesPayload = nil

    local healthPercent <const> = getPlayerHealthPercent()
    if healthPercent ~= lastHealthPercent then
        lastHealthPercent = healthPercent
        statusesPayload = { { id = "health", value = healthPercent } }
    end

    local armorPercent <const> = getPlayerArmorPercent()
    if armorPercent ~= lastArmorPercent then
        lastArmorPercent = armorPercent
        statusesPayload = statusesPayload or {}
        statusesPayload[#statusesPayload + 1] = { id = "armor", value = armorPercent }
    end

    if statusesPayload then
        sendStatuses(statusesPayload)
    end
end

local fullTime = 0.0
local tankOxygen = nil
local breathOnStamina = false
local lastOxygen = nil

function m.SetOxygenTank(percent)
    tankOxygen = percent
end

function m.GetOxygenTank()
    return tankOxygen
end

function m.SetBreathOnStamina(enabled)
    breathOnStamina = enabled
end

function m.UpdateOxygen()
    local ped <const> = CPlayer().Ped
    local timeLeft <const> = GetPlayerUnderwaterTimeRemaining(CPlayer().ID)
    local oxygen = nil

    if not IsPedSwimming(ped) then
        fullTime = timeLeft
    elseif IsPedSwimmingUnderWater(ped) and not breathOnStamina then
        local percent <const> = tankOxygen or math.max(0.0, timeLeft) / fullTime * 100

        oxygen = math.floor(percent + 0.5)
    end

    if oxygen == lastOxygen then
        return
    end

    lastOxygen = oxygen

    m.SendHud({ action = "hud_setOxygen", oxygen = oxygen })
end

SEED.On("player:permanentDamageUpdated", function()
    if statusesInitialized then
        sendStatuses({ { id = "permanentDamage", value = getPermanentDamagePercent() } })
    end
end)

SEED.On("status:clientAmountUpdated", function(statusType, amount)
    if not HUD_STATUSES[statusType] then
        return
    end

    local status <const> = CPlayer.GetCharacterStatus(statusType)
    if not status then
        return
    end

    sendStatuses({ { id = statusType, value = amount * (100 / status.maximum) } })
end)

SEED.On("status:clientBoostToggled", function(statusType, toggle, level)
    if not HUD_STATUSES[statusType] then
        return
    end

    sendStatuses({ { id = statusType, boostLevel = toggle and (level or 1) or 0 } })
end)
