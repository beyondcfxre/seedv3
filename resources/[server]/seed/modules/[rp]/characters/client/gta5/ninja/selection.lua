--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not MATCH_PROJECT('rp:ninja') then
    return
end

local m = iAm("characters")
local CFG = m:CFG()

local ui = Modules.Get('ui')
local environment = Modules.Get('environment')
local villagesQueue = Modules.Get('villages-queue')

local worldEditorMod = Modules.Get('world-editor')

local skillTreeCFG = nil

local CHARACTERS_SPOTS <const> = {
    { coords = vec4(2419.772, 746.0, 515.359, 159.444), dict = 'custom@female_pose_1', anim = 'female_pose_1' },
    { coords = vec4(2423.7, 745.7, 515.4, 210.0), dict = 'timetable@reunited@ig_10', anim = 'isthisthebest_jimmy' },
    { coords = vec4(2411.046, 738.369, 515.307, 295.306), dict = 'timetable@jimmy@mics3_ig_15@', anim = 'idle_a_jimmy' },
    { coords = vec4(2414.641, 727.654, 515.8, 329.611), dict = 'anim@heists@fleeca_bank@hostages@intro', anim = 'intro_loop_ped_a' },
    { coords = vec4(2427.127, 735.730, 515.359, 111.275), dict = 'amb@world_human_leaning@male@wall@back@legs_crossed@base', anim = 'base' },
}

local currentCamHandle = nil
local peds = {}
local cameras = {}

local function createSlotCamera(slotId)
    local spot = CHARACTERS_SPOTS[slotId]
    if not spot then
        return nil
    end

    local camHandle = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    local coords = GetOffsetFromCoordAndHeadingInWorldCoords(spot.coords.x, spot.coords.y, spot.coords.z, spot.coords.w, 0.0, 3.0, 1.0)

    SetCamCoord(camHandle, coords.x, coords.y, coords.z)
    SetCamRot(camHandle, 0.0, 0.0, Utils.Math.GetOppositeHeading(spot.coords.w), rageE.EulerRotOrder.YXZ)
    SetCamFov(camHandle, 50.0)
    ShakeCam(camHandle, 'HAND_SHAKE', 0.3)

    return camHandle
end

local function showCamera(camHandle)
    if currentCamHandle then
        SetCamActiveWithInterp(camHandle, currentCamHandle, 300, 1, 1)
    else
        SetCamActive(camHandle, true)
    end

    RenderScriptCams(true, true, 0, false, false)
    currentCamHandle = camHandle
end

local function getCharacterPayload(slotId, character)
    if not skillTreeCFG then
        skillTreeCFG = Modules.Get('skill-tree'):CFG()
    end

    if not skillTreeCFG then
        IO.Warn('skill-tree config not found in character selection')
        return nil
    end

    local clan = { id = 'none', label = 'Aucun' }
    if character.clan then
        clan = { id = character.clan, label = Utils.String.UpperFirst(character.clan) }
    end

    local playerRank <const> = character.ninjaRank or skillTreeCFG.NinjaRanks[1].rank
    local rank = { currentRank = playerRank, label = character.ninjaRankName or 'Inconnu' }

    return {
        id = slotId,
        name = ('%s %s'):format(character.firstname, character.lastname),
        clan = clan,
        rank = rank,
        jutsuNb = character.unlockedJutsusCount,
        money = character.money or 0,
        level = character.skillLevel or 1,
        element = character.element
    }
end

