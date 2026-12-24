--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm("emotes-gta5")

local ui = Modules.Get("ui")

local WHEEL_KVP_KEY <const> = "binded_anims"
local WHEEL_PAGES <const> = 4
local WHEEL_SLOTS_PER_PAGE <const> = 6
local WHEEL_SLOTS_COUNT <const> = WHEEL_PAGES * WHEEL_SLOTS_PER_PAGE

function m.GetWheelEmotes()
    return m.GetCharacterKvpTable(WHEEL_KVP_KEY)
end

local function serializeSlot(slot, emoteId)
    if emoteId == m.FREE_DANCE_ID then
        return {
            id = slot,
            label = i18n("emotes_free_dance"),
            image = m.FREE_DANCE_IMAGE
        }
    end

    local emote, emoteType = m.GetEmote(emoteId)

    if emote then
        return {
            id = slot,
            label = emote[3],
            image = m.GetEmoteImageUrl(emoteType, emote)
        }
    end

    return {
        id = slot,
        label = i18n("emotes_radial_empty"),
        empty = true
    }
end

local function serializeRadialPages()
    local slots = m.GetCharacterKvpTable(WHEEL_KVP_KEY)
    local pages = {}

    for slot = 0, WHEEL_SLOTS_COUNT - 1 do
        local page = slot // WHEEL_SLOTS_PER_PAGE + 1

        pages[page] = pages[page] or {}
        pages[page][#pages[page] + 1] = serializeSlot(slot, slots[tostring(slot)])
    end

    return pages
end

local function getSlotEmote(slot)
    return m.GetCharacterKvpTable(WHEEL_KVP_KEY)[tostring(slot)]
end

local function playWheelEmote(emoteId)
    if emoteId == m.FREE_DANCE_ID then
        m.PlayCatalogEntry("dances", emoteId)
        return
    end

    local _, emoteType = m.GetEmote(emoteId)

    if not emoteType then
        return
    end

    m.PlayCatalogEntry(emoteType, emoteId)
end

local isWheelOpen = false

local function useWheelSlot(slot)
    isWheelOpen = false

    local emoteId = getSlotEmote(slot)

    if not emoteId then
        m.ToggleUI(true)
        return
    end

    playWheelEmote(emoteId)
end

function m.IsWheelOpened()
    return isWheelOpen
end

function m.ToggleWheel(toggled)
    if isWheelOpen == toggled then
        return
    end

    if not toggled then
        isWheelOpen = false

        ui.CloseRadial()
        return
    end

    if m.isMenuOpen or (ui.vueUi and ui.vueUi.hasCursor) then
        return
    end

    local settings = {
        pages = serializeRadialPages(),
        keepAddonControl = "cancel_emote",
        rightClick = false,
        onClosed = function()
            isWheelOpen = false
        end
    }

    isWheelOpen = ui.OpenRadial(nil, useWheelSlot, settings)
end

function m.UiReceivers.emotes_wheelSet(data)
    local slots = m.GetCharacterKvpTable(WHEEL_KVP_KEY)

    slots[tostring(data.slot)] = data.id or nil

    m.SetCharacterKvpTable(WHEEL_KVP_KEY, slots)
    m.RefreshUiState()
end

function m.UiReceivers.emotes_wheelMove(data)
    if data.from == data.to then
        return
    end

    local slots = m.GetCharacterKvpTable(WHEEL_KVP_KEY)
    local from, to = tostring(data.from), tostring(data.to)

    slots[from], slots[to] = slots[to], slots[from]

    m.SetCharacterKvpTable(WHEEL_KVP_KEY, slots)
    m.RefreshUiState()
end

function m.UiReceivers.emotes_wheelPlay(data)
    local emoteId = getSlotEmote(data.slot)

    if emoteId then
        playWheelEmote(emoteId)
    end
end
