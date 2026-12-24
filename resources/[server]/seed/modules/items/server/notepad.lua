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

local MAX_LENGTH <const> = 8000

local function findOwnedNotepad(player, uid)
    local item = S.FindItem(player, uid, 'notepad')

    if not item then
        return nil
    end

    local itemUid = item.uid or item.uniqueId or item.id

    if uid and itemUid ~= uid then
        return nil
    end

    return item
end

m:OnNet('notepad:update', function(playerId, uid, text)
    local player = SEED.GetPlayer(playerId)

    if not player or type(uid) ~= 'string' or type(text) ~= 'string' then
        return
    end

    if #text > MAX_LENGTH then
        text = text:sub(1, MAX_LENGTH)
    end

    local item = findOwnedNotepad(player, uid)

    if not item then
        return
    end

    S.SetExtra(item, 't', text)
    player:SaveCharacter()
end)

function m.OpenNotepad(player, invItem)
    local uid = invItem and (invItem.uid or invItem.uniqueId or invItem.id)

    if not uid then
        return
    end

    m:EmitClient('notepad:use', player.source, uid)
end

local notepad = SEED.GetItem('notepad')

if notepad then
    notepad:Action('use', i18n('use'), nil, function(player, invItem)
        m.OpenNotepad(player, invItem)
    end)
end
