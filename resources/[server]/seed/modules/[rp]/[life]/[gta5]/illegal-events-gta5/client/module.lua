--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")
local CFG = m:CFG()

local missionText, missionSteps, missionStep = nil, nil, nil

local missionBlips = {}

local missionZones = {}

function m.SetMissionText(text, disableSound, steps, currentStep)
    if not text then
        missionText, missionSteps, missionStep = nil, nil, nil
        return
    end

    if not disableSound then
        PlaySoundFrontend(-1, "Apt_Style_Purchase", "DLC_APT_Apartment_SoundSet")
    end

    local wasMissionTextDefined = missionText ~= nil
    missionText, missionSteps, missionStep = text, steps, currentStep

    if not wasMissionTextDefined then
        m:ThreadNow(function()
            while missionText and not m.hideUI do
                GAME.MissionText(missionText, nil, missionSteps, missionStep, m.eventEndsAt)
                Wait(0)
            end
        end)
    end
end

function m.SetObjectiveBlip(coords, sprite, colour, name, isRoute)
    local objectiveBlip = GAME.RegisterBlip(coords)
      :SetSprite(sprite)
      :SetName(name)
      :SetColour(colour)
      :SetAsShortRange(false)
      :Init()

    if isRoute then
        objectiveBlip:SetRoute(true)
    end

    m.SetMissionBlip(1, objectiveBlip)
end

function m.SetMissionBlip(id, blip)
    if missionBlips[id] then
        missionBlips[id]:Remove()
    end
    missionBlips[id] = blip
end

function m.SetMissionZone(id, zone, onUse)
    if missionZones[id] then
        missionZones[id]:Destroy()
    end
    missionZones[id] = zone

    if onUse then
        zone:OnControl('context_primary', 'released', onUse)
    end
end

function m.GetMissionBlip(id)
    return missionBlips[id]
end

function m.ClearMissionBlip(id)
    if missionBlips[id] then
        missionBlips[id]:Remove()
        missionBlips[id] = nil
    end
end

function m.ClearMissionZone(id)
    if missionZones[id] then
        missionZones[id]:Destroy()
        missionZones[id] = nil
    end
end

function m.ClearAllMissionBlips()
    for _, blip in pairs(missionBlips) do
        blip:Remove()
    end

    missionBlips = {}
end

function m.ClearAllMissionZones()
    for _, zone in pairs(missionZones) do
        zone:Destroy()
    end

    missionZones = {}
end

function m.HideEventsUI(state)
    m.hideUI = state
end