local function getSlotsPayload()
    local slots = {}

    for i = 1, #CFG.MaxSlotsByCategories do
        local categoryInfo = CFG.MaxSlotsByCategories[i]
        if m.ShouldHideCategory(categoryInfo) then
            goto continue
        end

        local extraSlotsRemaining = categoryInfo.isExtraCharacters and (m.extraCharacterSlots or 0) or 0

        for slotId = categoryInfo.start, categoryInfo.limit do
            local reservedRank = categoryInfo.reservedRank
            local locked = false

            if reservedRank and not CPlayer.IsRank(reservedRank) then
                locked = true
            end

            local characterData = m.Characters[slotId]

            if categoryInfo.isExtraCharacters then
                if characterData then
                    extraSlotsRemaining = extraSlotsRemaining - 1
                end

                if extraSlotsRemaining <= 0 and not characterData then
                    locked = true
                end
            end

            slots[#slots + 1] = {
                slotId = slotId,
                character = characterData and getCharacterPayload(slotId, characterData) or nil,
                requiredRank = reservedRank and reservedRank:upper() or nil,
                locked = locked
            }

            cameras[slotId] = createSlotCamera(slotId)
        end

        ::continue::
    end

    return slots
end

local function showSelectionUi(show)
    ui.SetCurrentPage(show and 'CharacterSelection_UI' or nil)

    if show then
        ui.frame:Focus(true, false)
    else
        ui.frame:Unfocus()
    end
end

local function exitSelection()
    showSelectionUi(false)

    SEED.DoScreenFadeOut(500)
    Wait(500)

    ClearFocus()

    for _, ped in pairs(peds) do
        GAME.DeleteEntity(ped)
    end
    table.wipe(peds)

    for _, cam in pairs(cameras) do
        GAME.DestroyCam(cam, false)
    end
    table.wipe(cameras)
    currentCamHandle = nil
    RenderScriptCams(false, false, 0, false, false)
end

local function spawnPeds()
    local playerCharacters = m.Characters

    for slotId, char in pairs(playerCharacters) do
        local spot = CHARACTERS_SPOTS[slotId]
        if not spot then
            goto skip
        end

        local freeAnimDict = GAME.RequestAnimDict(spot.dict)
        local ped = GAME.SpawnPed(char.skin.model, spot.coords.xyz, spot.coords.w, false)

        FreezeEntityPosition(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        SetEntityInvincible(ped, true)
        SetEntityCollision(ped, false, false)
        SetPedCanLegIk(ped, false)
        SetPedLegIkMode(ped, 0)

        TaskPlayAnim(ped, spot.dict, spot.anim, 8.0, -8.0, -1, rageE.AF.LOOPING, 0.0, false, false, false)
        freeAnimDict()

        GTA5.ApplyPedSkin(ped, char.skin)
        peds[slotId] = ped

        :: skip ::
    end
end

local function handleScene()
    m:Thread(function()
        while m.characterSelectorActive do
            SetWeatherTypeOvertimePersist('EXTRASUNNY', 0.0)
            environment.OverrideClockTimeNextFrame()
            NetworkOverrideClockTime(12, 0, 0)

            Wait(0)
        end
    end)
end

function m.OpenMainMenu()
    local coords = CHARACTERS_SPOTS[1].coords
    SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)
    GAME.RequestCollisionAtCoords(coords, 100.0)

    spawnPeds()
    handleScene()

    showSelectionUi(true)
    ui.SendMessage('characterSelect_setSlots', { slots = getSlotsPayload() })

    GAME.LoadingPromptHide()
    SEED.DoScreenFadeIn(1000)
end

ui:On('ready', function()
    ui.frame:on('message', function(msg, cb)
        if not ui.GetCurrentPage() == 'CharacterSelection_UI' then
            return
        end

        if msg.action == 'characterSelect_confirm' then
            local characterData = m.Characters[msg.slotId]
            if not characterData then
                return
            end

            exitSelection()

            villagesQueue.RequestJoinVillage(characterData.pob, function()
                if worldEditorMod then
                    worldEditorMod.DropPendingEvents()
                end

                m:EmitServer('selectCharacter', msg.slotId)
            end)
        elseif msg.action == 'characterSelect_setPreviewed' then
            local camHandle = cameras[msg.slotId]
            if not camHandle then
                return
            end

            showCamera(camHandle)
        elseif msg.action == 'characterSelect_createNewCharacter' then
            exitSelection()
            m.OpenNinjaCreateCharacterMenu(msg.slotId)
        end
    end)
end)