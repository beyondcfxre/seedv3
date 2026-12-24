--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('government')

local SCHEMA <const> = 'government'
local PHOTOS <const> = 'government_id_photos'
local DISPLAY_STATE_KEY <const> = 'documentDisplay'
local DECLARATIONS <const> = 'society_turnover_declarations'

local function cfg()
    return s:Get('cfg') or {}
end

local function inventoryMod()
    return Modules.Get('inventory')
end

local function allDocuments()
    return (GlobalCFG and GlobalCFG.Documents) or rawget(_G, 'Documents') or {}
end

local function documentCfg(name)
    for _, doc in ipairs(allDocuments()) do
        if doc.name == name then
            return doc
        end
    end

    return nil
end

local function defaultTerritory()
    return GovTerritory and (GovTerritory.DEFAULT or GovTerritory.LOS_SANTOS_COUNTY) or 1
end

local function governmentOf(playerId, jobId)
    local player = SEED.GetPlayer(playerId)
    local entry, society = player and m.CheckJob(player, jobId, SCHEMA, true)

    if not entry then
        return nil
    end

    return player, society
end

local function documentOfCharacter(character, extra)
    local doc = {
        firstname = character.firstname,
        lastname = character.lastname,
        sex = character.gender == 'female' and 1 or 0,
        dob = character.dob,
        height = character.height,
        pob = character.pob or (E.POB_DEFAULT),
        photo = character.photoUrl or character.photo,
        createdAt = os.time(),
        territory = defaultTerritory(),
    }

    for k, v in pairs(extra or {}) do
        doc[k] = v
    end

    return doc
end

local displays = {}

local function setDisplayState(playerId, display)
    Player(playerId).state:set(DISPLAY_STATE_KEY, display and {
        mode = display.mode,
        name = display.name,
        uniqueId = display.uniqueId,
        revision = display.revision,
    } or nil, true)
end

local function stopDisplay(playerId, notify)
    if not displays[playerId] then
        return
    end

    displays[playerId] = nil
    setDisplayState(playerId, nil)

    if notify then
        m:EmitClient('government:stopDocumentDisplay', playerId)
    end
end

local function showModeOf(playerId)
    local ped = GetPlayerPed(playerId)
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 then
        return 'show'
    end

    local modes = (cfg().DocumentDisplay or {}).vehicleShowModes or {}

    for seat = -1, 2 do
        if GetPedInVehicleSeat(vehicle, seat) == ped then
            return modes[seat] or 'show'
        end
    end

    return 'show'
end

local function startDisplay(player, record, mode)
    local playerId = player.source

    if not record or not record.uniqueId or not documentCfg(record.name) then
        return
    end

    local previous = displays[playerId]
    local display = {
        name = record.name,
        uniqueId = record.uniqueId,
        mode = mode == 'show' and showModeOf(playerId) or 'watch',
        revision = previous and previous.uniqueId == record.uniqueId and previous.revision or 0,
        doc = record.extra or {},
    }

    displays[playerId] = display
    setDisplayState(playerId, display)

    m:EmitClient('government:startDocumentDisplay', playerId, display.mode, display.name, display.uniqueId, display.doc, true)
end

local function registerDocumentItems()
    for _, doc in ipairs(allDocuments()) do
        local item = SEED.GetItem(doc.name)

        if not item then
            item = SEED.RegisterItem(doc.name, doc.label, {
                category = 'documents',
                icon = doc.icon or doc.name,
                weight = 0.01,
                isUnique = true,
                description = doc.description,
            })
        end

        if item and not item.hasGovernmentActions then
            item.hasGovernmentActions = true

            item:Action('watch_document', i18nU('watch'), { icon = 'eye' }, function(player, record)
                startDisplay(player, record, 'watch')
            end)

            item:Action('show_document', i18n('show'), { icon = 'id-card' }, function(player, record)
                startDisplay(player, record, 'show')
            end)
        end
    end
end

CreateThread(function()
    Wait(0)
    registerDocumentItems()
end)

m:OnNet('government:switchDocumentDisplay', function(playerId)
    local display = displays[playerId]
    if not display then
        return
    end

    display.mode = display.mode == 'watch' and showModeOf(playerId) or 'watch'
    setDisplayState(playerId, display)

    m:EmitClient('government:startDocumentDisplay', playerId, display.mode, display.name, display.uniqueId, nil, true)
end)

m:OnNet('government:stopDocumentDisplay', function(playerId)
    stopDisplay(playerId, false)
end)

