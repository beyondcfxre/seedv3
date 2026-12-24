--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

local CFG = m:CFG()

local VERSION <const> = '2.9.0'
local ITEM_NAME <const> = CFG.Item.Name
local NAME_MAX <const> = 40

local phones = m.Store('phones')

local equipped = {}
local holders = {}
local unlocked = {}
m.openPhones = m.openPhones or {}


local function inventoryMod()
    return Modules.Get('inventory')
end

local function generateNumber()
    local prefixes = CFG.PhoneNumber.Prefixes or { '' }
    local length = CFG.PhoneNumber.Length or 7

    for _ = 1, 1000 do
        local prefix = prefixes[math.random(#prefixes)] or ''
        local digits = { tostring(math.random(1, 9)) }

        for i = 2, length do
            digits[i] = tostring(math.random(0, 9))
        end

        local number = prefix .. table.concat(digits)

        if not phones:Get(number) then
            return number
        end
    end

    error('phone: no free phone number')
end

local function createPhone(number, ownerId)
    local phone = phones:Get(number)

    if phone then
        return phone
    end

    return phones:Save({
        id = number,
        phone_number = number,
        owner_id = ownerId,
        is_setup = false,
        battery = 100,
        created_at = m.sv.Now(),
    })
end

local function recordUid(record)
    local suffix = record.uniqueId or record.stackKey
    return suffix and ('%s.%s'):format(record.name, suffix) or record.name
end

local function characterInventory(player)
    local inventory = player.inventory

    if inventory and inventory.items and inventory.id then
        return inventory
    end

    local mod = inventoryMod()
    local id = mod and mod.GetCharacterInventoryId and mod.GetCharacterInventoryId(player)

    return id and mod.GetInventoryById(id) or nil
end

function m.EnsurePhoneNumbers(player)
    local inventory = characterInventory(player)
    local mod = inventoryMod()

    if not inventory or not mod then
        return
    end

    local character = player:GetCharacter()
    local first, worn

    for _, record in ipairs(inventory.items or {}) do
        if record.name == ITEM_NAME then
            local number = record.extra and record.extra.n

            if type(number) ~= 'string' or number == '' then
                number = generateNumber()
                createPhone(number, character and character.id)
                mod.SetItemExtra(inventory.id, recordUid(record), 'n', number)
            elseif not phones:Get(number) then
                createPhone(number, character and character.id)
            end

            first = first or record

            if record.extra and record.extra.e == true then
                worn = record
            end
        end
    end

    if first and not worn and mod.ToggleEquip then
        mod.ToggleEquip(player, { uid = recordUid(first) })
    end
end

local function hasPhone(player, number)
    local inventory = characterInventory(player)

    for _, record in ipairs(inventory and inventory.items or {}) do
        if record.name == ITEM_NAME and record.extra and record.extra.n == number then
            return true
        end
    end

    return false
end

local function wornNumber(player)
    local inventory = characterInventory(player)

    for _, record in ipairs(inventory and inventory.items or {}) do
        if record.name == ITEM_NAME and record.extra and record.extra.e == true and record.extra.n then
            return record.extra.n
        end
    end

    return nil
end

local function setEquipped(source, number)
    local old = equipped[source]

    if old == number then
        return
    end

    if old and holders[old] == source then
        holders[old] = nil
    end

    equipped[source] = number
    unlocked[source] = nil

    if number then
        local previous = holders[number]

        if previous and previous ~= source then
            equipped[previous] = nil
        end

        holders[number] = source

        local phone = phones:Get(number)
        if phone then
            phone.last_seen = m.sv.Now()
            phones:Save(phone)
        end
    end

    if CFG.PhoneNumberState then
        Player(source).state:set('phoneNumber', number, true)
    end

    m:Emit('phoneChanged', source, number, old)
end

function m.GetEquippedNumber(source)
    local number = equipped[source]

    if not number then
        return nil
    end

    local player = SEED.GetPlayer(source)

    if not player or not player:GetCharacter() then
        return nil
    end

    if CFG.Item.Require and not hasPhone(player, number) then
        setEquipped(source, nil)
        return nil
    end

    return number
end

function m.GetSourceFromNumber(number)
    if type(number) ~= 'string' then
        return nil
    end

    local source = holders[number]

    if source and m.GetEquippedNumber(source) == number then
        return source
    end

    return nil
end

function m.GetPhone(number)
    return type(number) == 'string' and phones:Get(number) or nil
end

function m.SavePhone(phone)
    phones:Save(phone)
end

function m.IsLocked(source, number)
    local phone = phones:Get(number)

    return phone ~= nil and phone.pin ~= nil and unlocked[source] ~= number
end


function m.sv.CharacterName(source)
    local player = SEED.GetPlayer(source)
    local character = player and player:GetCharacter()

    if not character then
        return nil
    end

    return ('%s %s'):format(character.firstname or '', character.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

SEED.On('player:characterSelected', function(player)
    local source = player.source or player:GetSource()

    setEquipped(source, nil)

    SetTimeout(2000, function()
        if SEED.GetPlayer(source) == player and player:GetCharacter() then
            m.EnsurePhoneNumbers(player)
        end
    end)
end)

SEED.On('player:itemAdded', function(player, _, name)
    if name == ITEM_NAME then
        SetTimeout(0, function()
            if player:GetCharacter() then
                m.EnsurePhoneNumbers(player)
            end
        end)
    end
end)

local function forget(source)
    setEquipped(source, nil)
    equipped[source] = nil
    unlocked[source] = nil
    m.openPhones[source] = nil
end

SEED.On('player:characterUnloaded', function(player)
    forget(player.source or player:GetSource())
end)

SEED.On('player:dropped', function(player)
    forget(player.source or player:GetSource())
end)

m.cb.Register('playerLoaded', function(source)
    local player = SEED.GetPlayer(source)

    if not player or not player:GetCharacter() then
        return nil
    end

    m.EnsurePhoneNumbers(player)

    local number = equipped[source]

    if not number or not hasPhone(player, number) then
        number = wornNumber(player)
    end

    setEquipped(source, number)

    return number
end, { noPhone = true, locked = true })

m.cb.Register('setLastPhone', function(source, _, number)
    local player = SEED.GetPlayer(source)

    if not player or not player:GetCharacter() then
        return false
    end

    if type(number) ~= 'string' or not hasPhone(player, number) then
        setEquipped(source, nil)
        return true
    end

    setEquipped(source, number)

    return true
end, { noPhone = true, locked = true })

m.cb.Register('getLatestVersion', function()
    return VERSION
end, { noPhone = true, locked = true })

m.cb.Register('getPhone', function(source, current, number)
    if number ~= current then
        return nil
    end

    local phone = createPhone(number)

    return {
        phone_number = phone.phone_number,
        name = phone.name,
        settings = phone.settings,
        is_setup = phone.is_setup == true,
        battery = tonumber(phone.battery) or 100,
        pin = phone.pin ~= nil,
    }
end, { locked = true })

m.cb.Register('getCharacterName', function(source)
    local player = SEED.GetPlayer(source)
    local character = player and player:GetCharacter()

    if not character then
        return nil
    end

    return { firstname = character.firstname, lastname = character.lastname }
end, { noPhone = true, locked = true })

m.cb.Register('isAdmin', function(source)
    local player = SEED.GetPlayer(source)

    return player ~= nil and player:IsStaff()
end, { noPhone = true, locked = true })

m.cb.Register('finishedSetup', function(_, number, settings)
    local phone = createPhone(number)

    phone.is_setup = true

    if type(settings) == 'table' then
        phone.settings = settings
    end

    phones:Save(phone)

    return true
end)

m.cb.Register('setName', function(_, number, name)
    local phone = createPhone(number)

    phone.name = m.sv.Str(name, NAME_MAX)
    phones:Save(phone)

    return true
end)

m.cb.Register('setSettings', function(_, number, settings)
    if type(settings) ~= 'table' then
        return false
    end

    local phone = createPhone(number)

    phone.settings = settings
    phones:Save(phone)

    return true
end)

m:OnNet('phone:battery:setBattery', function(source, level)
    local number = m.GetEquippedNumber(source)
    level = tonumber(level)

    if not number or not level or level < 0 or level > 100 then
        return
    end

    local phone = phones:Get(number)

    if phone then
        phone.battery = math.floor(level)
        phones:Save(phone)
    end
end)

m:OnNet('phone:togglePhone', function(source, open)
    m.openPhones[source] = open == true or nil
end)

local pinFails = {}

local function pinMatches(source, phone, pin)
    local now = GetGameTimer()
    local entry = pinFails[source]

    if entry and entry.lockedUntil > now then
        return false
    end

    if phone.pin == pin then
        pinFails[source] = nil
        return true
    end

    entry = entry or { count = 0, lockedUntil = 0 }
    entry.count = entry.count + 1

    if entry.count >= 5 then
        entry.count = 0
        entry.lockedUntil = now + 60000
    end

    pinFails[source] = entry

    return false
end

local function isPin(pin)
    return type(pin) == 'string' and pin:match('^%d%d%d%d$') ~= nil
end

m.cb.Register('security:getIdentifier', function(source)
    local player = SEED.GetPlayer(source)

    return player and player:GetCharacterId() or nil
end, { noPhone = true, locked = true })

m.cb.Register('security:setPin', function(source, number, pin, oldPin)
    local phone = phones:Get(number)

    if not phone or not isPin(pin) or (phone.pin and not pinMatches(source, phone, oldPin)) then
        return false
    end

    phone.pin = pin
    phones:Save(phone)
    unlocked[source] = number

    return true
end, { locked = true })

m.cb.Register('security:removePin', function(source, number, pin)
    local phone = phones:Get(number)

    if not phone or (phone.pin and not pinMatches(source, phone, pin)) then
        return false
    end

    phone.pin = nil
    phone.face_id = nil
    phones:Save(phone)
    unlocked[source] = nil

    return true
end, { locked = true })

m.cb.Register('security:verifyPin', function(source, number, pin)
    local phone = phones:Get(number)

    if not phone or not phone.pin or not pinMatches(source, phone, pin) then
        return false
    end

    unlocked[source] = number

    return true
end, { locked = true })

m.cb.Register('security:enableFaceUnlock', function(source, number, pin)
    local phone = phones:Get(number)
    local player = SEED.GetPlayer(source)

    if not phone or not player or not phone.pin or not pinMatches(source, phone, pin) then
        return false
    end

    phone.face_id = player:GetCharacterId()
    phones:Save(phone)

    return true
end, { locked = true })

m.cb.Register('security:disableFaceUnlock', function(source, number, pin)
    local phone = phones:Get(number)

    if not phone or not phone.pin or not pinMatches(source, phone, pin) then
        return false
    end

    phone.face_id = nil
    phones:Save(phone)

    return true
end, { locked = true })

m.cb.Register('security:verifyFace', function(source, number)
    local phone = phones:Get(number)
    local player = SEED.GetPlayer(source)

    if not phone or not player or not phone.face_id or phone.face_id ~= player:GetCharacterId() then
        return false
    end

    unlocked[source] = number

    return true
end, { locked = true })

m.cb.Register('security:factoryReset', function(source, number, pin)
    local phone = phones:Get(number)

    if not phone then
        return false
    end

    if phone.pin and unlocked[source] ~= number and not pinMatches(source, phone, pin) then
        return false
    end

    m.sv.RunFactoryReset(number)

    phones:Save({
        id = number,
        phone_number = number,
        owner_id = phone.owner_id,
        is_setup = false,
        battery = phone.battery or 100,
        created_at = phone.created_at,
    })

    unlocked[source] = nil
    m:EmitClient('phone:factoryReset', source)

    return true
end, { locked = true })

local PROP_STATE_KEY <const> = 'netAttachedEntity:5'
local PROP_ID_BASE <const> = 0x50000000
local PROP_GROUP <const> = GetHashKey('phoneProp')
local PROP_BONE <const> = 28422

local props = {}

local function syncProp(source)
    local prop = props[source]

    if not GetPlayerName(source) then
        props[source] = nil
        return
    end

    if not prop then
        Player(source).state:set(PROP_STATE_KEY, nil, true)
        return
    end

    local landscape = prop.landscape

    Player(source).state:set(PROP_STATE_KEY, SEED.PackNetAttachedEntity({
        id = PROP_ID_BASE + source,
        type = 3,
        group = PROP_GROUP,
        model = CFG.PhoneModel,
        state = prop.tint,
        attach = {
            boneTag = PROP_BONE,
            offset = landscape and CFG.LandscapeOffset or vector3(0.0, 0.0, 0.0),
            rotation = landscape and CFG.LandscapeRotation or vector3(0.0, 0.0, 0.0),
            detachWhenDead = true,
            rotOrder = 2,
        },
    }), true)
end

local function asTint(tint)
    tint = math.tointeger(tonumber(tint)) or 0
    return math.max(0, math.min(tint, 15))
end

m:OnNet('phone:createProp', function(source, tint)
    props[source] = { tint = asTint(tint), landscape = false }
    syncProp(source)
end)

m:OnNet('phone:deleteProp', function(source)
    props[source] = nil
    syncProp(source)
end)

m:OnNet('phone:setPropLandscape', function(source, landscape)
    local prop = props[source]

    if prop and prop.landscape ~= (landscape == true) then
        prop.landscape = landscape == true
        syncProp(source)
    end
end)

m:OnNet('phone:setPropTint', function(source, tint)
    local prop = props[source]

    if prop then
        prop.tint = asTint(tint)
        syncProp(source)
    end
end)

AddEventHandler('playerDropped', function()
    props[source] = nil
end)

m:OnNet('phone:toggleFlashlight', function(source, enabled)
    Player(source).state:set('flashlight', enabled == true, true)
end)

AddEventHandler('playerDropped', function()
    local src = source

    props[src] = nil
    pinFails[src] = nil
end)
