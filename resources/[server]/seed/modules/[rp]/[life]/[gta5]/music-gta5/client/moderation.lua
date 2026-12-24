--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('music-gta5')

local adminMod = Modules.Get('admin')
local audio = Modules.Get('audio')

local ERROR_MESSAGES <const> = {
    NOT_ALLOWED = "Vous n'avez pas la permission de modérer les musiques.",
    NOT_FOUND = "Cette musique n'existe plus.",
    ALREADY_REVIEWED = 'Cette musique a déjà été traitée.',
    INVALID_TITLE = 'Titre invalide.',
    INVALID_ARTIST = "Nom d'artiste invalide."
}

local pending = {}

local rootMenu, pendingMenu, catalogueMenu, trackMenu

local previewSound = nil
local listenButton = nil

local function notifyError(err)
    GAME.Notification(ERROR_MESSAGES[err] or 'Une erreur est survenue.')
end

local function publisherLine(publisher)
    if publisher.societyName then
        return ('%s (%s)'):format(publisher.name, publisher.societyName)
    end

    return publisher.staff and ('%s (staff)'):format(publisher.name) or publisher.name
end

m:OnNet('music:pending:init', function(tracks)
    pending = tracks
    adminMod.RefreshValidations()
end)

m:OnNet('music:pending:add', function(track)
    pending[#pending + 1] = track
    GAME.Notification('Une nouvelle musique est ~b~en attente~s~ de validation.')
    adminMod.RefreshValidations()
end)

m:OnNet('music:pending:update', function(track)
    local index = Utils.Table.IndexOf(pending, track.id, 'id')

    if index > 0 then
        pending[index] = track
    end

    adminMod.RefreshValidations()
end)

m:OnNet('music:pending:remove', function(trackId)
    local index = Utils.Table.IndexOf(pending, trackId, 'id')

    if index > 0 then
        table.remove(pending, index)
    end

    adminMod.RefreshValidations()
end)

local function stopPreview()
    if previewSound then
        previewSound:Destroy()
    end
end

m:OnStop(stopPreview)

local function togglePreview(track)
    if previewSound then
        return stopPreview()
    end

    local sound = audio.PlaySound(nil, track.url, E.SoundTypes.MUSIC, nil, { volume = 0.6 })
    previewSound = sound
    listenButton:SetText('Arrêter'):SetIcon('square')

    sound:once('destroyed', function()
        previewSound = nil
        listenButton:SetText('Écouter'):SetIcon('play')
    end)
end

local function verdict(event, success, trackId, ask)
    local function send(...)
        m:EmitServerCb('moderation:' .. event, function(err)
            if err then
                notifyError(err)
            else
                GAME.Notification(success)
            end

            if trackMenu:IsVisible() then
                trackMenu:Show(false)
            end
        end, trackId, ...)
    end

    if not ask then
        return send()
    end

    local inputBox = SEED.Classes.InputBox(ask[1], { type = 'text', maxCharacters = 200, placeholder = ask[2] })

    if inputBox then
        inputBox:on('confirmed', function(reason)
            inputBox:Close()
            send(reason)
        end)
    end
end

local function showTrack(menu, track)
    trackMenu.label = track.title
    trackMenu.description = track.artist
    trackMenu:Reset()

    listenButton = trackMenu:AddButton('Écouter'):SetIcon('play')
    listenButton:on('buttonPress', function()
        togglePreview(track)
    end)

    if track.publisher then
        trackMenu:AddButton('Valider'):SetIcon('circle-check'):on('buttonPress', function()
            verdict('approve', 'Musique ~g~validée~s~.', track.id)
        end)

        trackMenu:AddButton('Refuser'):SetIcon('circle-x'):on('buttonPress', function()
            verdict('reject', 'Musique ~r~refusée~s~.', track.id, { 'Raison du refus', 'Visible par le label (facultatif)' })
        end)
    else
        for _, field in ipairs({ { 'title', 'Titre' }, { 'artist', 'Artiste' } }) do
            local name, label = field[1], field[2]
            local input = trackMenu:AddInput(label, track[name], label):SetIcon('pencil'):SetMinLength(1):SetMaxLength(60)

            input:on('inputChange', function(value)
                if value ~= track[name] then
                    m:EmitServerCb('moderation:edit', function(err)
                        if err then
                            notifyError(err)
                            input:SetValue(track[name])
                        else
                            track[name] = value
                            GAME.Notification('Musique ~g~modifiée~s~.')
                        end
                    end, track.id, { [name] = value })
                end
            end)
        end

        trackMenu:AddButton('Retirer du catalogue'):SetIcon('trash-2'):on('buttonPress', function()
            verdict('remove', 'Musique ~r~retirée~s~ du catalogue.', track.id, { 'Raison du retrait', 'Contenu protégé, problème de droits...' })
        end)
    end

    trackMenu:AddSeparator('Détails')

    if track.publisher then
        trackMenu:AddButton('Publié par'):SetIcon('user-round'):SetRightText(publisherLine(track.publisher))
        trackMenu:AddButton('Coût'):SetIcon('coins'):SetRightText(
            track.cost > 0 and SEED.LocalizeCurrency(track.cost, 'cash', true) or 'Gratuit'
        )
    end

    trackMenu:AddButton('Lien audio'):SetIcon('link'):SetDescription(track.url)

    if track.cover then
        trackMenu:AddButton('Pochette'):SetIcon('image'):SetDescription(track.cover)
    end

    menu:SwitchTo(trackMenu)
end

local function renderTracks(menu, tracks, emptyLabel)
    menu:Reset()

    if #tracks == 0 then
        menu:AddButton(emptyLabel):SetIcon('library')
    end

    for _, track in ipairs(tracks) do
        menu:AddButton(track.title):SetIcon('music'):SetRightText(track.artist):SetInfoPanel({
            image = track.cover,
            title = track.title,
            subtitle = track.artist,
            description = track.publisher and ('Publié par ~b~%s~s~'):format(publisherLine(track.publisher)) or nil
        }):on('buttonPress', function()
            showTrack(menu, track)
        end)
    end

    menu:Refresh()
end

adminMod:OnStarted(function()
    rootMenu = SEED.Classes.xMenu('admin_music_menu', 'Musiques', 'Modération du catalogue musical')
    rootMenu:on('open', function()
        rootMenu:Reset()

        rootMenu:AddButton('En attente'):SetIcon('clock'):SetRightText(#pending > 0 and tostring(#pending) or '➤'):on('buttonPress', function()
            rootMenu:SwitchTo(pendingMenu)
        end)

        rootMenu:AddButton('Catalogue publié'):SetIcon('library'):SetRightText('➤'):on('buttonPress', function()
            rootMenu:SwitchTo(catalogueMenu)
        end)

        rootMenu:Refresh()
    end)

    pendingMenu = SEED.Classes.xMenu('admin_music_pending_menu', 'Musiques en attente', 'Écoutez puis validez ou refusez')
    pendingMenu:SetSearchable(true, 'Rechercher une musique')
    pendingMenu:on('open', function()
        renderTracks(pendingMenu, pending, 'Aucune musique en attente')
    end)

    catalogueMenu = SEED.Classes.xMenu('admin_music_catalogue_menu', 'Catalogue publié', 'Musiques visibles par les joueurs')
    catalogueMenu:SetSearchable(true, 'Rechercher une musique')
    catalogueMenu:on('open', function()
        renderTracks(catalogueMenu, m.GetCatalogue(), 'Aucune musique publiée')
    end)

    trackMenu = SEED.Classes.xMenu('admin_music_track_menu', 'Musique', 'Actions disponibles')
    trackMenu:on('close', stopPreview)

    adminMod.RegisterValidationCategory({
        id = 'musics',
        label = 'Musiques',
        icon = 'music',
        permission = 'validate_music',
        getCount = function()
            return #pending
        end,
        open = function(parentMenu)
            parentMenu:SwitchTo(rootMenu)
        end
    })
end)
