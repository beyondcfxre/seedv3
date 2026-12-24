--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local rageMenu = Modules.Get('rage-menu')

local freeCam = nil

local isNewPreset = false
local isPresetAction = false
local presetConfigMenu, particlesMenu = nil, nil
local isInSearch = false
local stopGizmo = nil
local currentPreset = nil
local currentParticleCoords = nil

local currentParticle = nil
local currentColor = {255, 255, 255}
local currentScale = 1.0
local isParticleThreadActive = false

local KVP_PRESETS_KEY <const> = 'particles_presets'
local KVP_BOOKMARKS_KEY <const> = 'particles_bookmarks'
local bookmarks = nil
local booksmarksNames = {}

local stopGizmoRot = nil
local particleObject = nil

local presets = {
    {
        id = "67b0d6b3aef9da2848f2cce1",
        name = 'Feu de camp',
        radius = 5,
        particles = {
            {
                name = 'bul_wood_splinter',
                assetName = 'core',
                offset = vec3(0, 0, 0),
                scale = 1.0,
                rotation = vec3(0, 0, 0),
                color = {255, 255, 255}
            }
        }
    }
}

local function addToBookmarkNames(particle)
    if not booksmarksNames[particle.assetName] then
        booksmarksNames[particle.assetName] = {}
    end

    booksmarksNames[particle.assetName][particle.name] = particle
end

local function ensureInitBookmarks()
    local bookmarksSaved = GetResourceKvpString(KVP_BOOKMARKS_KEY)
    if not bookmarksSaved or bookmarksSaved == '' then
        bookmarks = {}
        return
    end

    bookmarks = json.decode(bookmarksSaved)
    for i = 1, #bookmarks do
        local bookmark = bookmarks[i]
        addToBookmarkNames(bookmark)
    end
end

local function saveBookmarks()
    SetResourceKvp(KVP_BOOKMARKS_KEY, json.encode(bookmarks))
end