m:OnNetCb('government:getDocumentDisplay', function(playerId, reply, holderId)
    holderId = tonumber(holderId)
    local display = holderId and displays[holderId]

    if not display then
        return reply(false)
    end

    if m.Distance(playerId, holderId) > 5.0 then
        return reply(nil)
    end

    reply(display.uniqueId, display.doc)
end)

SEED.On('player:dropped', function(player)
    if player then
        displays[player.source] = nil
    end
end)

local function giveDocument(player, name, doc)
    local inventory = inventoryMod()
    if not inventory then
        return false
    end

    local docCfg = documentCfg(name)
    if docCfg and docCfg.duration and not doc.expireAt then
        doc.expireAt = os.time() + docCfg.duration
    end

    return inventory.AddItemToCharacter(player, name, 1, doc) ~= false
end

SEED.On('player:characterSelected', function(player, character)
    if not cfg().GiveIdCardOnSpawn or not character then
        return
    end

    character.extra = character.extra or {}

    if character.extra.idCardGiven then
        return
    end

    SetTimeout(5000, function()
        if not SEED.GetPlayer(player.source) or player:GetCharacterId() ~= character.id then
            return
        end

        if giveDocument(player, 'id_card', documentOfCharacter(character, { territory = cfg().SpawnIdCardTerritory or defaultTerritory() })) then
            character.extra.idCardGiven = true
            SEED.SaveCharacter(character)
        end
    end)
end)

m:OnNet('government:craftDocument', function(playerId, jobId, name, data)
    local player, society = governmentOf(playerId, jobId)
    local docCfg = documentCfg(name)

    if not player or not docCfg or docCfg.disableCreation or type(data) ~= 'table' then
        return
    end

    local photo = type(data.photoMail) == 'string' and DB.Find(PHOTOS, { mail = data.photoMail }) or nil
    local photoRecord = photo and select(2, next(photo))

    if not photoRecord then
        return player:Notify('Photo introuvable.')
    end

    local height = tonumber(data.height)
    local firstname = type(data.firstname) == 'string' and data.firstname:sub(1, 20) or nil
    local lastname = type(data.lastname) == 'string' and data.lastname:sub(1, 20) or nil
    local dob = type(data.dob) == 'string' and data.dob:match('^%d%d?/%d%d?/%d%d%d%d$') and data.dob or nil

    if not firstname or not lastname or not dob or not height or height <= 0 or height > 250 then
        return player:Notify('Informations du document invalides.')
    end

    local price = tonumber(docCfg.price) or 0
    local societyModule = Modules.Get('society')

    if price > 0 and society then
        if not societyModule or not societyModule.RemoveTreasury(society.id, price, ('document:%s'):format(name)) then
            return player:Notify('La société n\'a pas assez d\'argent.')
        end
    end

    local doc = {
        firstname = firstname,
        lastname = lastname,
        sex = tonumber(data.sex) == 1 and 1 or 0,
        dob = dob,
        height = math.floor(height),
        pob = tonumber(data.pob) or E.POB_DEFAULT,
        photo = photoRecord.url,
        createdAt = os.time(),
        territory = photoRecord.territory or defaultTerritory(),
    }

    if not giveDocument(player, name, doc) then
        if price > 0 and society and societyModule then
            societyModule.AddTreasury(society.id, price, 'document_refund')
        end

        return player:Notify('Pas assez de place.')
    end

    DB.Delete(PHOTOS, photoRecord.id)
    player:Notify(('%s créé.'):format(docCfg.label))
end)

local function attachmentUrl(attachment)
    local url = type(attachment) == 'table' and (attachment.url or attachment.src or attachment.content) or attachment
    return type(url) == 'string' and #url < 500 and url:match('^https://') and url or nil
end

m:OnNetCb('government:addIdPhoto', function(playerId, reply, territory, attachment)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local url = attachmentUrl(attachment)

    if not character or not url then
        return reply(false)
    end

    for _, photo in pairs(DB.Find(PHOTOS, { characterId = character.id }) or {}) do
        if photo then
            return reply(false)
        end
    end

    local sender = character.mail or character.email or (character.phoneNumber and tostring(character.phoneNumber)) or m.FullName(player)
    local now = os.time()

    local photo = {
        id = DB.GenerateId(),
        characterId = character.id,
        territory = tonumber(territory),
        url = url,
        mail = ('%s#%s'):format(sender, now),
        sender = sender,
        dateAt = os.date('%d/%m/%Y %H:%M', now),
        createdAt = now,
    }

    DB.Set(PHOTOS, photo.id, photo)
    reply(true, { sender = sender, timestamp = now })
end)

