--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("items")

local inventoryMod = Modules.Get('inventory')

local emotesMod = Modules.Get('emotes-gta5')

local frame = nil

local currentNotepadUid = nil

local function ensureFrame()
    if frame then
        return
    end

    local p = promise.new()
    frame = SEED.AddFrame('notepad', ("%s/notepad_ui/index.html"):format(m:GetCfxNuiPath()), false)

    frame:once('load', function()
        p:resolve()
    end)

    frame:on('message', function(data, cb)
        if data.action == 'hideUi' then
            frame:Unfocus()
            frame:Hide()

            if emotesMod then
                emotesMod.StopWritingEmote()
            end

            if data.text then
                m:EmitServer('notepad:update', currentNotepadUid, data.text)
            end

            currentNotepadUid = nil
            cb()
            return
        end

        cb({})
    end)

    Citizen.Await(p)
end

m:OnNet('notepad:use', function(uniqueId)
    local invItemIdx, invItem = inventoryMod.GetInventoryItem('notepad', uniqueId)
    if invItemIdx == -1 then
        return
    end

    inventoryMod.CloseInventory()

    currentNotepadUid = uniqueId

    if emotesMod then
        emotesMod.StartWritingEmote()
    end

    ensureFrame()
    frame:Show()
    frame:Focus(true)
    frame:SendMessage({ action = 'open', text = invItem.extra.t })
end)