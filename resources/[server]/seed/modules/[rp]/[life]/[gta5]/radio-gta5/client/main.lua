--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('radio-gta5')

local voice = Modules.Get('voice')

local inventoryMod = Modules.Get('inventory')

local items = Modules.Get('items')

local jobsbuilder = Modules.Get('jobsbuilder')

local ui = Modules.Get('ui')

m.radioFavoritesKvp = 'radio_favorites'

m.allRadioPrivateFrequencies = GlobalState.RadioPrivateFrequencies

local radioPrivateFrequencies = {}

local currentRadioInvItem = nil

local function canPlayerChangeEncryptionFor(freqStr)
    local privateFreq = radioPrivateFrequencies[freqStr]
    if not privateFreq then
        return false
    end

    local societies = CPlayer.GetCharacterSocieties()
    local policeSchema = jobsbuilder.SchemaManager:Get("police")
    local ambulanceSchema = jobsbuilder.SchemaManager:Get("ambulance")
    for i = 1, #societies do
        local society = societies[i]
        if privateFreq.restrictList[society.id] then
            if policeSchema:IsJobActive(society) and jobsbuilder.HasPermission(society, E.SGPG.POLICE.CHANGE_RADIO_ENCRYPTION, "POLICE") then
                return true
            end

            if ambulanceSchema:IsJobActive(society) and jobsbuilder.HasPermission(society, E.SGPG.AMBULANCE.CHANGE_RADIO_ENCRYPTION, "AMBULANCE") then
                return true
            end
        end
    end

    return false
end

local function setCurrentRadioInvItem(radioInvItem)
    local oldCurrentRadioInvItem = currentRadioInvItem

    if not radioInvItem then
        currentRadioInvItem = nil

        if oldCurrentRadioInvItem and oldCurrentRadioInvItem.extra.freq then
            voice.SetRadioChannel(0)
            ui.SendHud({ action = 'radio_leaveFrequency' })
        end

        return
    end

    currentRadioInvItem = radioInvItem

    local freq = radioInvItem.extra.freq
    if freq then
        local normalizedFreq = m.FrequencyToString(freq)
        local privateFrequency = m.allRadioPrivateFrequencies[normalizedFreq]
        if radioInvItem.extra.encryption and (not privateFrequency or privateFrequency.encryption ~= radioInvItem.extra.encryption) then
            GAME.Notification(i18n("radio_encryption_changed"))

            voice.SetRadioChannel(0)
            ui.SendHud({ action = 'radio_leaveFrequency' })

            return
        end

        voice.SetRadioChannel(freq)

        local freqStr = m.FrequencyToString(freq)
        local canChangeEncryption = canPlayerChangeEncryptionFor(freqStr)
        ui.SendHud({ action = 'radio_joinFrequency', frequency = freqStr, canChangeEncryption = canChangeEncryption })
    else
        if oldCurrentRadioInvItem and oldCurrentRadioInvItem.extra.freq then
            voice.SetRadioChannel(0)
            ui.SendHud({ action = 'radio_leaveFrequency' })
        end
    end
end

local function findInvItemRadio()
    local radioInvItems = CPlayer.GetCharacterInventory():GetItems('radio')

    for i = 1, #radioInvItems do
        if radioInvItems[i].extra.e then
            return radioInvItems[i]
        end
    end

    return nil
end

local hints

local cursorKey <const> = GAME.GetControl('focus_cursor')

local function onCursorKey()
    if ui.vueUi.focusOwner == 'radio' then
        ui.vueUi:Unfocus('radio')
    elseif not IsNuiFocused() then
        ui.vueUi:Focus(true, true, 'radio')
    end
end

local function unequipRadioInHand()
    if not m.isOpen then
        return
    end

    m.isOpen = false
    cursorKey:removeListener('pressed', onCursorKey)
    hints:Hide()
    ui.SendHud({ action = 'radio_setVisible', visible = false })
    ui.vueUi:Unfocus('radio')

    StopAnimTask(CPlayer().Ped, m.currentAnim.dict, m.currentAnim.anim, -4.0)
    m:EmitServer('deleteRadioObject')
    m.currentAnim = nil

    m:Emit('radioClosed')
end

m:On("escape", unequipRadioInHand)

local function equipRadioInHand(radioInvItem)
    m.isOpen = true
    cursorKey:on('pressed', onCursorKey, { exclusive = true })

    if not hints then
        hints = ui.Hints.New()
        hints:Set({
            { i18n("radio_hint_talk"), { mapping = '+radiotalk' } },
            { i18n("radio_hint_cursor"), 'focus_cursor' },
            { i18n("close"), rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE, onClick = unequipRadioInHand },
        })
    end

    hints:Show()
    ui.SendHud({ action = 'radio_setVisible', visible = true })
    ui.vueUi:Focus(true, true, 'radio')

    m:EmitServer('createRadioObject')
    m.StartRadioAnim()
    m.StartRadioLoop()

    m:Emit('radioOpened', radioInvItem)
