--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]
local m = iAm("emotes-gta5")
local CFG = m:CFG()

local dance = Modules.Get("dance-gta5")

local sitprops = Modules.Get("sitprops")

local items = Modules.Get("items")

local weapons = Modules.Get("weapons")

local IMAGE_URL <const> = "https://cdn.slanting.io/global/unityrp/emotes/%s/%s.png?v=5"

function m.GetEmoteImageUrl(emoteType, emote)
    return IMAGE_URL:format(emoteType, m.GetEmoteFileName(emoteType, emote))
end

m.FREE_DANCE_ID = "freedance"
m.FREE_DANCE_IMAGE = IMAGE_URL:format("dances", "dances-anim@amb@nightclub@dancers@crowddance_facedj@hi_intensity-hi_dance_facedj_09_v2_female^1")

local IDLE_CATEGORIES <const> = {
    emotes = true,
    poses = true
}

local function addEmoteEntries(entries, emoteType, emotes)
    for key, value in pairs(emotes) do
        local options = value.options

        entries[#entries + 1] = {
            id = key,
            title = value[3],
            category = emoteType,
            command = key,
            group = options?.group or (emoteType ~= "sharedemotes" and options?.preset) or nil,
            preset = options?.preset and true or nil,
            placeable = options?.placeable or nil,
            idle = IDLE_CATEGORIES[emoteType],
            image = m.GetEmoteImageUrl(emoteType, value)
        }
    end
end

local function addStyleEntries(entries, category, styles)
    for key, value in pairs(styles) do
        entries[#entries + 1] = {
            id = key,
            title = key,
            category = category,
            gaits = value.gaits,
            image = m.GetEmoteImageUrl(category, value)
        }
    end
end

local function addWeaponStyleEntries(entries)
    if not weapons or not weapons.GetWeaponStyleCatalog then
        return
    end

    local styles = weapons.GetWeaponStyleCatalog()

    for i = 1, #styles do
        local style = styles[i]

        entries[#entries + 1] = {
            id = style.id,
            title = style.title,
            category = "weapons",
            group = style.kind,
            slot = style.slot,
            isDefault = style.isDefault,
            price = style.price,
            styleKey = style.price and style.key or nil,
            image = IMAGE_URL:format("weapons", m.GetWeaponStyleFileName(style.id)),
            tipImage = IMAGE_URL:format("weapons", m.GetWeaponStyleTipFileName(style.id))
        }
    end
end

function m.SerializeCatalog()
    local entries = {}

    addEmoteEntries(entries, "dances", CFG.Dances)
    addEmoteEntries(entries, "emotes", CFG.Emotes)
    addEmoteEntries(entries, "propEmotes", CFG.PropEmotes)
    addEmoteEntries(entries, "sharedemotes", CFG.SharedEmotes)
    addEmoteEntries(entries, "poses", CFG.Poses)

    if dance then
        entries[#entries + 1] = {
            id = m.FREE_DANCE_ID,
            title = i18n("emotes_free_dance"),
            category = "dances",
            image = m.FREE_DANCE_IMAGE
        }
    end

    addStyleEntries(entries, "walks", CFG.Walks)
    addStyleEntries(entries, "expressions", CFG.Expressions)
    addWeaponStyleEntries(entries)

    return entries
end

local function parseWeaponStyleId(id)
    return id:match("^(%w+):(.+)$")
end

function m.GetWeaponStyleState()
    local state = {}

    if not weapons or not weapons.GetWeaponStyleChoices then
        return state
    end

    for kind, slots in pairs(weapons.GetWeaponStyleChoices()) do
        state[kind] = {}

        for slot, key in pairs(slots) do
            state[kind][slot] = kind .. ":" .. key
        end
    end

    return state
end

function m.GetUnlockedWeaponStyles()
    if not weapons or not weapons.GetUnlockedWeaponStyleKeys then
        return {}
    end

    return weapons.GetUnlockedWeaponStyleKeys()
end

local function previewWeaponStyle(id)
    local kind, key = parseWeaponStyleId(id)

    if not kind or not weapons or not weapons.PreviewWeaponStyle then
        return
    end

    local isStarted = weapons.PreviewWeaponStyle(kind, key, function()
        m.SendToUi("emotes_setPlaying", nil)
    end, nil, true)

    if isStarted then
        m.SendToUi("emotes_setPlaying", id)
    end
end

local function isFreeDanceBlocked()
    if LocalPlayer.state.dancing then
        return false
    end

    return m.IsEmoteBlocked({}) or sitprops.IsInUse() or items.IsPlayerCuffed()
end

function m.PlayCatalogEntry(category, emoteId)
    if category == "sharedemotes" then
        m.AskForSharedEmote(emoteId)
        return
    end

    if category == "dances" and emoteId == m.FREE_DANCE_ID then
        if isFreeDanceBlocked() then
            GAME.Notification(i18n("emotes_blocked"))
            return
        end

        m.ToggleUI(false)
        dance.ToggleDancing()
        return
    end

    if category == "walks" then
        m.StartWalk(emoteId)
        return
    end

    if category == "weapons" then
        previewWeaponStyle(emoteId)
        return
    end

    m.StartEmoteFromMenu(emoteId, category)

    if category == "expressions" then
        m.RefreshUiState()
    end
end

function m.UiReceivers.emotes_play(data)
    m.PlayCatalogEntry(data.category, data.id)
end

function m.UiReceivers.emotes_weaponStyle(data)
    local kind, key = parseWeaponStyleId(data.id)

    if not kind or not weapons or not weapons.SetWeaponStyleChoice then
        return
    end

    weapons.SetWeaponStyleChoice(kind, data.slot, key)
    m.RefreshUiState()
end

function m.UiRequests.emotes_weaponStyleUnlock(data, respond)
    local _, key = parseWeaponStyleId(tostring(data.id))

    if not key or not weapons or not weapons.BuyWeaponStyle then
        respond({ success = false, error = "failed" })
        return
    end

    weapons.BuyWeaponStyle(key, function(err)
        m.RefreshUiState()

        respond({ success = err == nil, error = err })
    end)
end

function m.UiReceivers.emotes_weaponStyleReset(data)
    if not weapons or not weapons.SetWeaponStyleChoice then
        return
    end

    weapons.SetWeaponStyleChoice(data.kind, data.slot, nil)
    m.RefreshUiState()
end

function m.UiReceivers.emotes_sharedDance(data)
    if CPlayer.GetFlag(E.PlayerFlags.BlockAttachedAnimations) then
        GAME.Notification(i18n("emotes_shared_dance_blocked"))
        return
    end

    local closestPlayer, closestDistance = GAME.GetClosestPlayer()

    if closestDistance == -1 or closestDistance > 3.0 then
        GAME.Notification(i18n("emotes_no_player_nearby"))
        return
    end

    m:EmitServer("sharedEmoteRequest", GetPlayerServerId(closestPlayer), data.id, "Dances")
    GAME.Notification(i18n("emotes_request_sent"))
end
