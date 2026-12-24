--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.RequestCollisionAtCoords(coords, radius, tickCb)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)

    local sceneFlags = rageE.NewLoadScene.REQUIRE_COLLISION | rageE.NewLoadScene.INTERIOR_AND_EXTERIOR
    if not NewLoadSceneStart(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, radius or 50.0, sceneFlags) then
        return false
    end

    local failTimer = GetGameTimer() + 2000
    while not toboolean(IsNewLoadSceneLoaded()) and failTimer > GetGameTimer() do
        Wait(0)

        if tickCb then
            tickCb()
        end
    end

    NewLoadSceneStop()
    return true
end

function SEED.RequestModel(modelName, sleepTime, tickCb)
    local model = type(modelName) == 'number' and modelName or GetHashKey(modelName)
    sleepTime = sleepTime or 0

    if not HasModelLoaded(model) and IsModelInCdimage(model) then
        RequestModel(model)

        while not HasModelLoaded(model) do
            Wait(sleepTime)

            if tickCb then
                tickCb()
            end
        end
    end

    return function()
        SetModelAsNoLongerNeeded(model)
    end
end

function GTA5.RequestAnimSet(animSet, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    if not HasAnimSetLoaded(animSet) then
        RequestAnimSet(animSet)

        while not HasAnimSetLoaded(animSet) do
            Wait(sleepTime)

            if tickCb then
                tickCb()
            end
        end
    end

    return function()
        RemoveAnimSet(animSet)
    end
end

function GTA5.RequestClipSet(clipSet, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    if not HasClipSetLoaded(clipSet) then
        RequestClipSet(clipSet)

        while not HasClipSetLoaded(clipSet) do
            Wait(sleepTime)

            if tickCb then
                tickCb()
            end
        end
    end

    return function()
        RemoveClipSet(clipSet)
    end
end

function SEED.RequestWeaponAsset(weaponHash, weaponResourceFlags, extraWeaponComponentFlags, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    if not HasWeaponAssetLoaded(weaponHash) then
        RequestWeaponAsset(weaponHash, weaponResourceFlags or 31, extraWeaponComponentFlags or 0)

        while not HasWeaponAssetLoaded(weaponHash) do
            Wait(sleepTime)

            if tickCb then
                tickCb()
            end
        end
    end

    return function()
        RemoveWeaponAsset(weaponHash)
    end
end

function SEED.RequestAudioBank(audioBankName, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    local loaded = RequestScriptAudioBank(audioBankName, false)

    while not loaded do
        Wait(sleepTime)
        loaded = RequestScriptAudioBank(audioBankName, false)
        if tickCb then
            tickCb()
        end
    end

    return function()
        ReleaseNamedScriptAudioBank(audioBankName)
    end
end
