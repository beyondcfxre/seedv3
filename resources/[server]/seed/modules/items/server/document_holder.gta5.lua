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

local DOCUMENT_CATEGORY <const> = 'documents'

function m.IsDocumentHolderEquipped(player)
    local holder = S.FindItem(player, nil, 'document_holder')

    return holder ~= nil and S.GetExtra(holder, 'e') == true
end

function m.GetCarriedDocuments(player)
    local documents = {}
    local items = player:GetInventoryItems()

    for i = 1, #items do
        local item = items[i]
        local definition = SEED.GetItem(item.name)

        if definition and definition.category == DOCUMENT_CATEGORY then
            documents[#documents + 1] = item
        end
    end

    return documents
end

SEED.On('equipables:changed', function(player, name, equipped)
    if name ~= 'document_holder' then
        return
    end

    player:SetSession('documentHolderEquipped', equipped == true)
end)

local holder = SEED.GetItem('document_holder')

if holder then
    holder:Action('use', i18n('use'), nil, function(player, invItem)
        m:EmitClient('documentHolder:open', player.source, {
            holderUid = invItem and (invItem.uid or invItem.uniqueId or invItem.id),
            documents = m.GetCarriedDocuments(player),
            equipped = m.IsDocumentHolderEquipped(player)
        })
    end)
end