m:OnNetCb('government:getPhotos', function(playerId, reply, jobId)
    if not governmentOf(playerId, jobId) then
        return reply(nil)
    end

    local list = {}

    for _, photo in pairs(DB.All(PHOTOS) or {}) do
        list[#list + 1] = { url = photo.url, mail = photo.mail, dateAt = photo.dateAt, createdAt = photo.createdAt }
    end

    table.sort(list, function(a, b)
        return (a.createdAt or 0) > (b.createdAt or 0)
    end)

    reply(list)
end)

m:OnNetCb('government:deletePhoto', function(playerId, reply, jobId, mail)
    if not governmentOf(playerId, jobId) or type(mail) ~= 'string' then
        return reply(false)
    end

    for id in pairs(DB.Find(PHOTOS, { mail = mail }) or {}) do
        DB.Delete(PHOTOS, id)
    end

    reply(true)
end)

m:OnNetCb('government:getPlayerAct', function(playerId, reply, targetId)
    local target = SEED.GetPlayer(tonumber(targetId))
    local character = target and target:GetCharacter()

    if not character or m.Distance(playerId, target.source) > 5.0 then
        return reply({ err = 0x1 })
    end

    reply({ targetServerId = target.source, firstname = character.firstname, lastname = character.lastname })
end)

m:OnNetCb('government:playerEditAct', function(playerId, reply, jobId, data)
    local player = governmentOf(playerId, jobId)
    local target = type(data) == 'table' and SEED.GetPlayer(tonumber(data.targetServerId))
    local character = target and target:GetCharacter()

    if not player or not character or m.Distance(playerId, target.source) > 5.0 then
        return reply(false)
    end

    local firstname = type(data.firstname) == 'string' and data.firstname:match('^%s*(.-)%s*$') or ''
    local lastname = type(data.lastname) == 'string' and data.lastname:match('^%s*(.-)%s*$') or ''

    if #firstname < 1 or #firstname > 20 or #lastname < 1 or #lastname > 20 then
        return reply(false)
    end

    character.firstname = firstname
    character.lastname = lastname
    SEED.SaveCharacter(character)

    target:Notify(('Votre acte a été modifié : %s %s'):format(firstname, lastname))
    reply(true)
end)

local alertAt = {}

m:OnNetCb('government:sendEmergencyAlert', function(playerId, reply, jobId, title, firstText, secondText, photo)
    local player, society = governmentOf(playerId, jobId)
    if not player then
        return reply(0x8)
    end

    local perms = E.SGPG and E.SGPG.GOVERNMENT or {}
    if not m.HasJobPermission(player, jobId, perms.SEND_ALERT or 0, 'GOVERNMENT') then
        return reply(0x8)
    end

    local c = cfg()

    if type(title) ~= 'string' or type(firstText) ~= 'string' or type(secondText) ~= 'string'
        or #title < 1 or #title > (c.EmergencyAlertTitleMaxChars or 80)
        or #firstText > (c.EmergencyAlertTextMaxChars or 200) or #secondText > (c.EmergencyAlertTextMaxChars or 200) then
        return reply(0x1)
    end

    if photo ~= nil and (type(photo) ~= 'string' or not photo:match('^https://')) then
        return reply(0x13)
    end

    local now = os.time()
    local cooldown = tonumber(c.EmergencyAlertCooldown) or 300
    local last = alertAt[jobId] or 0

    if now - last < cooldown then
        return reply(0x14, cooldown - (now - last))
    end

    alertAt[jobId] = now

    m:EmitClient('police:receiveMaximalAlert', -1, title, firstText, secondText, society and society.logoUrl or nil, 'government', photo, c.EmergencyAlertDuration)
    m.RecordAlert(player, 'government', jobId, title, firstText, secondText, photo)

    reply(nil)
end)

m:OnNetCb('getAllTurnoverDeclarations', function(playerId, reply, jobId)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.CheckJob(player, jobId, SCHEMA) then
        return reply({})
    end

    local societyModule = Modules.Get('society')
    local list = {}

    for _, declaration in pairs(DB.All(DECLARATIONS) or {}) do
        local society = societyModule and societyModule.GetSociety(declaration.societyId)

        list[#list + 1] = {
            amount = declaration.amount,
            timestamp = declaration.timestamp or 0,
            readableDate = os.date('%d/%m/%Y', declaration.timestamp or 0),
            societyName = society and society.name or '?',
        }
    end

    table.sort(list, function(a, b)
        return a.timestamp > b.timestamp
    end)

    reply(list)
end)

local pendingIdCards = {}
local lastIdCard = {}

m:OnNetCb('government:startAutoCraftIdCard', function(playerId, reply, pedIndex, paymentMethod)
    local c = cfg()
    local player = SEED.GetPlayer(playerId)
    local pedCfg = (c.IdCardPeds or {})[tonumber(pedIndex)]

    if not player or not pedCfg or #(m.PlayerCoords(playerId) - pedCfg.coords.xyz) > 5.0 then
        return reply(0x1)
    end

    local now = GetGameTimer()
    if lastIdCard[playerId] and now - lastIdCard[playerId] < (c.NextIdCardCooldown or 600000) then
        return reply(0x4)
    end

    local gateway = Modules.Get('payment-gateway-gta5')
    local price = tonumber(c.IdCardPedPrice) or 0

    if price > 0 then
        if not gateway or not gateway.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'id_card' }) then
            return reply(0x2)
        end
    end

    pendingIdCards[playerId] = { at = now, territory = pedCfg.territory }
    reply(nil)