local function addToBookmark(particle)
    bookmarks[#bookmarks + 1] = particle
    addToBookmarkNames(particle)
    saveBookmarks()
end

local function getBookmarkName(particle)
    local bookmarkDict = booksmarksNames[particle.assetName]
    if not bookmarkDict then
        return nil
    end

    return bookmarkDict[particle.name]
end

local function getBookmark(particleName)
    for i = 1, #bookmarks do
        if bookmarks[i].name == particleName then
            return bookmarks[i]
        end
    end

    return nil
end

local function removeFromBookmark(particle)
    for i = 1, #bookmarks do
        if bookmarks[i].name == particle.name then
            booksmarksNames[particle.assetName][particle.name] = nil
            table.remove(bookmarks, i)
            break
        end
    end

    saveBookmarks()
end

local function ensureInitPresets()
    local presetsSaved = GetResourceKvpString(KVP_PRESETS_KEY)
    if not presetsSaved or presetsSaved == '' then
        presets = {}
        return
    end

    presets = json.decode(presetsSaved)
end

local function savePresets()
    SetResourceKvp(KVP_PRESETS_KEY, json.encode(presets))
end

local function addPreset(preset)
    preset.id = Utils.String.GetRandom(24)
    presets[#presets + 1] = preset
    savePresets()
end

local function removePreset(presetId)
    for i = 1, #presets do
        if presets[i].id == presetId then
            table.remove(presets, i)
            break
        end
    end

    savePresets()
end

local function savePreset(preset)
    if
    not preset.name or
            preset.name == '' or
            not preset.radius or
            not preset.particles or
            not next(preset.particles)
    then
        GAME.Notification(i18n("admin_fill_all_fields"))
        return
    end

    for i = 1, #preset.particles do
        local particle = preset.particles[i]
        if not particle.name or not particle.assetName or not particle.offset then
            GAME.Notification(i18n("admin_particle_misconfigured", particle.name))
            return
        end
    end

    if not preset.id then
        addPreset(preset)
    else
        savePresets()
    end
end

local function searchParticle(search)
    local particles = {}

    search = search:lower()

    local particlesData = m.GetParticles()

    for assetName, particleList in pairs(particlesData) do
        for i = 1, #particleList do
            local particle = particleList[i]

            if string.find(particle:lower(), search) then
                particles[#particles + 1] = {
                    name = particle,
                    assetName = assetName,
                }
            end
        end
    end

    return particles
end

local function normalizeOffsetFromHeading(offset, heading)
    local rad = math.rad(heading)
    local normalizedX = offset.x * math.cos(rad) - offset.y * math.sin(rad)
    local normalizedY = offset.x * math.sin(rad) + offset.y * math.cos(rad)
    return vec3(normalizedX, normalizedY, offset.z)
end

local function startParticleFxNonLoopedAtCoords(effectName, coords, rot, scale, xAxis, yAxis, zAxis)
    return StartParticleFxNonLoopedAtCoord(effectName, coords.x, coords.y, coords.z, rot.x, rot.y, rot.z, scale, xAxis, yAxis, zAxis, 0)
end

local function showParticle(particle, coords, heading, isPlaying)
    local assetName = particle.assetName
    local effectName = particle.name

    local particleCoords, rot, color, scale = nil, nil, nil
    if currentPreset or isPlaying then
        local particleOffset = particle.offset or vec3(0.0, 0.0, 0.0)
        coords = coords or CPlayer().Coords
        heading = heading or GetEntityHeading(CPlayer().Ped)

        local normalizedOffset = normalizeOffsetFromHeading(particleOffset, heading)
        particleCoords = coords + normalizedOffset

        color = particle.color or {255, 255, 255}
        scale = particle.scale or 1.0
    else
        local forwardVector = m.noclipFreecam:IsActive() and m.noclipFreecam:GetForwardVector() or GetEntityForwardVector(CPlayer().Ped)
        particleCoords = coords or CPlayer().Coords + forwardVector * 1.0
        color = currentColor
        scale = currentScale
    end

    rot = particle.rotation or vec3(0.0, 0.0, 0.0)

    GAME.RequestNamedPtfxAsset(assetName)
    UseParticleFxAsset(assetName)
    SetParticleFxNonLoopedColour(color[1] / 255.0, color[2] / 255.0, color[3] / 255.0, false)
    startParticleFxNonLoopedAtCoords(effectName, particleCoords, rot, scale, false, false, false)
    RemoveNamedPtfxAsset(assetName)
end

local function playParticles(particles, coords, heading)
    for i = 1, #particles do
        local particle = particles[i]

        showParticle(particle, coords, heading)
    end

    Wait(0)
end

local function initParticlePlacementThread(particle, isEdit)
    local playerPed = CPlayer().Ped
    local playerCoords = CPlayer().Coords
    local playerHeading = GetEntityHeading(playerPed)

    local startOffset = nil
    if particle.offset then
        startOffset =  normalizeOffsetFromHeading(particle.offset, playerHeading)
    else
        startOffset = GetEntityForwardVector(playerPed) * 0.5
    end

    local startCoords = playerCoords + startOffset
    local particlePlacedObject = GAME.SpawnObject('ba_prop_battle_champ_closed', startCoords)
    FreezeEntityPosition(particlePlacedObject, true)

    currentParticleCoords = startCoords

    stopGizmo = GAME.StartGizmo(particlePlacedObject, function(rt, fw, up, at)
        SetEntityCoordsNoOffset(particlePlacedObject, at.x, at.y, at.z)
        currentParticleCoords = GetEntityCoords(particlePlacedObject)
    end)

    freeCam:SetActive(true)

    local particlesKey = m.ParticlesKey
    freeCam:on('tick', function()
        if IsDisabledControlJustReleased(0, particlesKey.Cancel) then
            if currentPreset then
                isPresetAction = false
            end

            particle.offset = startOffset

            stopGizmo()

            freeCam:SetActive(false)
            isPresetAction = false
        end

        if IsDisabledControlJustReleased(0, particlesKey.Play) then
            local offset = currentParticleCoords - playerCoords
            particle.offset = normalizeOffsetFromHeading(offset, - playerHeading)

            showParticle(particle)
        end

        if IsDisabledControlJustReleased(0, particlesKey.Save) then
            if not isEdit then
                currentPreset.particles[#currentPreset.particles + 1] = particle
            end

            if currentPreset then
                isPresetAction = false
            end

            local currentOffset = currentParticleCoords - playerCoords
            particle.offset = normalizeOffsetFromHeading(currentOffset, - playerHeading)

            stopGizmo()
            freeCam:SetActive(false)
        end
    end)

    freeCam:on('exit', function()
        stopGizmo = nil
        GAME.DeleteEntity(particlePlacedObject)
        presetConfigMenu:Show(true)

        freeCam:removeAllListeners()
    end)
end

local PARTICLE_INFOS_COLOR <const> = { 255, 255, 255, 255 }

local function displayParticleInfos(particle)
    local screenRes = GAME.GetScreenResolution()
    GAME.DrawText(i18n("admin_particle_effect_info", particle.assetName, particle.name), vec2(0.5, 80 / screenRes.y), 0.5, 0, PARTICLE_INFOS_COLOR, false)
        GAME.DrawText(i18n("admin_particle_scale_info", currentScale), vec2(0.5, 140 / screenRes.y), 0.5, 0, PARTICLE_INFOS_COLOR, false)
end

local function deleteGizmoRot()
    stopGizmoRot()
    stopGizmoRot = nil
    GAME.DeleteEntity(particleObject)
    particleObject = nil
end

local function initConfigParticleThread(isBookmark)
    if isParticleThreadActive then
        return
    end

    isParticleThreadActive = true

    local particlesKey = m.ParticlesKey

    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()
    instructionalButtonsMgr:Add(i18n("play"), particlesKey.Play)
    instructionalButtonsMgr:Add(i18n("test"), particlesKey.Test)
    instructionalButtonsMgr:Add(i18n("enlarge"), particlesKey.Increase)
    instructionalButtonsMgr:Add(i18n("shrink"), particlesKey.Decrease)
    instructionalButtonsMgr:Add(i18n("admin_change_rotation"), particlesKey.Rotation)
    instructionalButtonsMgr:Add(i18n("favorites"), particlesKey.Bookmark)
    instructionalButtonsMgr:Add(i18n("admin_change_color"), particlesKey.ChangeColor)

    instructionalButtonsMgr:Visible(true)
    instructionalButtonsMgr:Refresh()

    m:Thread(function()
        while isParticleThreadActive do
            instructionalButtonsMgr:Draw()
            displayParticleInfos(currentParticle)

            if IsControlJustReleased(0, particlesKey.Play) or IsDisabledControlJustReleased(0, particlesKey.Play) then
                currentParticle.scale = currentScale
                currentParticle.color = currentColor
                m:EmitServer('tryPlayParticle', currentParticle)
            end

            if IsControlJustReleased(0, particlesKey.Test) or IsDisabledControlJustReleased(0, particlesKey.Test) then
                showParticle(currentParticle)
            end

            if IsControlJustReleased(0, particlesKey.Increase) or IsDisabledControlJustReleased(0, particlesKey.Increase) then
                currentScale += 0.1
                if currentScale > 5.0 then
                    currentScale = 5.0
                end

                showParticle(currentParticle)
            end

            if IsControlJustReleased(0, particlesKey.Decrease) or IsDisabledControlJustReleased(0, particlesKey.Decrease) then
                currentScale -= 0.1
                if currentScale < 0.1 then
                    currentScale = 0.1
                end

                showParticle(currentParticle)
            end

            if IsControlJustReleased(0, particlesKey.Rotation) or IsDisabledControlJustReleased(0, particlesKey.Rotation) then
                if stopGizmoRot then
                    deleteGizmoRot()
                else
                    local forwardVector = m.noclipFreecam:IsActive() and getForwardVectorFromRotation(m.noclipFreecam:GetRotation()) or GetEntityForwardVector(CPlayer().Ped)
                    local startCoords = CPlayer().Coords + forwardVector * 1.0
                    particleObject = GAME.SpawnObject('ba_prop_battle_champ_closed', startCoords)
                    SetEntityAlpha(particleObject, 0, false)
                    FreezeEntityPosition(particleObject, true)

                    stopGizmoRot = GAME.StartGizmo(particleObject, function(rt, fw, up, at)
                        currentParticle.rotation = at
                        showParticle(currentParticle)
                    end)
                end
            end

            if IsControlJustReleased(0, particlesKey.ChangeColor) or IsDisabledControlJustReleased(0, particlesKey.ChangeColor) then
                local inputBox = SEED.Classes.InputBox(i18n("admin_color_prompt"), { type = 'text' })

                inputBox:on('confirmed', function(result)
                    inputBox:Close()
                    if not result or result == '' then
                        return
                    end

                    local colour = Utils.String.Split(result, ',')
                    if #colour ~= 3 then
                        return
                    end

                    currentColor = { tonumber(colour[1]), tonumber(colour[2]), tonumber(colour[3]) }

                    showParticle(currentParticle)
                end)
            end

            if IsControlJustReleased(0, particlesKey.Bookmark) or IsDisabledControlJustReleased(0, particlesKey.Bookmark) then
                if getBookmark(currentParticle.name) then
                    removeFromBookmark(currentParticle)

                    local item = particlesMenu:GetHoveredItem()
                    item.icon = nil
                    particlesMenu:Refresh()

                    GAME.Notification(i18n("admin_removed_from_favorites"))
                else
                    addToBookmark(currentParticle)

                    local item = particlesMenu:GetHoveredItem()
                    item.icon = 'star'
                    particlesMenu:Refresh()

                    GAME.Notification(i18n("admin_added_to_favorites"))
                end
            end

            Wait(0)
        end

        instructionalButtonsMgr:Destroy()
    end)
end

local function addParticleButton(menu, particle, isBookmark)
    if not isBookmark and getBookmarkName(particle) then
        return
    end

    local particleButton = menu:AddButton(particle.name)
    particleButton:SetDescription(i18n("admin_particle_hover_desc"))

    if isBookmark then
        particleButton:SetIcon('star')
    end

    particleButton:on('buttonPress', function()
        if not currentPreset then
            return
        end

        menu:Show(false, true)
        initParticlePlacementThread(particle)
    end)

    particleButton:on('hovered', function()
        if currentPreset then
            showParticle(particle)
        else
            currentParticle = particle
            initConfigParticleThread(isBookmark)
            showParticle(particle)
        end
    end)

    menu:on('close', function()
        if stopGizmoRot then
            deleteGizmoRot()
        end
    end)
end

function m.OpenParticlePresetsMenu(menu)
    isNewPreset = false

    if not presetConfigMenu then
        presetConfigMenu = SEED.Classes.xMenu('particles_preset_config_menu', i18n("admin_preset_config"), i18n("admin_preset_config"))
        presetConfigMenu:on('beforeOpening', function()
            m.OpenPresetMenu(currentPreset, isNewPreset)
        end)

        particlesMenu = SEED.Classes.xMenu('particles_menu', i18n("admin_add_particle"), i18n("admin_add_particle"))
        particlesMenu:on('beforeOpening', function()
            isPresetAction = true
            isInSearch = false
            m.OpenParticlesMenu()
        end)

        presetConfigMenu:on('close', function()
            if not isPresetAction then
                currentPreset = nil
            end
        end)

        particlesMenu:on('close', function()
            if currentParticle then
                currentParticle = nil
                isParticleThreadActive = false
            end
        end)

        freeCam = SEED.Classes.FreeCamera()

        freeCam:SetSpeed(0.08)
        freeCam:SetSpeedSettings(0.04, 0.2, 0.005)

        local particleKeys = m.ParticlesKey
        freeCam:EnableControl(0, particleKeys.Cancel, i18n("cancel"))
        freeCam:EnableControl(0, particleKeys.Play, i18n("play"))
        freeCam:EnableControl(0, particleKeys.Save, i18n("save"))
    end

    menu:Reset()

    menu:AddButton(i18n("admin_play_particle")):SetIcon('sparkles'):on('buttonPress', function()
        menu:SwitchTo(particlesMenu)
    end)

    menu:AddButton(i18n("admin_create_preset")):SetIcon('plus'):on('buttonPress', function()
        isNewPreset = true
        menu:SwitchTo(presetConfigMenu)
        isNewPreset = false
    end)

    menu:AddSeparator(i18n("presets"))

    for i = 1, #presets do
        local preset = presets[i]

        menu:AddButton(preset.name):SetIcon('bookmark'):on('buttonPress', function()
            currentPreset = preset

            menu:SwitchTo(presetConfigMenu)
        end)
    end

    menu:Refresh()
end

function m.OpenPresetMenu(preset, isNew)
    if isNew then
        preset = {
            name = '',
            radius = 5,
            particles = {}
        }

        currentPreset = preset
    end

    local particlesPreset = preset.particles

    presetConfigMenu:Reset()

    presetConfigMenu:AddButton(i18n("test")):SetIcon('flask-conical'):on('buttonPress', function()
        playParticles(particlesPreset)
    end)

    presetConfigMenu:AddButton(i18n("play")):SetIcon('play'):on('buttonPress', function()
        if not preset.id then
            GAME.Notification(i18n("admin_preset_play_unsaved"))
            return
        end

        m:EmitServer('tryPlayPreset', preset)
    end)

    local suppressPresetButton = presetConfigMenu:AddButton(i18nU("delete")):SetIcon('trash-2')
    suppressPresetButton:on('buttonPress', function()
        if not CPlayer.HasPermission('delete_particles_presets') then
            GAME.Notification(i18n("admin_preset_delete_no_perm"))
            return
        end

        if not preset.id then
            GAME.Notification(i18n("admin_preset_delete_unsaved"))
            return
        end

        local inputBox = SEED.Classes.InputBox(i18n("admin_preset_delete_confirm"), { placeholder = i18n("yes") })
        inputBox:on('confirmed', function(result)
            inputBox:Close()

            if result:lower() == i18n("yes") then
               removePreset(preset.id)
                presetConfigMenu:Show(false)
            end
        end)
    end)

    local nameInput = presetConfigMenu:AddInput(i18n("layouts.words.name"), preset.name, i18n("preset_name")):SetIcon('type'):SetMinLength(3)
    nameInput:on('inputChange', function(value)
        preset.name = value
    end)

    local radiusInput = presetConfigMenu:AddInput(i18n("admin_zone_size"), tostring(preset.radius), i18n("radius")):SetIcon('radius')
    radiusInput:on('inputChange', function(value)
        local radius = tonumber(value)

        if not radius then
            radiusInput:SetValue(tostring(preset.radius))
            return
        end

        preset.radius = radius
    end)

    presetConfigMenu:AddButton(i18n("save")):SetIcon('save'):on('buttonPress', function()
        savePreset(preset)
        GAME.Notification(i18n("admin_preset_saved"))
    end)

    presetConfigMenu:AddButton(i18n("admin_add_particle")):SetIcon('plus'):SetRightText("➤"):on('buttonPress', function()
        isPresetAction = true
        presetConfigMenu:SwitchTo(particlesMenu)
        isPresetAction = false
    end)

    presetConfigMenu:AddSeparator(i18n("particles"))

    for i = 1, #particlesPreset do
        local particle = particlesPreset[i]
        local particleButtonIndex = m.particleOptions.EDIT

        local particleButton = presetConfigMenu:AddList(particle.name, { i18n("edit"), i18nU("delete")}):SetIcon('sparkle')
        particleButton:on('listChange', function(listIndex)
            particleButtonIndex = listIndex
        end)

        particleButton:on('buttonPress', function()
            if particleButtonIndex == m.particleOptions.EDIT then
                if currentPreset then
                    isPresetAction = true
                end

                presetConfigMenu:Show(false, true)
                initParticlePlacementThread(particle, true)
                isPresetAction = false
            else
                table.remove(particlesPreset, i)
                m.OpenPresetMenu(currentPreset)
            end
        end)
    end
end

function m.OpenParticlesMenu(particlesSearched, selectedAssetName, previousParams, isBookmark)
    local menu = particlesMenu

    if previousParams then
        local oldPreviousMenu = particlesMenu.previousMenu
        menu.previousMenu = nil

        local onParticleMenuClose = nil

        onParticleMenuClose = function()
            m.OpenParticlesMenu(previousParams.particlesSearched, previousParams.selectedAssetName, nil, previousParams.isBookmark)
            menu:removeListener('close', onParticleMenuClose)
            menu.previousMenu = oldPreviousMenu
            menu:Show(true)
        end

        menu:on('close', onParticleMenuClose)
    end

    menu:Reset()

    local searchInput = menu:AddInput(i18n("search"), nil, i18n("admin_particle_name")):SetMinLength(3)
    searchInput:SetIcon('search')
    searchInput:on('inputChange', function(value)
        searchInput:SetValue(nil)

        isInSearch = true
        m.OpenParticlesMenu(searchParticle(value))
    end)

    local writtenDictionnary = nil

    local dictionnaryInput = menu:AddInput(i18n("dictionary"), nil, 'core'):SetMinLength(3)
    dictionnaryInput:SetIcon('keyboard')
    dictionnaryInput:on('inputChange', function(value)
        GAME.RequestNamedPtfxAsset(value)
        if not HasNamedPtfxAssetLoaded(value) then
            GAME.Notification(i18n("admin_dictionary_not_found"))
            dictionnaryInput:SetValue(writtenDictionnary)
            return
        end

        writtenDictionnary = value
    end)

    local particleNameInput = menu:AddInput(i18n("admin_write_particle"), nil, 'bul_wood_splinter'):SetMinLength(3)
    particleNameInput:SetIcon('keyboard')
    particleNameInput:on('inputChange', function(value)
        if not writtenDictionnary then
            GAME.Notification(i18n("admin_dictionary_first"))
            particleNameInput:SetValue(nil)
            return
        end

        UseParticleFxAsset(writtenDictionnary)
        local playerCoords = CPlayer().Coords
        local particleHandle = GAME.StartParticleFx(writtenDictionnary, value, true, playerCoords, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0), 1.0, nil)
        if particleHandle == 0 then
            GAME.Notification(i18n("admin_no_particle_found"))
            particleNameInput:SetValue(nil)
            return
        end

        currentParticle = { name = value, assetName = writtenDictionnary }
        initConfigParticleThread(isBookmark)
    end)

    if isInSearch then
        menu:AddButton(i18n("reset")):on('buttonPress', function()
            isInSearch = false
            m.OpenParticlesMenu()
        end)
    else
        menu:AddButton(i18n("favorites")):SetIcon('star'):SetRightText("➤"):on('buttonPress', function()
            previousParams = {
                particlesSearched = particlesSearched,
                selectedAssetName = selectedAssetName,
                isBookmark = isBookmark
            }

            m.OpenParticlesMenu(bookmarks, nil, previousParams, true)
        end)
    end

    if particlesSearched then
        if selectedAssetName and booksmarksNames[selectedAssetName] then
            for _, particle in pairs(booksmarksNames[selectedAssetName]) do
                addParticleButton(menu, particle, true)
            end
        end

        for i = 1, #particlesSearched do
            local particle = nil

            if selectedAssetName then
                particle = {
                    name = particlesSearched[i],
                    assetName = selectedAssetName
                }
            else
                particle = particlesSearched[i]
            end

            addParticleButton(menu, particle, isBookmark)
        end
    else
        local orderedParticlesDicts = m.GetParticlesDictOrdered()
        for i = 1, #orderedParticlesDicts do
            local assetName = orderedParticlesDicts[i]
            menu:AddButton(assetName):SetIcon('sparkles'):on('buttonPress', function()
                isInSearch = true
                previousParams = {
                    particlesSearched = particlesSearched,
                    selectedAssetName = assetName,
                    isBookmark = isBookmark
                }

                local particlesData = m.GetParticles()
                m.OpenParticlesMenu(particlesData[assetName], assetName, previousParams, false)
            end)
        end
    end

    menu:Refresh()
end

function m.PreviewParticle(assetName, effectName, coords)
    showParticle({ assetName = assetName, name = effectName }, coords)
end

m:OnNet('playPreset', function(particles, coords, heading)
    playParticles(particles, coords, heading)
end)

m:OnNet('playParticle', function(particle, coords)
    showParticle(particle, coords, nil, true)
end)

m:OnStart(function()
    ensureInitBookmarks()
    ensureInitPresets()
end)