--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm('emotes-gta5')

local IDLE_KVP_KEY <const> = 'idle_anim'
local IDLE_DELAY <const> = 15000
local IDLE_POLL_INTERVAL <const> = 250

local cachedIdleId = nil
local cachedIdleEmote = nil

function m.GetIdleEmote()
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(IDLE_KVP_KEY)

    return kvpKey and GetResourceKvpString(kvpKey) or nil
end

function m.ToggleIdleEmote(emoteId)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(IDLE_KVP_KEY)
    if not kvpKey then
        return false
    end

    local cleared = GetResourceKvpString(kvpKey) == emoteId

    if cleared then
        DeleteResourceKvp(kvpKey)
    else
        SetResourceKvp(kvpKey, emoteId)
    end

    cachedIdleId = nil
    cachedIdleEmote = nil

    m.RefreshUiState()

    return cleared
end

local function playIdleEmote()
    if CPlayer.GetFlag(E.PlayerFlags.BlockAnimations) then
        return
    end

    local emoteId = m.GetIdleEmote()
    if not emoteId then
        return
    end

    local emote = cachedIdleId == emoteId and cachedIdleEmote or nil
    if not emote then
        local hadLazyConfigs = m.HasAnyLazyEmoteConfigLoaded and m.HasAnyLazyEmoteConfigLoaded() or false
        emote = m.GetEmote(emoteId)
        cachedIdleId = emoteId
        cachedIdleEmote = emote

        if not hadLazyConfigs and m.ReleaseLazyEmoteConfigs and not (m.IsCatalogSent and m.IsCatalogSent()) then
            m.ReleaseLazyEmoteConfigs()
        end
    end

    if not emote then
        return
    end

    m.PlayEmote(CPlayer().Ped, emote, emoteId)
end

local function isIdleAllowed()
    local playerPed = CPlayer().Ped

    return DoesEntityExist(playerPed)
        and not IsPedDeadOrDying(playerPed, true)
        and IsPedOnFoot(playerPed)
        and IsPedStill(playerPed)
        and not IsPedRagdoll(playerPed)
        and not IsPedFalling(playerPed)
        and not IsPedJumping(playerPed)
        and not IsPedClimbing(playerPed)
        and not IsPedVaulting(playerPed)
        and not IsPedSwimming(playerPed)
        and not IsPedInCover(playerPed, false)
        and not IsPedInCombat(playerPed, 0)
        and not IsPedInMeleeCombat(playerPed)
        and not IsPedShooting(playerPed)
        and not IsPedReloading(playerPed)
        and not IsPedBeingStunned(playerPed, 0)
        and not IsPedGettingIntoAVehicle(playerPed)
        and not IsPedUsingAnyScenario(playerPed)
        and not IsPedRunningMobilePhoneTask(playerPed)
        and not IsNuiFocused()
        and (m.GetCurrentAnimation() or not GetIsTaskActive(playerPed, 134))
end

local function isMovePressed()
    return IsDisabledControlPressed(0, rageE.Controls.INPUT_MOVE_UP_ONLY)
        or IsDisabledControlPressed(0, rageE.Controls.INPUT_MOVE_DOWN_ONLY)
        or IsDisabledControlPressed(0, rageE.Controls.INPUT_MOVE_LEFT_ONLY)
        or IsDisabledControlPressed(0, rageE.Controls.INPUT_MOVE_RIGHT_ONLY)
end

m:Thread(function()
    local busySince = GetGameTimer()
    local idleAnimation = nil

    while true do
        local allowed = isIdleAllowed()
        local currentAnimation = m.GetCurrentAnimation()

        if currentAnimation and currentAnimation == idleAnimation and (not allowed or isMovePressed()) then
            m.CancelEmote()
        end

        if not allowed or currentAnimation then
            busySince = GetGameTimer()
        elseif (GetGameTimer() - busySince) >= IDLE_DELAY then
            playIdleEmote()

            idleAnimation = m.GetCurrentAnimation()
            busySince = GetGameTimer()
        end

        Wait(IDLE_POLL_INTERVAL)
    end
end)
