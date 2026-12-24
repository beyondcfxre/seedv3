--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('music-gta5')

local catalogue = {}

function m.GetCatalogue()
    return catalogue
end

function m.GetTrack(id)
    for i = 1, #catalogue do
        if catalogue[i].id == id then
            return catalogue[i], i
        end
    end
end

m:OnNet('music:catalogue:init', function(tracks)
    catalogue = tracks
    m:Emit('catalogueChanged')
end)

local function upsertTrack(track)
    local _, index = m.GetTrack(track.id)

    if index then
        catalogue[index] = track
    else
        table.insert(catalogue, 1, track)
    end

    m:Emit('catalogueChanged')
end

m:OnNet('music:catalogue:add', upsertTrack)
m:OnNet('music:catalogue:update', upsertTrack)

m:OnNet('music:catalogue:remove', function(id)
    local _, index = m.GetTrack(id)

    if index then
        table.remove(catalogue, index)
        m:Emit('catalogueChanged')
    end
end)

local browseMenu = nil
local browsing = nil

m:OnStart(function()
    browseMenu = SEED.Classes.xMenu('music_browse_menu', i18n('music_browse_title'), i18n('music_browse_description'), true, false)
    browseMenu:SetSearchable(true, i18n('music_search_placeholder'))

    browseMenu:on('close', function(_, goingToMenu)
        local browse = browsing
        browsing = nil

        if browse and not browse.picked and browse.onClose then
            browse.onClose(goingToMenu)
        end
    end)
end)

function m.Browse(opts)
    if browsing then
        return false
    end

    if #catalogue == 0 then
        GAME.Notification(i18n('music_catalogue_empty'))
        return false
    end

    local browse = { onPick = opts.onPick, onClose = opts.onClose }
    browsing = browse

    browseMenu.label = opts.title or i18n('music_browse_title')
    browseMenu:SetDisablePlayerControls(opts.parentMenu ~= nil and opts.parentMenu:GetDisablePlayerControls() or false)
    browseMenu:Reset()

    for i = 1, #catalogue do
        local track = catalogue[i]

        browseMenu:AddButton(track.title):SetIcon('music')
            :SetRightText(track.artist)
            :SetInfoPanel({ image = track.cover, title = track.title, subtitle = track.artist })
            :on('buttonPress', function()
                browse.picked = true
                browse.onPick(track)
                browseMenu:Show(false)
            end)
    end

    local opened
    if opts.parentMenu then
        opened = opts.parentMenu:SwitchTo(browseMenu)
    else
        browseMenu.previousMenu = nil
        opened = browseMenu:Show(true)
    end
    if opened == false then
        browsing = nil
        return false
    end

    return true
end

local providers = {}

function m.RegisterCastTarget(kind, provider)
    for i = 1, #providers do
        if providers[i].kind == kind then
            providers[i].provider = provider
            return
        end
    end

    providers[#providers + 1] = { kind = kind, provider = provider }
end

function m.GetCastTargets()
    local targets = {}

    for i = 1, #providers do
        local kind, provider = providers[i].kind, providers[i].provider
        local ok, list = pcall(provider.list)

        if ok then
            for _, target in ipairs(list or {}) do
                targets[#targets + 1] = {
                    kind = kind,
                    kindLabel = provider.label,
                    icon = provider.icon,
                    id = target.id,
                    label = target.label,
                    subtitle = target.subtitle
                }
            end
        else
            IO.Warn(('music-gta5 / the cast targets of %s could not be listed: %s'):format(kind, tostring(list)))
        end
    end

    return targets
end

function m.Cast(kind, targetId, trackId, cb, offset)
    local track = m.GetTrack(trackId)

    if not track then
        return false
    end

    for i = 1, #providers do
        if providers[i].kind == kind then
            providers[i].provider.play(targetId, track, cb, offset)
            return true
        end
    end

    return false
end

function m.StopCast(kind, targetId)
    for i = 1, #providers do
        local provider = providers[i].provider

        if providers[i].kind == kind then
            if not provider.stop then
                return false
            end

            provider.stop(targetId)
            return true
        end
    end

    return false
end

function m.IsCastTargetInRange(kind, targetId)
    for i = 1, #providers do
        local provider = providers[i].provider

        if providers[i].kind == kind then
            if not provider.inRange then
                return true
            end

            local ok, inRange = pcall(provider.inRange, targetId)
            return not ok or inRange == true
        end
    end

    return true
end
