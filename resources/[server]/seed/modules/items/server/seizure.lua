--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local SEIZURE_ITEM <const> = 'seizure'

S.Register(SEIZURE_ITEM, i18n('items_seizure') or 'Saisie', {
    category = 'other',
    icon = 'seizure',
    weight = 0.5,
    isUnique = true,
    container = { sealed = true }
})

local function isSocietyMember(player, societyId)
    local character = player:GetCharacter()

    for _, society in ipairs(character and character.societies or {}) do
        if society.id == societyId or society.scriptId == societyId then
            return true
        end
    end

    return false
end

function m.CreateSeizure(player, societyId, items)
    local seizure = S.GiveItem(player, SEIZURE_ITEM, 1, {
        societyId = societyId,
        items = items or {},
        sealed = true,
        sealedAt = os.time(),
    })

    if seizure then
        S.Log(player, 'items.seizure.created', '${actor} a scellé une saisie', {
            count = #(items or {}),
        })
    end

    return seizure
end

m:OnNetCb('seizure:unseal', function(playerId, reply, uid)
    local player = SEED.GetPlayer(playerId)
    local item = player and S.FindItem(player, uid, SEIZURE_ITEM)

    if not player or not item then
        return reply(false, 0x1)
    end

    local extra = item.extra or {}
    local societyId = extra.societyId

    if societyId and not isSocietyMember(player, societyId) then
        player:Notify(i18n('items_seizure_other_society'))
        return reply(false, 0x2)
    end

    local content = extra.items or {}
    local given = 0

    if not S.Consume(player, item, 1) then
        return reply(false, 0x1)
    end

    for i = 1, #content do
        local entry = content[i]

        if type(entry) == 'table' and entry.name then
            local added = S.GiveItem(player, entry.name, entry.amount or 1, entry.extra)
            given = given + (added and 1 or 0)
        end
    end

    if given == 0 then
        player:Notify(i18n('items_seizure_unsealed_empty'))
    elseif given == 1 then
        player:Notify(i18n('items_seizure_unsealed', given))
    else
        player:Notify(i18n('items_seizure_unsealed_plural', given))
    end

    S.Log(player, 'items.seizure.unsealed', '${actor} a descellé une saisie', {
        count = given,
    })

    reply(true, given)
end)
