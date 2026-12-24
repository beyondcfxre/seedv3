--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not IS_GTA5 then
    return
end

local m = iAm('characters')

m:OnNetCb('getCreationOutfitCollections', function(playerId, reply, model)
    if not SEED.GetPlayer(playerId) then
        return reply({})
    end

    local hash = tonumber(model)

    if not hash then
        return reply({})
    end

    reply(m.GetCreationOutfitCollections(hash))
end)

m:OnNetCb('applySurgery', function(playerId, reply, slotId, surgery, photoUrl)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(false)
    end

    local account = player:GetAccount()
    local slot = math.tointeger(tonumber(slotId))

    if not account or not slot then
        return reply(false)
    end

    local character = m.GetCharacterBySlot(player, slot)

    if not character or character.accountId ~= account.id or type(character.skin) ~= 'table' then
        return reply(false)
    end

    if character.surgeryAvailable ~= true and not player:HasPermission('manage_characters') then
        return reply(false)
    end

    local patch = m.SanitizeSkinPatch(surgery)

    if not patch then
        return reply(false)
    end

    if patch.head ~= nil then
        character.skin.head = patch.head
    end

    if patch.faceFeatures ~= nil then
        character.skin.faceFeatures = patch.faceFeatures
    end

    if type(photoUrl) == 'string' and m.IsValidPhotoUrl(photoUrl) then
        m.SetCharacterPhoto(player, character, photoUrl)
    end

    character.surgeryAvailable = false
    character.lastSurgeryAt = os.time()

    SEED.SaveCharacter(character)
    SEED.Emit('character:surgeryApplied', player, character)

    reply(true)
end)
