--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('characters')

local CFG = m:CFG()

local CHARACTERS_COLLECTION <const> = 'characters'

local MALE_MODEL <const> = GetHashKey('mp_m_freemode_01')
local FEMALE_MODEL <const> = GetHashKey('mp_f_freemode_01')

local MAX_SKIN_BYTES <const> = 200 * 1024
local MAX_NAME_LENGTH <const> = 20
local MAX_PHOTO_LENGTH <const> = 256

local function getCfg()
    if not CFG then
        CFG = m:CFG() or {}
    end

    return CFG or {}
end

function m.GetMaxBirthYear()
    local minimumAge = tonumber(getCfg().MinCharacterAge) or 6
    return tonumber(os.date('%Y')) - minimumAge
end

local function getSlotCategory(slot)
    local categories = getCfg().MaxSlotsByCategories or {}

    for i = 1, #categories do
        local category = categories[i]

        if slot >= category.start and slot <= category.limit then
            return category
        end
    end

    return nil
end

local function getSlotKind(slot)
    local category = getSlotCategory(slot)

    if category then
        if category.isPedCharacters then
            return 'ped'
        end

        if category.isExtraCharacters then
            return 'extra'
        end

        return 'normal'
    end

    if slot >= 2001 and slot <= 3000 then
        return 'ped'
    end

    if slot >= 1000 and slot <= 2000 then
        return 'extra'
    end

    if slot >= 1 and slot <= 999 then
        return 'normal'
    end

    return nil
end

local function getGrantedExtraSlots(account)
    local granted = tonumber(account.extraCharacterSlots) or 0

    if type(account.extra) == 'table' then
        granted = math.max(granted, tonumber(account.extra.characterSlots) or 0)
    end

    return math.max(0, math.floor(granted))
end

local RANK_ORDER <const> = { 'vip', 'vip+', 'mvp', 'elite', 'prestige' }

local function hasRank(player, rank)
    local account = player:GetAccount()
    local wanted = nil

    for i = 1, #RANK_ORDER do
        if RANK_ORDER[i] == rank then
            wanted = i
            break
        end
    end

    if not wanted or not account then
        return false
    end

    local groups = account.addonGroups or {}

    for key, group in pairs(groups) do
        local name = type(group) == 'table' and group.name or group

        if type(name) ~= 'string' and type(key) == 'string' then
            name = key
        end

        if type(name) == 'string' then
            name = name:gsub('_limited$', '')

            for j = wanted, #RANK_ORDER do
                if RANK_ORDER[j] == name then
                    return true
                end
            end
        end
    end

    local extraRank = type(account.extra) == 'table' and account.extra.rank

    if type(extraRank) == 'string' then
        extraRank = extraRank:gsub('_limited$', '')

        for j = wanted, #RANK_ORDER do
            if RANK_ORDER[j] == extraRank then
                return true
            end
        end
    end

    return false
end

local function getConfiguredPedSlots(account)
    local slots = {}
    local configured = account and account.pedSlots

    if type(configured) ~= 'table' then
        return slots
    end

    for key, value in pairs(configured) do
        local slot = tonumber(key)

        if type(value) == 'table' then
            slot = slot or tonumber(value.slot) or tonumber(value.id)

            if slot and type(value.model) == 'string' then
                slots[slot] = {
                    model = value.model,
                    label = type(value.label) == 'string' and value.label or value.model,
                }
            end
        end
    end

    return slots
end

local function sanitizeValue(value, depth)
    depth = depth or 0

    if depth > 4 then
        return nil
    end

    local valueType = type(value)

    if valueType == 'number' then
        if value ~= value or value == math.huge or value == -math.huge then
            return nil
        end

        return value
    end

    if valueType == 'string' then
        if #value > 512 then
            return nil
        end

        return value
    end

    if valueType == 'boolean' then
        return value
    end

    if valueType ~= 'table' then
        return nil
    end

    local copy = {}
    local count = 0

    for key, entry in pairs(value) do
        if type(key) ~= 'number' and type(key) ~= 'string' then
            return nil
        end

        count = count + 1
        if count > 256 then
            return nil
        end

        local sanitized = sanitizeValue(entry, depth + 1)

        if sanitized == nil and entry ~= nil then
            return nil
        end

        copy[key] = sanitized
    end

    return copy
