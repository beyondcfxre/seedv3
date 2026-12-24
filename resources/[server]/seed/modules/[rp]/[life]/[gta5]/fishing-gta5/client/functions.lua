--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("fishing-gta5")
local CFG = m:CFG()

local audio = Modules.Get('audio')

local TUTORIAL_STEP_VOLUME <const> = 0.45

local frame = nil

local minigameVisible = false
local discoveryVisible = false

m.OnMinigameResult = nil

m.OnMinigamePhase = nil

m.OnMinigameGate = nil

function m.PlayFishingAnim(plyPed, animDict, animName, duration, flags, blendOutSpeed, blendInSpeed)
    blendOutSpeed = blendOutSpeed or 1.0
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(plyPed, animDict, animName, blendInSpeed or 1.0, blendOutSpeed, duration, flags, 0.0, false, false, false)
    freeAnimDict()
end

local WATER_PROBE_DISTANCES <const> = { 3.0, 5.0, 7.0 }
local WATER_PROBE_DEPTH <const> = 15.0
local WATER_PROBE_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectRiver

local function probeWaterAhead(playerPed, headZ, distance)
    local point <const> = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, distance, 0.0)

    local result, waterZ = TestVerticalProbeAgainstAllWater(point.x, point.y, headZ, rageE.TraceFlags.IntersectWorld)
    if result == rageE.WaterTestResult.SCRIPT_WATER_TEST_RESULT_WATER and headZ - waterZ <= WATER_PROBE_DEPTH then
        return vector3(point.x, point.y, waterZ)
    end

    local handle <const> = StartExpensiveSynchronousShapeTestLosProbe(point.x, point.y, headZ, point.x, point.y, headZ - WATER_PROBE_DEPTH, WATER_PROBE_FLAGS, playerPed, rageE.TraceOptionFlags.None)
    local _, hit, endCoords, _, materialHash = GetShapeTestResultIncludingMaterial(handle)
    if hit and materialHash == rageE.MaterialHashes.Water then
        return endCoords
    end

    return nil
end

function m.WaterCheck(playerPed)
    local headCoords = GetPedBoneCoords(playerPed, 31086, 0.0, 0.0, 0.0)
    local offsetCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 50.0, -25.0)
    local water, waterCoords = TestProbeAgainstWater(headCoords.x, headCoords.y, headCoords.z, offsetCoords.x, offsetCoords.y, offsetCoords.z)
    if water then
        return true, waterCoords
    end

    for i = 1, #WATER_PROBE_DISTANCES do
        local coords <const> = probeWaterAhead(playerPed, headCoords.z, WATER_PROBE_DISTANCES[i])
        if coords then
            return true, coords
        end
    end

    return false, nil
end

function m.HasBait()
    local playerInventory = CPlayer.GetCharacterInventory()
    if not playerInventory then
        return false
    end

    return playerInventory:HasItem('fishingbait')
end

local function effectsVolume()
    return SEED.NormalizeVolumeBySoundType(E.SoundTypes.EFFECT, 1.0)
end

local function ensureFrame()
    if frame then
        return
    end

    local p = promise.new()
    frame = SEED.AddFrame('fishing-gta5', ("%s/html/index.html"):format(m:GetCfxNuiPath()), false)

    frame:once('load', function()
        p:resolve()
    end)

    frame:on('message', function(data, cb)
        if data.action == 'fishing:result' then
            m.OnMinigameResult(data.outcome)
        elseif data.action == 'fishing:phase' then
            m.OnMinigamePhase(data.phase)
        elseif data.action == 'fishing:step' then
            m.PlayTutorialStepSound()
        elseif data.action == 'fishing:gate' then
            m.OnMinigameGate(data.open)
        elseif data.action == 'fishing:state' then
            m.OnFightState(data)
            if m.OnFightInput then
                m.OnFightInput(data)
            end
        elseif data.action == 'fishing:discoveryDone' then
            discoveryVisible = false
            m.UpdateFrameVisibility()
        end

        cb({})
    end)

    Citizen.Await(p)
end

function m.UpdateFrameVisibility()
    if not frame then
        return
    end

    if minigameVisible or discoveryVisible then
        frame:Show()
    else
        frame:Hide()
    end
end

function m.ShowMinigame(difficulty, showTutorial)
    ensureFrame()

    minigameVisible = true
    m.UpdateFrameVisibility()

    frame:SendMessage({
        action = 'fishing:start',
        strikeDuration = CFG.Minigame.strikeDuration,
        reel = m.ScaleMinigameReel(difficulty or CFG.DefaultDifficulty),
        tutorial = showTutorial == true,
        volume = effectsVolume(),
    })
end

function m.HideMinigame()
    if not frame then
        return
    end

    minigameVisible = false

    m.OnFightState(nil)

    frame:SendMessage({ action = 'fishing:stop' })
    m.UpdateFrameVisibility()
end

function m.ShowDiscovery(fish)
    ensureFrame()

    discoveryVisible = true
    m.UpdateFrameVisibility()

    frame:SendMessage({ action = 'fishing:discovery', fish = fish, volume = effectsVolume() })
end

function m.PlayTutorialStepSound()
    if not audio then
        return
    end

    audio.PlaySound(nil, ('%s/sounds/tutorial_step.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, nil, {
        volume = TUTORIAL_STEP_VOLUME
    })
end

function m.SendNext()
    if not frame then
        return
    end

    frame:SendMessage({ action = 'fishing:next' })
end

function m.SendInput(holding, axisRate)
    if not frame then
        return
    end

    frame:SendMessage({ action = 'fishing:input', holding = holding, axisRate = axisRate })
end

function m.HasFish(fishItemsNames)
    local playerInventory = CPlayer.GetCharacterInventory()
    local invItems = playerInventory.items

    for i = 1, #invItems do
        if fishItemsNames[invItems[i].name] then
            return true
        end
    end

    return false
end