end)

m:OnNetCb('government:doneAutoCraftIdCard', function(playerId, reply, imgUrl)
    local pending = pendingIdCards[playerId]
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    pendingIdCards[playerId] = nil

    if not pending or not character or GetGameTimer() - pending.at > 5 * 60 * 1000 then
        return reply(0x1)
    end

    local photo = type(imgUrl) == 'string' and #imgUrl < 500 and imgUrl:match('^https://') and imgUrl or nil

    if not giveDocument(player, 'id_card', documentOfCharacter(character, { photo = photo, territory = pending.territory or defaultTerritory() })) then
        return reply(0x3)
    end

    lastIdCard[playerId] = GetGameTimer()
    reply(nil)
end)

SEED.On('player:dropped', function(player)
    if player then
        pendingIdCards[player.source] = nil
        lastIdCard[player.source] = nil
    end
end)

local DRIVER_LICENSE <const> = 'driver_license'
local pendingLicenseEdits = {}

local function canEditLicenses(player)
    if player:IsOwner() then
        return true
    end

    local entry = m.GetPlayerJobOfSchema and m.GetPlayerJobOfSchema(player, SCHEMA, true)
    return entry ~= nil
end

local function itemsServer()
    local items = Modules.Get('items')
    return items and items.Server
end

CreateThread(function()
    Wait(500)

    local item = SEED.GetItem(DRIVER_LICENSE)

    if not item or not item.Action then
        return
    end

    item:Action('edit_driver_license', i18n('driver_licenses_categories'), { icon = 'pencil' }, function(player, record)
        if not canEditLicenses(player) then
            return player:Notify(i18nU('not_enough_perms'))
        end

        local uid = record and (record.uniqueId or record.uid)

        if not uid then
            return
        end

        local categories = {}

        for key, value in pairs(record.extra or {}) do
            if type(key) == 'string' and key:sub(1, 2) == 'c:' and value then
                categories[key] = true
            end
        end

        pendingLicenseEdits[player.source] = uid
        m:EmitClient('government:startDriverLicenseEdit', player.source, categories)
    end)
end)

m:OnNet('government:editDriverLicense', function(playerId, categories)
    local player = SEED.GetPlayer(playerId)
    local uid = pendingLicenseEdits[playerId]
    pendingLicenseEdits[playerId] = nil

    local S = itemsServer()

    if not player or not uid or not S or type(categories) ~= 'table' or not canEditLicenses(player) then
        return
    end

    local record = S.FindItem(player, uid, DRIVER_LICENSE)

    if not record or record.name ~= DRIVER_LICENSE then
        return
    end

    for key in pairs(record.extra or {}) do
        if type(key) == 'string' and key:sub(1, 2) == 'c:' then
            S.SetExtra(record, key, nil)
        end
    end

    local count = 0

    for key, value in pairs(categories) do
        if value == true and type(key) == 'string' and key:match('^c:[%w_%-]+$') and count < 32 then
            S.SetExtra(record, key, true)
            count = count + 1
        end
    end

    player:SaveCharacter()
    player:Notify(i18n('driver_licenses_categories') .. ' ✓')
end)

SEED.On('player:dropped', function(player)
    if player then
        pendingLicenseEdits[player.source] = nil
    end
end)

IO.Info('jobsbuilder: government server ready')