end

local function isFrequencyAllowed(frequency)
    if not frequency then
        return false
    end

    frequency = tostring(frequency)

    local privateFrequency = m.allRadioPrivateFrequencies[frequency]
    if not privateFrequency then
        return true
    end

    if not radioPrivateFrequencies[frequency] then
        return false
    end

    return true
end

local function refreshCanChangeEncryption()
    if not currentRadioInvItem or not currentRadioInvItem.extra.freq then
        return
    end

    local freqStr = m.FrequencyToString(currentRadioInvItem.extra.freq)
    local canChangeEncryption = canPlayerChangeEncryptionFor(freqStr)
    ui.SendHud({ action = 'radio_setCanChangeEncryption', canChangeEncryption = canChangeEncryption })
end

local function refreshReservedFrequencies()
    local character = CPlayer.Get("GM").character
    if not character then
        return
    end

    radioPrivateFrequencies = {}

    m.allRadioPrivateFrequencies = m.allRadioPrivateFrequencies or GlobalState.RadioPrivateFrequencies or {}

    local playerSocieties = character.societies or {}
    local playerSocietiesById = {}
    for i = 1, #playerSocieties do
        playerSocietiesById[playerSocieties[i].id] = true
    end

    local privateFrequenciesList = {}
    for frequency, data in pairs(m.allRadioPrivateFrequencies) do
        local societyFound = false

        for societyId in pairs(data.restrictList or {}) do
            if playerSocietiesById[societyId] then
                societyFound = true
                break
            end
        end

        if societyFound then
            radioPrivateFrequencies[frequency] = data
            privateFrequenciesList[#privateFrequenciesList + 1] = {
                frequency = frequency,
                label = data.label,
            }
        end
    end

    table.sort(privateFrequenciesList, function(a, b)
        return a.frequency < b.frequency
    end)

    ui.SendHud({ action = 'radio_setReservedFrequencies', reservedFrequencies = privateFrequenciesList })
    refreshCanChangeEncryption()
end

m:OnNet("radio:encryptionKick", function()
    if currentRadioInvItem then
        currentRadioInvItem.extra.freq = nil
        currentRadioInvItem.extra.encryption = nil
    end

    voice.SetRadioChannel(0)
    ui.SendHud({ action = 'radio_leaveFrequency' })
    GAME.Notification(i18n("radio_encryption_kicked"))
end)

AddStateBagChangeHandler('RadioPrivateFrequencies', 'global', function(bagName, key, value)
    m.allRadioPrivateFrequencies = value or {}
    refreshReservedFrequencies()
end)

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action == 'radio_join' then
            local frequency = data.frequency

            if not frequency or not string.match(frequency, "^%d%d%.%d%d$") then
                GAME.Notification(i18n("radio_frequency_format"))
                cb({})
                return
            end

            if not isFrequencyAllowed(frequency) then
                GAME.Notification(i18n("radio_frequency_reserved"))
                cb({})
                return
            end

            local radioChannel = m.FormatInputFrequency(tonumber(frequency))
            currentRadioInvItem.extra.freq = radioChannel

            voice.SetRadioChannel(radioChannel, true)
            m:EmitServer('joinFrequency', currentRadioInvItem.uniqueId, radioChannel)

            local freqStr = m.FrequencyToString(radioChannel)
            local canChangeEncryption = canPlayerChangeEncryptionFor(freqStr)
            ui.SendHud({ action = 'radio_joinFrequency', frequency = frequency, canChangeEncryption = canChangeEncryption })
            cb({})
        elseif data.action == "radio_close" then
            unequipRadioInHand()
            cb({})
        elseif data.action == 'radio_leave' then
            currentRadioInvItem.extra.freq = nil
            voice.SetRadioChannel(0, true)
            m:EmitServer('leaveFrequency', currentRadioInvItem.uniqueId)
            ui.SendHud({ action = 'radio_leaveFrequency' })
            cb({})
        elseif data.action == 'radio_addFavorite' then
            local frequency = data.frequency
            local radioFavorites = m.GetRadioFavorites()

            if not frequency or Utils.Table.Has(radioFavorites, frequency) then
                cb({})
                return
            end

            radioFavorites[#radioFavorites + 1] = frequency
            table.sort(radioFavorites)
            SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(m.radioFavoritesKvp), json.encode(radioFavorites))
            ui.SendHud({ action = 'radio_setFavorites', favorites = radioFavorites })

            GAME.Notification(i18n("radio_favorite_added", frequency))
            cb({})
        elseif data.action == 'radio_removeFavorite' then
            local radioFavorites = m.GetRadioFavorites()

            for i = 1, #radioFavorites do
                local frequency = data.frequency

                if radioFavorites[i] == frequency then
                    table.remove(radioFavorites, i)
                    SetResourceKvp(CPlayer.GetCharacterExclusiveKvpKey(m.radioFavoritesKvp), json.encode(radioFavorites))
                    ui.SendHud({ action = 'radio_setFavorites', favorites = radioFavorites })
                    GAME.Notification(i18n("radio_favorite_removed", frequency))
                    break
                end
            end

            cb({})
        elseif data.action == 'radio_setVolume' then
            voice.UpdateRadioVolume(data.volume / 100)
            cb({})
        elseif data.action == 'radio_setBips' then
            voice.UpdateRadioBips(data.bips)
            cb({})
        elseif data.action == 'radio_setSpeaker' then
            voice.SetRadioSpeaker(data.speaker)
            cb({})
        elseif data.action == 'radio_changeEncryption' then
            cb({})

            local freqStr = m.FrequencyToString(currentRadioInvItem.extra.freq)
            if not canPlayerChangeEncryptionFor(freqStr) then
                return
            end

            m:EmitServerCb("changeRadioEncryption", function(err)
                if err then
                    GAME.Notification(i18n("radio_encryption_change_failed"))
                    return
                end

                GAME.Notification(i18n("radio_encryption_change_success", freqStr))
            end, freqStr)
        end
    end)
