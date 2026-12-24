--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('wagner-event-gta5')
local CFG = m:CFG()

local ipls = Modules.Get('ipls')
local target = Modules.Get("target")
local voice = Modules.Get('voice')

local govTerritories = Modules.Get('gov-territories')

local bunkerBlips = {}
local bunkerZones = {}
local doorZone = nil
local doorBunkerIdx = nil

local isInteractingBunker = false

function m.IsInBunker()
    return GetResourceKvpInt(CPlayer.GetCharacterExclusiveKvpKey('bunkerIdx')) ~= 0
end

function m.EnterBunker(animate, bunkerIdx, noTp)
    if isInteractingBunker then
        return
    end

    isInteractingBunker = true

    m:TriggerServerCallback('teleportBunker', function(err, outCoords)
        if err then
            isInteractingBunker = false
            return
        end

        local facilityIpl = ipls.DoomsdayFacility

        local function loadStuff()
            facilityIpl.Ipl.Interior.Load()

            local bunkerCfg = CFG.Bunkers[bunkerIdx]
            voice.ForceChunk(bunkerCfg.voiceChunk)

            facilityIpl.Walls.SetColor(facilityIpl.Colors[bunkerCfg.color])
            facilityIpl.Decals.Set(facilityIpl.Decals[bunkerCfg.style])
            facilityIpl.Lounge.Set(facilityIpl.Lounge.prestige, bunkerCfg.color)
            facilityIpl.Sleeping.Set(facilityIpl.Sleeping.prestige, bunkerCfg.color)
            facilityIpl.Security.Set(facilityIpl.Security.on, bunkerCfg.color)
            facilityIpl.Cannon.Set(facilityIpl.Cannon.on, bunkerCfg.color)

            if m.EventSession.shouldBlackout then
                SetArtificialLightsState(false)
                SetArtificialLightsStateAffectsVehicles(false)
            end

            if m.EventSession.floodingWater or m.EventSession.unfloodingWater then
                m.StopWaterFlooding()
            end

            doorZone = target.Circle({ coords = CFG.BunkerDoorCoords.xyz, radius = 1.0 }, {
                helpText = "Appuyez sur ~INPUT_context_primary~ pour sortir",
                marker = {
                    colour = { r = 255, g = 0, b = 0 }
                }
            })
            doorBunkerIdx = bunkerIdx

            if not noTp then
                GAME.Teleport(CPlayer().Ped, outCoords.xyz, { heading = outCoords.w })
            end

            SetResourceKvpInt(CPlayer.GetCharacterExclusiveKvpKey('bunkerIdx'), bunkerIdx)
        end

        RefreshInterior(facilityIpl.interiorId)

        if animate then
            SEED.DoScreenFadeOut(750)
            Wait(750)
            loadStuff()
            SEED.PlaySoundFile("bunker_door.ogg", E.SoundTypes.EFFECT, 0.3)
            Wait(5000)
            SEED.DoScreenFadeIn(750)
        else
            loadStuff()
        end

        isInteractingBunker = false
    end, bunkerIdx, true)
end

function m.LeaveBunker(animate, bunkerIdx)
    if isInteractingBunker then
        return
    end

    isInteractingBunker = true

    m:TriggerServerCallback('teleportBunker', function(err, outCoords)
        if err then
            isInteractingBunker = false
            return
        end

        local function loadStuff()
            GAME.Teleport(CPlayer().Ped, outCoords)
            DeleteResourceKvp(CPlayer.GetCharacterExclusiveKvpKey('bunkerIdx'))

            govTerritories.ForcePlayerGovTerritoryTick()
            voice.ForceChunk(nil)

            if doorZone then
                doorZone:Destroy()
                doorZone = nil
            end

            ipls.DoomsdayFacility.Ipl.Interior.Remove()
        end

        if animate then
            SEED.DoScreenFadeOut(750)
            Wait(750)
            loadStuff()
            SEED.PlaySoundFile("bunker_door.ogg", E.SoundTypes.EFFECT, 0.3)
            Wait(5000)
            SEED.DoScreenFadeIn(750)
        else
            loadStuff()
        end

        Wait(0)
        if m.EventSession.shouldBlackout then
            SetArtificialLightsState(true)
            SetArtificialLightsStateAffectsVehicles(false)
        end

        if m.EventSession.floodingWater then
            m.StartEventPhaseWaterFlooding()
        elseif m.EventSession.unfloodingWater then
            m.StartEventPhaseWaterUnflooding()
        end

        isInteractingBunker = false
    end, bunkerIdx, false)
end

function m.UnloadBunkers()
    for i = 1, #bunkerBlips do
        bunkerBlips[i]:Destroy()
    end
    bunkerBlips = {}

    for i = 1, #bunkerZones do
        bunkerZones[i]:Destroy()
    end
    bunkerZones = {}
end

function m.LoadBunkers()
    for i = 1, #CFG.Bunkers do
        local bunkerCfg = CFG.Bunkers[i]

        local blip = GAME.RegisterBlip(bunkerCfg.coords)
            :SetSprite(CFG.BunkerBlip.sprite)
            :SetName(CFG.BunkerBlip.name)
            :SetColour(CFG.BunkerBlip.colour)
            :SetScale(GlobalCFG.DefaultBlip.Scale * 2.0)
            :Init()

        bunkerBlips[#bunkerBlips + 1] = blip

        local zone <const> = target.Circle({ coords = bunkerCfg.coords, radius = 2.0 }, {
            helpText = "Appuyez sur ~INPUT_context_primary~ pour entrer",
            marker = { }
        })

        bunkerZones[#bunkerZones + 1] = zone
    end
end

GAME.GetControl('context_primary'):on('released', function()
    if doorZone and doorZone:IsIn() then
        m.LeaveBunker(true, doorBunkerIdx)
        return
    end

    for i = 1, #bunkerZones do
        if bunkerZones[i]:IsIn() then
            m.EnterBunker(true, i)
            return
        end
    end
end)

AddStateBagChangeHandler('UndergroundBunkers', 'global', function(bagName, key, value)
    if value then
        m.LoadBunkers()
    else
        m.UnloadBunkers()

        local bunkerIdx = GetResourceKvpInt(CPlayer.GetCharacterExclusiveKvpKey('bunkerIdx'))
        if bunkerIdx ~= 0 then
            m.LeaveBunker(false, bunkerIdx)
        end
    end
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then return end

    local bunkerIdx = GetResourceKvpInt(CPlayer.GetCharacterExclusiveKvpKey('bunkerIdx'))

    if GlobalState.UndergroundBunkers then
        m.LoadBunkers()

        if bunkerIdx == 0 then
            return
        end

        m.EnterBunker(false, bunkerIdx, true)
    else
        if bunkerIdx == 0 then
            return
        end

        m.LeaveBunker(false, bunkerIdx)
    end
end)