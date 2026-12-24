--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("characters")

m:OnNet("getCharacters:result", function(characters, oldCharacterInfo, extraCharacterSlots, restorableCharacters, maxBirthYear, pedSlots)
    if type(characters) == "table" then
        m.Characters = characters
    end

    m.PedSlots = type(pedSlots) == "table" and pedSlots or {}

    if oldCharacterInfo then
        m.OldCharacterInfo = oldCharacterInfo
    end

    m.extraCharacterSlots = extraCharacterSlots
    m.MaxBirthYear = maxBirthYear

    m.CharactersInit = true

    if type(restorableCharacters) == "table" then
        m.RestorableCharacters = restorableCharacters
    end
end)

local function leaveSelector(character)
    SEED.Emit('gm:data', 'character', character)

    m.StartIdle()
    m.characterSelectorActive = false
end

local function runExitingCb()
    if m.characterSelectorExitingCb == nil then
        IO.Warn('characters: the selector exit callback is missing, the spawn is skipped')
        return
    end

    m.characterSelectorExitingCb()
end

local function awaitSpawnHook(eventName, character)
    local spawnHook = nil

    SEED.Emit(eventName, function(p)
        spawnHook = p
    end, character)

    if spawnHook then
        Citizen.Await(spawnHook)
    end
end

m:OnNet("createCharacter:result", function(character)
    leaveSelector(character)
    awaitSpawnHook("spawningCreatedCharacter", character)
    runExitingCb()
end)

m:OnNet("selectCharacter:result", function(character)
    m.selectionPendingAt = nil
    leaveSelector(character)
    awaitSpawnHook("spawningSelectedCharacter", character)
    runExitingCb()
end)