end

function m.SanitizeSkin(skin)
    if type(skin) ~= 'table' then
        IO.Warn(('[characters] SanitizeSkin: skin is %s'):format(type(skin)))
        return nil
    end

    local model = tonumber(skin.model)
    if not model then
        IO.Warn('[characters] SanitizeSkin: missing or non-numeric model')
        return nil
    end

    local clean = {
        model = math.tointeger(model) or math.floor(model),
    }

    local fields <const> = { 'head', 'faceFeatures', 'headOverlays', 'components', 'props', 'extra', 'decorations' }

    for i = 1, #fields do
        local field = fields[i]
        local value = skin[field]

        if value ~= nil then
            local sanitized = sanitizeValue(value)

            if sanitized == nil then
                IO.Warn(('[characters] SanitizeSkin: field %s rejected'):format(field))
                return nil
            end

            clean[field] = sanitized
        end
    end

    local ok, encoded = pcall(json.encode, clean)

    if not ok or type(encoded) ~= 'string' or #encoded > MAX_SKIN_BYTES then
        IO.Warn(('[characters] SanitizeSkin: encoded skin rejected (ok=%s size=%s)'):format(tostring(ok), type(encoded) == 'string' and #encoded or '?'))
        return nil
    end

    return clean
end

function m.SanitizeSkinPatch(surgery)
    if type(surgery) ~= 'table' then
        return nil
    end

    local patch = {}
    local hasField = false

    if surgery.head ~= nil then
        local head = sanitizeValue(surgery.head)

        if head == nil then
            return nil
        end

        patch.head = head
        hasField = true
    end

    if surgery.faceFeatures ~= nil then
        local faceFeatures = sanitizeValue(surgery.faceFeatures)

        if faceFeatures == nil then
            return nil
        end

        patch.faceFeatures = faceFeatures
        hasField = true
    end

    return hasField and patch or nil
end

local function sanitizeName(value)
    local name = Utils.ValidateInputString(value, { minLength = 1, maxLength = MAX_NAME_LENGTH })

    if not name or name == '' or name:find('%d') then
        return nil
    end

    return name
end

local function isDobValid(dob, maxBirthYear)
    if m.IsDobValid then
        return m.IsDobValid(dob, maxBirthYear)
    end

    local day, month, year = dob:match('^(%d+)/(%d+)/(%d+)$')

    if not day then
        return false
    end

    return tonumber(day) > 0 and tonumber(day) <= 31
        and tonumber(month) > 0 and tonumber(month) <= 12
        and tonumber(year) > 1900 and tonumber(year) <= maxBirthYear
end

local function sanitizeDob(dob)
    if type(dob) ~= 'string' then
        return nil
    end

    if not isDobValid(dob, m.GetMaxBirthYear()) then
        return nil
    end

    local day, month, year = dob:match('^(%d+)/(%d+)/(%d+)$')

    if not day then
        return nil
    end

    local today = os.date('*t')
    local age = today.year - tonumber(year)

    if today.month < tonumber(month) or (today.month == tonumber(month) and today.day < tonumber(day)) then
        age = age - 1
    end

    return dob, age
end

local function sanitizeHeight(value)
    local height = math.tointeger(tonumber(value))

    if not height or height < 50 or height > 250 then
        return nil
    end

    return height
end

local function isAllowedCreationModel(model)
    if model == MALE_MODEL or model == FEMALE_MODEL then
        return true
    end

    local peds = GlobalCFG.Peds or {}

    for i = 1, #peds do
        local ped = peds[i]

        if ped.hash == model and ped.public == true then
            return true
        end
    end

    return #peds == 0 and model == GetHashKey(GlobalCFG.DefaultPed or 'mp_m_freemode_01')
end

local function sanitizePob(value)
    local pob = math.tointeger(tonumber(value))

    if pob then
        for _, candidate in pairs(E.POB or {}) do
            if candidate == pob then
                return pob
            end
        end
    end

    return E.POB_DEFAULT or 0
end

function m.CanCreateOnSlot(player, slot, occupiedSlots)
    local account = player:GetAccount()

    if not account then
        return false, 'generic_error'
    end

    local kind = getSlotKind(slot)

    if not kind then
        return false, 'generic_error'
    end

    if occupiedSlots[slot] then
        return false, 'generic_error'
    end

    local category = getSlotCategory(slot)

    if category and category.reservedRank and not hasRank(player, category.reservedRank) then
        return false, 'character_slot_only_available_for_vip'
    end

    if kind == 'ped' then
        local pedSlots = getConfiguredPedSlots(account)

        if not pedSlots[slot] then
            return false, 'generic_error'
        end

        return true
    end

    local characters = SEED.GetAccountCharacters(account.id)
    local normalCount, extraCount = 0, 0

    for i = 1, #characters do
        local characterSlot = tonumber(characters[i].slot)

        if characterSlot then
            local characterKind = getSlotKind(characterSlot)

            if characterKind == 'extra' then
                extraCount = extraCount + 1
            elseif characterKind == 'normal' then
                normalCount = normalCount + 1
            end
        end
    end

    if kind == 'extra' then
        if extraCount >= getGrantedExtraSlots(account) then
            return false, 'generic_error'
        end

        return true
    end

    local maximum = tonumber(getCfg().MaxCharactersPerAccount) or 2

    if not category or slot > maximum then
        return false, category and category.reservedRank and 'character_slot_only_available_for_vip' or 'generic_error'
    end

    if normalCount >= maximum then
        return false, 'generic_error'
    end

    return true
end

function m.BuildCharactersPayload(player)
    local account = player:GetAccount()

    if not account then
        return {
            characters = {},
            oldCharacterInfo = nil,
            extraCharacterSlots = 0,
            restorableCharacters = {},
            maxBirthYear = m.GetMaxBirthYear(),
            pedSlots = {},
        }
    end

    local characters = SEED.GetAccountCharacters(account.id)
    local characterBySlot = {}
    local pedSlots = getConfiguredPedSlots(account)
    local extraUsed = 0

    for i = 1, #characters do
        local document = characters[i]
        local slot = tonumber(document.slot)

        if slot then
            local managed = m.ManagedCharacter(document)

            characterBySlot[slot] = managed:ToClientSummary()

            local kind = getSlotKind(slot)

            if kind == 'extra' then
                extraUsed = extraUsed + 1
            end

            if kind == 'ped' and not pedSlots[slot] then
                pedSlots[slot] = {
                    model = type(document.pedModel) == 'string' and document.pedModel or 'a_m_y_skater_01',
                    label = type(document.pedLabel) == 'string' and document.pedLabel or (document.firstname or 'Ped'),
                }
            end
        end
    end

    local restorable = {}

    for _, document in pairs(DB.Find(CHARACTERS_COLLECTION, { accountId = account.id })) do
        if document.deletedAt then
            restorable[#restorable + 1] = {
                id = document.id,
                slotId = tonumber(document.slot),
                firstname = document.firstname,
                lastname = document.lastname,
                deletedAt = document.deletedAt,
                wipe_at = document.wipeAt or document.deletedAt,
            }
        end
    end

    table.sort(restorable, function(a, b)
        return (a.deletedAt or 0) > (b.deletedAt or 0)
    end)

    local oldCharacterInfo = account.oldCharacter

    if type(oldCharacterInfo) == 'string' then
        oldCharacterInfo = SEED.GetCharacter(oldCharacterInfo)
    end

    local extraCharacterSlots = math.max(0, getGrantedExtraSlots(account) - extraUsed)

    return {
        characters = characterBySlot,
        oldCharacterInfo = oldCharacterInfo,
        extraCharacterSlots = extraCharacterSlots,
        restorableCharacters = restorable,
        maxBirthYear = m.GetMaxBirthYear(),
        pedSlots = pedSlots,
    }
end

function m.StartPlayTime(player)
    if player:GetCharacter() then
        player:SetSession('playStartedAt', GetGameTimer())
    end
end

function m.StopPlayTime(player)
    local startedAt = player:GetSession('playStartedAt')

    if not startedAt then
        return
    end

    player:SetSession('playStartedAt', nil)

    local character = player:GetCharacter()

    if not character then
        return
    end

    local elapsed = math.max(0, GetGameTimer() - startedAt)

    character.playTime = (tonumber(character.playTime) or 0) + elapsed
    character.lastPlayedAt = os.time()

    SEED.SaveCharacter(character)
end

function m.GetCharacterBySlot(player, slot)
    local account = player:GetAccount()

    if not account then
        return nil
    end

    for _, document in ipairs(SEED.GetAccountCharacters(account.id)) do
        if tonumber(document.slot) == slot then
            return document
        end
    end

    return nil
end

local function selectForPlayer(player, character)
    m.StopPlayTime(player)

    local migrated, migrationError = pcall(m.MigrateOldAddonVehicles, character)

    if not migrated then
        IO.Error(('[characters] MigrateOldAddonVehicles failed: %s'):format(tostring(migrationError)))
    end

    local account = player:GetAccount()

    if account then
        account.lastCharacterId = character.id
        SEED.SaveAccount(account)
    end

    SEED.SaveCharacter(character)
    SEED.SelectCharacter(player, character)
end

function m.DeleteCharacter(characterId, options)
    local character = SEED.GetCharacter(characterId)

    if not character or character.deletedAt then
        return false
    end

    character.deletedAt = os.time()
    character.wipeAt = character.deletedAt
    character.deletedReason = options and options.reason or nil
    character.deletedBy = options and options.by and options.by:GetAccountId() or nil

    SEED.SaveCharacter(character)

    local online = SEED.GetPlayerByCharacterId(characterId)

    if online then
        online:Kick(i18n('admin_character_deletion_kick'))
    end

    SEED.Emit('character:deleted', character, options and options.by or nil)
    return true
end

function m.AddExtraCharacterSlots(accountId, count)
    local account = SEED.GetAccount(accountId)

    if not account then
        return false
    end

    account.extraCharacterSlots = math.max(0, (tonumber(account.extraCharacterSlots) or 0) + (tonumber(count) or 0))
    SEED.SaveAccount(account)

    return true
end

function m.RestoreCharacter(characterId)
    local character = SEED.GetCharacter(characterId)

    if not character or not character.deletedAt then
        return false
    end

    for _, other in ipairs(SEED.GetAccountCharacters(character.accountId)) do
        if other.id ~= character.id and tonumber(other.slot) == tonumber(character.slot) then
            return false
        end
    end

    character.deletedAt = nil
    character.wipeAt = nil
    character.deletedReason = nil
    character.deletedBy = nil
    character.restoredAt = os.time()

    SEED.SaveCharacter(character)
    SEED.Emit('character:restored', character)

    return true
end

local function createCharacter(player, data, skin, photoUrl)
    local account = player:GetAccount()

    if not account then
        IO.Warn('[characters] createCharacter: player has no account')
        return nil, 'generic_error'
    end

    if player:GetCharacter() then
        IO.Warn('[characters] createCharacter: player already has a character loaded')
        return nil, 'generic_error'
    end

    if type(data) ~= 'table' then
        IO.Warn(('[characters] createCharacter: data is %s'):format(type(data)))
        return nil, 'generic_error'
    end

    local slot = math.tointeger(tonumber(data.slotId))

    if not slot or slot <= 0 then
        IO.Warn(('[characters] createCharacter: invalid slotId %s'):format(tostring(data.slotId)))
        return nil, 'generic_error'
    end

    local cleanSkin = m.SanitizeSkin(skin)

    if not cleanSkin then
        IO.Warn(('[characters] createCharacter: skin rejected (slot %d)'):format(slot))
        return nil, 'generic_error'
    end

    local occupied = {}

    for _, document in ipairs(SEED.GetAccountCharacters(account.id)) do
        local occupiedSlot = tonumber(document.slot)

        if occupiedSlot then
            occupied[occupiedSlot] = true
        end
    end

    local allowed, errorKey = m.CanCreateOnSlot(player, slot, occupied)

    if not allowed then
        IO.Warn(('[characters] createCharacter: slot %d refused (%s)'):format(slot, tostring(errorKey)))
        return nil, errorKey or 'generic_error'
    end

    local kind = getSlotKind(slot)
    local pedSlot = kind == 'ped' and getConfiguredPedSlots(account)[slot] or nil

    if kind == 'ped' then
        if not pedSlot then
            IO.Warn(('[characters] createCharacter: no ped slot configured for slot %d'):format(slot))
            return nil, 'generic_error'
        end

        if GetHashKey(pedSlot.model) ~= cleanSkin.model then
            IO.Warn(('[characters] createCharacter: ped model mismatch for slot %d'):format(slot))
            return nil, 'generic_error'
        end
    elseif not isAllowedCreationModel(cleanSkin.model) then
        IO.Warn(('[characters] createCharacter: model %s is not allowed (slot %d, configured peds %d)'):format(tostring(cleanSkin.model), slot, #(GlobalCFG.Peds or {})))
        return nil, 'generic_error'
    end

    local firstname = sanitizeName(data.firstname)
    if not firstname then
        return nil, 'character_invalid_firstname'
    end

    local lastname = sanitizeName(data.lastname)
    if not lastname then
        return nil, 'character_invalid_lastname'
    end

    local dob, age = sanitizeDob(data.dob)
    if not dob then
        return nil, 'character_invalid_dob'
    end

    local height = sanitizeHeight(data.height)
    if not height then
        return nil, 'character_invalid_height'
    end

    local gender = 'male'

    if cleanSkin.model == FEMALE_MODEL then
        gender = 'female'
    elseif cleanSkin.model ~= MALE_MODEL and type(data.gender) == 'string' then
        gender = data.gender == 'female' and 'female' or 'male'
    end

    local documentOk, character = pcall(SEED.CreateCharacterDocument, account.id, {
        slot = slot,
        firstname = firstname,
        lastname = lastname,
        dob = dob,
        age = age,
        gender = gender,
        skin = cleanSkin,
    })

    if not documentOk or type(character) ~= 'table' then
        IO.Error(('[characters] CreateCharacterDocument failed: %s'):format(tostring(character)))
        return nil, 'generic_error'
    end

    character.height = height
    character.pob = sanitizePob(data.pob)
    character.playTime = 0
    character.bank = 0
    character.surgeryAvailable = false
    character.isPed = kind == 'ped'
    character.pedModel = pedSlot and pedSlot.model or nil
    character.pedLabel = pedSlot and pedSlot.label or nil
    character.lastPlayedAt = os.time()

    if type(photoUrl) == 'string' and #photoUrl <= MAX_PHOTO_LENGTH and m.IsValidPhotoUrl(photoUrl) then
        character.photo = photoUrl
        character.photoUrl = photoUrl
        character.photoUpdatedAt = os.time()
    end

    local savedOk, saveError = pcall(SEED.SaveCharacter, character)

    if not savedOk then
        IO.Error(('[characters] SaveCharacter failed: %s'):format(tostring(saveError)))
    end

    return character
end

m:OnNet('getCharacters', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local payload = m.BuildCharactersPayload(player)

    m:EmitClient('getCharacters:result', playerId,
        payload.characters,
        payload.oldCharacterInfo,
        payload.extraCharacterSlots,
        payload.restorableCharacters,
        payload.maxBirthYear,
        payload.pedSlots
    )
end)

m:OnNet('createCharacter', function(playerId, data, skin, photoUrl)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local ok, character, errorKey = xpcall(function()
        return createCharacter(player, data, skin, photoUrl)
    end, debug.traceback)

    if not ok then
        IO.Error(('[characters] createCharacter crashed: %s'):format(tostring(character)))
        player:Notify(i18n('generic_error'))
        m:EmitClient('createCharacter:error', playerId, 'generic_error')
        return
    end

    if not character then
        local failure = errorKey or 'generic_error'

        player:Notify(i18n(failure))
        m:EmitClient('createCharacter:error', playerId, failure)
        return
    end

    local selected, selectError = pcall(selectForPlayer, player, character)

    if not selected then
        IO.Error(('[characters] selectForPlayer failed: %s'):format(tostring(selectError)))
        player:Notify(i18n('generic_error'))
        m:EmitClient('createCharacter:error', playerId, 'generic_error')
        return
    end

    local emitted, emitError = pcall(function()
        m:EmitClient('createCharacter:result', playerId, m.ManagedCharacter(character):ToClientCharacter())
    end)

    if not emitted then
        IO.Error(('[characters] createCharacter:result emit failed: %s'):format(tostring(emitError)))
        player:Notify(i18n('generic_error'))
        m:EmitClient('createCharacter:error', playerId, 'generic_error')
    end
end)

m:OnNet('selectCharacter', function(playerId, slotId, declinedSurgery)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local slot = math.tointeger(tonumber(slotId))

    if not slot or player:GetCharacter() then
        player:Notify(i18n('generic_error'))
        m:EmitClient('selectCharacter:error', playerId, 'generic_error')
        return
    end

    local character = m.GetCharacterBySlot(player, slot)

    if not character then
        player:Notify(i18n('generic_error'))
        m:EmitClient('selectCharacter:error', playerId, 'generic_error')
        return
    end

    if character.deletedAt then
        player:Notify(i18n('generic_error'))
        m:EmitClient('selectCharacter:error', playerId, 'generic_error')
        return
    end

    local grantSurgeryToken = false

    if declinedSurgery and character.surgeryAvailable then
        character.surgeryAvailable = false
        character.surgeryTokenExpiresAt = os.time() + 7 * 24 * 60 * 60
        grantSurgeryToken = true

        SEED.SaveCharacter(character)
    end

    local selected, selectError = pcall(selectForPlayer, player, character)

    if not selected then
        IO.Error(('[characters] selectForPlayer failed: %s'):format(tostring(selectError)))
        player:Notify(i18n('generic_error'))
        m:EmitClient('selectCharacter:error', playerId, 'generic_error')
        return
    end

    if grantSurgeryToken then
        CreateThread(function()
            Wait(2000)

            if SEED.GetPlayer(playerId) == player and player:GetCharacter() == character and SEED.GetItem('free_surgery_token') then
                player:AddItem('free_surgery_token', 1, { expiresAt = character.surgeryTokenExpiresAt })
            end
        end)
    end

    m:EmitClient('selectCharacter:result', playerId, m.ManagedCharacter(character):ToClientCharacter())
end)

m:OnNet('deleteCharacter', function(playerId, characterId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    local account = player:GetAccount()
    local character = SEED.GetCharacter(characterId)

    if not account or not character or character.accountId ~= account.id then
        return
    end

    if player:GetCharacter() then
        player:Notify(i18n('generic_error'))
        return
    end

    m.DeleteCharacter(characterId, { reason = 'player', by = player })
end)

SEED.On('player:characterSelected', function(player)
    m.StartPlayTime(player)
end)

SEED.On('player:characterUnloaded', function(player)
    m.StopPlayTime(player)
end)

SEED.On('player:characterDropped', function(player)
    m.StopPlayTime(player)
end)

SEED.On('player:dropped', function(player)
    m.StopPlayTime(player)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    for _, player in pairs(SEED.GetPlayers()) do
        m.StopPlayTime(player)
    end
end)
