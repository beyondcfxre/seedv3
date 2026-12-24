--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.RequestStreamedTextureDict(textureDict, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    if not HasStreamedTextureDictLoaded(textureDict) then
        RequestStreamedTextureDict(textureDict, false)

        while not HasStreamedTextureDictLoaded(textureDict) do
            Wait(sleepTime)

            if tickCb then
                tickCb()
            end
        end
    end

    return function()
        SetStreamedTextureDictAsNoLongerNeeded(textureDict)
    end
end

function SEED.RequestNamedPtfxAsset(assetName, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    if not HasNamedPtfxAssetLoaded(assetName) then
        RequestNamedPtfxAsset(assetName)

        while not HasNamedPtfxAssetLoaded(assetName) do
            Wait(sleepTime)

            if tickCb then
                tickCb()
            end
        end
    end

    return function()
        RemoveNamedPtfxAsset(assetName)
    end
end

local ANIM_DICT_RELEASE_DELAY <const> = 5000

local animDictHolders = {}

local missingAnimDicts = {}
local ANIM_DICT_LOAD_TIMEOUT <const> = 10000

local function noRelease() end

function SEED.RequestAnimDict(animDict, sleepTime, tickCb)
    sleepTime = sleepTime or 0

    if type(animDict) ~= 'string' or not DoesAnimDictExist(animDict) then
        if not missingAnimDicts[animDict] then
            missingAnimDicts[animDict] = true
            print(('^3[streaming] anim dict missing, skipped: %s^7'):format(tostring(animDict)))
        end

        return noRelease
    end

    animDictHolders[animDict] = (animDictHolders[animDict] or 0) + 1
    RequestAnimDict(animDict)

    local timeoutAt = GetGameTimer() + ANIM_DICT_LOAD_TIMEOUT

    while not HasAnimDictLoaded(animDict) and GetGameTimer() < timeoutAt do
        Wait(sleepTime)

        if tickCb then
            tickCb()
        end
    end

    local freed = false

    return function()
        if freed then
            return
        end

        freed = true

        SEED.SetTimeout(ANIM_DICT_RELEASE_DELAY, function()
            local holders = animDictHolders[animDict] - 1
            if holders > 0 then
                animDictHolders[animDict] = holders
                return
            end

            animDictHolders[animDict] = nil
            RemoveAnimDict(animDict)
        end)
    end
end