end)

SEED.On('weaponEquipped', function()
    unequipRadioInHand()
end)

voice:On('radioJammed', function(jammed)
    ui.SendHud({ action = 'radio_setJammed', jammed = jammed })
end)

SEED.On('handcuffs:cuffed', function()
    unequipRadioInHand()

    if currentRadioInvItem and currentRadioInvItem.extra.freq then
        currentRadioInvItem.extra.freq = nil
        voice.SetRadioChannel(0, true)
        m:EmitServer('leaveFrequency', currentRadioInvItem.uniqueId)
        ui.SendHud({ action = 'radio_leaveFrequency' })
    end
end)

local function syncRadio()
    local wornRadioInvItem = findInvItemRadio()

    if wornRadioInvItem == currentRadioInvItem then
        return
    end

    unequipRadioInHand()
    setCurrentRadioInvItem(wornRadioInvItem)
end

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    syncRadio()

    inventory:on('item:extraUpdated', function(invItem, key)
        if invItem.name == 'radio' and key == 'e' then
            syncRadio()
        end
    end)

    inventory:on('itemAdded', function(invItem)
        if invItem.name == 'radio' then
            syncRadio()
        end
    end)

    inventory:on('itemRemoved', function(invItem)
        if invItem.name == 'radio' then
            syncRadio()
        end
    end)
end)

SEED.On('playerSpawned', function(spawn, firstSpawn)
    if not firstSpawn then
        return
    end

    while GlobalState.RadioPrivateFrequencies == nil do
        Wait(0)
    end

    m.allRadioPrivateFrequencies = GlobalState.RadioPrivateFrequencies

    refreshReservedFrequencies()
    ui.SendHud({ action = 'radio_setFavorites', favorites = m.GetRadioFavorites() })
    ui.SendHud({ action = 'radio_setVolume', volume = voice.GetRadioVolume() * 100 })
    ui.SendHud({ action = 'radio_setBips', bips = voice.GetRadioBips() })
end)

SEED.On('gm:data:updated', function(target)
    if target == 'society:added' or target == 'society:member:gradeUpdated' or target == 'society:removed' then
        refreshReservedFrequencies()
    end
end)

local function toggleRadio()
    if m.isOpen then
        unequipRadioInHand()
        return
    end

    if items.IsPlayerCuffed() then
        GAME.Notification(i18n("radio_cuffed"))
        return
    end

    local ambulanceSchema = jobsbuilder.SchemaManager:Get('ambulance')
    if ambulanceSchema.IsPlayerDead and ambulanceSchema.IsPlayerDead() then
        GAME.Notification(i18n("radio_being_revived"))
        return
    end

    inventoryMod.CloseInventory()

    if currentRadioInvItem then
        equipRadioInHand(currentRadioInvItem)
    end
end

m:OnNet('toggle', toggleRadio)

GAME.RegisterControl('radio', i18n("radio_control_toggle"), 'equals'):on('pressed', function()
    toggleRadio()
end)
