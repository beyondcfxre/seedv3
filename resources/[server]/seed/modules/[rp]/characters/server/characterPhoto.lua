--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('characters')

function m.SetCharacterPhoto(player, character, url)
    if not character or not character.id then
        return false
    end

    if not m.IsValidPhotoUrl(url) then
        return false
    end

    character.photo = url
    character.photoUrl = url
    character.photoUpdatedAt = os.time()

    SEED.SaveCharacter(character)
    SEED.Emit('character:photoUpdated', player, character, url)

    return true
end

function m.GetCharacterPhoto(player, character)
    if not character then
        return nil
    end

    return character.photoUrl or character.photo
end

function m.ClearCharacterPhoto(player, character)
    if not character then
        return
    end

    character.photo = nil
    character.photoUrl = nil
    character.photoUpdatedAt = os.time()

    SEED.SaveCharacter(character)
    SEED.Emit('character:photoUpdated', player, character, nil)
end
