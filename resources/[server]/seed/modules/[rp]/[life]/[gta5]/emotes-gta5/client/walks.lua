--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm('emotes-gta5')
local CFG = m:CFG()

local GAITS <const> = {
    walk = { kvpKey = 'walkstyle_walk', label = i18n("walk") },
    run = { kvpKey = 'walkstyle_run', label = i18n("run") },
    sprint = { kvpKey = 'walkstyle_sprint', label = i18n("emotes_gait_sprint") },
    crouch = { kvpKey = 'walkstyle_crouch', label = i18n("emotes_gait_crouch") }
}

local stored = {}

local appliedClipset = false

local function storeClipset(key, clipset)
    local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(key)
    if not kvpKey then
        return
    end

    if clipset then
        SetResourceKvp(kvpKey, clipset)
    else
        DeleteResourceKvp(kvpKey)
    end
end

local function hasGait(walk, gaitName)
    for _, name in ipairs(walk.gaits) do
        if name == gaitName then
            return true
        end
    end

    return false
end

local function fitsGait(clipset, gaitName)
    for _, walk in pairs(CFG.Walks) do
        if walk[1] == clipset and hasGait(walk, gaitName) then
            return true
        end
    end

    return false
end

local function loadStoredClipsets()
    for gaitName, gait in pairs(GAITS) do
        local kvpKey = CPlayer.GetCharacterExclusiveKvpKey(gait.kvpKey)
        local clipset = kvpKey and GetResourceKvpString(kvpKey) or nil

        stored[gaitName] = fitsGait(clipset, gaitName) and clipset or nil
    end

    CPlayer.Set('CrouchMovementClipset', stored.crouch)
end

function m.GetWalkClipsets()
    return stored.walk, stored.run, stored.sprint, stored.crouch
end

local function setMovementClipset(clipset)
    local playerPed = CPlayer().Ped

    CPlayer.Set('PersistentMovementClipset', clipset)

    if CPlayer.Get('AppliedCrouchClipset') then
        return
    end

    if not clipset then
        ResetPedMovementClipset(playerPed, 0.2)
        return
    end

    local freeAnimSet = GAME.RequestAnimSet(clipset)
    SetPedMovementClipset(playerPed, clipset, 0.2)
    freeAnimSet()
end

local function applyGaitClipset(force)
    if CPlayer.GetFlag(E.PlayerFlags.BlockMovementClipsetChanges) then
        appliedClipset = false
        return
    end

    local playerPed = CPlayer().Ped
    local clipset = stored.walk

    if IsPedSprinting(playerPed) then
        clipset = stored.sprint
    elseif IsPedRunning(playerPed) then
        clipset = stored.run
    end

    if not force and clipset == appliedClipset then
        return
    end

    appliedClipset = clipset

    setMovementClipset(clipset)
end

function m.StartWalk(walkTitle, mode)
    if CPlayer.GetFlag(E.PlayerFlags.BlockMovementClipsetChanges) then
        GAME.Notification(i18n("emotes_walk_blocked"))
        return
    end

    local walk = CFG.Walks[walkTitle]
    if not walk then
        return
    end

    local clipset = walk[1]
    local gait = GAITS[mode]

    if gait and not hasGait(walk, mode) then
        return
    end

    if gait then
        local reset = clipset == stored[mode]

        stored[mode] = not reset and clipset or nil

        storeClipset(gait.kvpKey, stored[mode])
        CPlayer.Set('CrouchMovementClipset', stored.crouch)

        GAME.Notification(reset
            and i18n("emotes_gait_reset", gait.label)
            or i18n("emotes_gait_changed", gait.label))
    else
        for gaitName, gaitData in pairs(GAITS) do
            if hasGait(walk, gaitName) then
                stored[gaitName] = clipset

                storeClipset(gaitData.kvpKey, clipset)
            end
        end

        CPlayer.Set('CrouchMovementClipset', stored.crouch)
    end

    applyGaitClipset(true)
    m.RefreshUiState()
end

function m.ResetGait(mode)
    if not stored[mode] then
        return
    end

    if CPlayer.GetFlag(E.PlayerFlags.BlockMovementClipsetChanges) then
        GAME.Notification(i18n("emotes_walk_reset_blocked"))
        return
    end

    local gait = GAITS[mode]

    stored[mode] = nil

    storeClipset(gait.kvpKey, nil)
    CPlayer.Set('CrouchMovementClipset', stored.crouch)

    applyGaitClipset(true)
    m.RefreshUiState()
    GAME.Notification(i18n("emotes_gait_reset", gait.label))
end

function m.ResetWalk()
    if CPlayer.GetFlag(E.PlayerFlags.BlockMovementClipsetChanges) then
        GAME.Notification(i18n("emotes_walk_reset_blocked"))
        return
    end

    for gaitName, gaitData in pairs(GAITS) do
        stored[gaitName] = nil

        storeClipset(gaitData.kvpKey, nil)
    end

    CPlayer.Set('CrouchMovementClipset', nil)

    applyGaitClipset(true)
    m.RefreshUiState()
    GAME.Notification(i18n("emotes_walk_reset"))
end

function m.ApplyWalkStyle()
    loadStoredClipsets()
    appliedClipset = false

    if not (stored.walk or stored.run or stored.sprint or stored.crouch) then
        return
    end

    applyGaitClipset(true)
    m.RefreshUiState()
end

local GAIT_POLL_INTERVAL <const> = 200

m:Thread(function()
    while true do
        applyGaitClipset()

        Wait(GAIT_POLL_INTERVAL)
    end
end)
