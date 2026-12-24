--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('banners-gta5')

if not m then
    return
end

local CFG = m:CFG() or {}

local COLLECTION <const> = 'banners'
local BANNER_TTL <const> = CFG.BannerTTL or (60 * 60 * 24 * 3)
local MAX_SIZE <const> = (CFG.DuiSize and CFG.DuiSize.max) or 0.003
local MIN_SIZE <const> = (CFG.DuiSize and CFG.DuiSize.min) or 0.001

local bannerIID = IID.NewFactory(1, 0x7FFFFFFF)

local banners = {}
local usedIds = {}

local function nextId()
    for _ = 1, 1000 do
        local id = bannerIID:NextId()

        if not usedIds[id] then
            return id
        end
    end

    return math.random(1, 0x7FFFFFFF)
end

local function toVector3(pos)
    if type(pos) == 'vector3' then
        return pos
    end

    if type(pos) ~= 'table' then
        return nil
    end

    local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)

    if not x or not y or not z or x ~= x or y ~= y or z ~= z then
        return nil
    end

    return vector3(x, y, z)
end

local function normalizeSize(value)
    value = tonumber(value)

    if not value or value ~= value then
        return nil
    end

    return math.min(MAX_SIZE, math.max(MIN_SIZE, value))
end

local function publish(banner)
    if not m.BannersSync or not m.BannersSync.Upsert then
        return false
    end

    m.BannersSync:Upsert(banner.id, {
        pos = toVector3(banner.pos),
        normal = toVector3(banner.normal),
        size = banner.size,
        url = banner.url,
        characterId = tostring(banner.characterId),
    })

    return true
end

local function unpublish(bannerId)
    if m.BannersSync and m.BannersSync.Remove then
        m.BannersSync:Remove(bannerId)
    end
end

local function characterName(characterId)
    local character = characterId and SEED.GetCharacter(characterId)

    if not character then
        return nil
    end

    return ('%s %s'):format(character.firstname or '', character.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function findInventoryItem(player, uid, itemName)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.GetItem then
        local inventoryId = player:GetSession('characterInventoryId')

        if not inventoryId then
            local character = player:GetCharacter()
            inventoryId = character and (character.inventoryId or character.id) or nil
        end

        if inventoryId then
            if uid then
                local record = inventory.GetItem(inventoryId, uid)

                if record and record.name == itemName then
                    return inventory.GetInventoryById(inventoryId), record
                end
            end

            local inv = inventory.GetInventoryById(inventoryId)

            if inv then
                local internal = inventory.GetInternal and inventory.GetInternal()

                if internal and internal.findRecord then
                    local record = internal.findRecord(inv, uid or itemName)

                    if record and record.name == itemName then
                        return inv, record
                    end
                end
            end
        end
    end

    for _, item in ipairs(player:GetInventoryItems()) do
        if item.name == itemName and (not uid or item.uid == uid or item.id == uid) then
            return nil, item
        end
    end

    return nil, nil
end

local function removeRecord(player, inv, record, amount)
    if not record then
        return false
    end

    local inventory = Modules.Get('inventory')
    local internal = inventory and inventory.GetInternal and inventory.GetInternal()

    if inv and internal and internal.removeAmount then
        return internal.removeAmount(inv, record, amount, nil) > 0
    end

    return player:RemoveItem(record.name, amount, function(item)
        return item == record
    end)
end

local function givePaperBack(player, url)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.AddItemToCharacter then
        return inventory.AddItemToCharacter(player, CFG.PrintedPaperItem or 'printed_paper', 1, { url = url }) ~= nil
    end

    return player:AddItem(CFG.PrintedPaperItem or 'printed_paper', 1, { url = url }) ~= nil
end

function m.StartPlacement(player, record)
    local url = record.extra and record.extra.url

    if type(url) ~= 'string' or url == '' then
        player:Notify(i18n('invalid_input'))
        return false
    end

    m:EmitClient('placeBanner', player.source, url, record.uid or record.id)

    return true
end

local function attachPlacementAction(item)
    if item.hasBannerAction then
        return
    end

    item.hasBannerAction = true

    item:Action('place_banner', i18n('banners_place'), { icon = 'image' }, function(player, record)
        m.StartPlacement(player, record)
    end)

    item:Action('read_paper', i18n('printer_read'), { icon = 'newspaper' }, function(player, record)
        local url = record.extra and record.extra.url
        local text = record.extra and record.extra.text

        m:EmitClient('openPaper', player.source, url, text)
    end)
end

local function watchItems()
    local item = SEED.GetItem('printed_paper')

    if item then
        attachPlacementAction(item)
    end
end

SEED.On('itemRegistered', function(item)
    if item.name == 'printed_paper' then
        attachPlacementAction(item)
    end
end)

m:OnNet('createBanner', function(playerId, payload)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() or type(payload) ~= 'table' then
        return
    end

    local pos = toVector3(payload.pos)
    local normal = toVector3(payload.normal)
    local size = normalizeSize(payload.size)
    local stackKey = payload.stackKey

    if not pos or not normal or not size or (type(stackKey) ~= 'string' and type(stackKey) ~= 'number') then
        return
    end

    local normalLength = #normal

    if normalLength < 0.1 or normalLength ~= normalLength then
        return
    end

    if math.abs(normalLength - 1.0) > 0.01 then
        normal = normal / normalLength
    end

    local at = player:GetCoords()

    if not at or not (#(pos - at) <= (CFG.MaxDistancePlacement or 5.0) + 2.0) then
        player:Notify(i18n('you_are_too_far_away'))
        return
    end

    if CFG.ZoneLimit and CFG.ZoneLimit.enabled then
        local radius = CFG.ZoneLimit.radius or 50.0
        local count = 0

        for _, banner in pairs(banners) do
            local bannerPos = toVector3(banner.pos)

            if bannerPos and #(bannerPos - pos) <= radius then
                count = count + 1
            end
        end

        if count >= (CFG.ZoneLimit.maxBanners or 10) then
            player:Notify(i18n('banners_too_many_here'))
            return
        end
    end

    local inv, record = findInventoryItem(player, tostring(stackKey), CFG.PrintedPaperItem or 'printed_paper')

    if not record then
        player:Notify(i18n('items_not_in_inventory'))
        return
    end

    local url = record.extra and record.extra.url

    if type(url) ~= 'string' or url == '' then
        player:Notify(i18n('invalid_input'))
        return
    end

    if not removeRecord(player, inv, record, 1) then
        player:Notify(i18n('generic_error'))
        return
    end

    local bannerId = nextId()
    local character = player:GetCharacter()

    local banner = {
        id = bannerId,
        characterId = character.id,
        accountId = player:GetAccountId(),
        pos = { x = pos.x, y = pos.y, z = pos.z },
        normal = { x = normal.x, y = normal.y, z = normal.z },
        size = size,
        url = url,
        createdAt = os.time(),
    }

    banners[bannerId] = banner
    usedIds[bannerId] = true

    DB.Set(COLLECTION, tostring(bannerId), banner)
    publish(banner)

    m:EmitClient('bannerAnimation', player.source, pos, normal)

    player:Notify(i18n('banners_placed'))
end)

m:OnNet('removeBanner', function(playerId, bannerId)
    local player = SEED.GetPlayer(playerId)
    local id = tonumber(bannerId)

    if not player or not id then
        return
    end

    id = math.tointeger(id)

    local banner = id and banners[id]

    if not banner then
        return
    end

    local character = player:GetCharacter()
    local owner = character and tostring(banner.characterId) == tostring(character.id)
    local staff = player:HasPermission('staff_remove_billboards')

    if not owner and not staff then
        return
    end

    banners[id] = nil
    usedIds[id] = nil
    DB.Delete(COLLECTION, tostring(id))
    unpublish(id)

    if not givePaperBack(player, banner.url) then
        player:Notify(i18n('inventory_full'))
    end

    player:Notify(i18n('banners_removed'))
end)

m:OnNet('getBannerOwner', function(playerId, bannerId)
    local player = SEED.GetPlayer(playerId)
    local id = tonumber(bannerId)

    if not player or not id or not player:HasPermission('staff_remove_billboards') then
        return
    end

    id = math.tointeger(id)
    local banner = id and banners[id]

    if not banner then
        return
    end

    local character = SEED.GetCharacter(banner.characterId)

    if not character then
        return
    end

    m:EmitClient('receivedBannerOwnerInfo', player.source, banner.accountId or character.accountId or '', character.firstname or '', character.lastname or '')
end)

m:OnStart(function()
    for id, banner in pairs(DB.All(COLLECTION)) do
        local numericId = tonumber(banner.id) or tonumber(id)

        if numericId then
            numericId = math.tointeger(numericId)
        end

        if numericId and type(banner.url) == 'string' and toVector3(banner.pos) then
            banner.id = numericId
            banners[numericId] = banner
            usedIds[numericId] = true
            publish(banner)
        end
    end

    watchItems()

    local loaded = 0

    if m.BannersSync and m.BannersSync.Count then
        loaded = m.BannersSync:Count()
    end

    IO.Debug(('banners: %d banner(s) loaded'):format(loaded))
end)

CreateThread(function()
    while true do
        Wait(10 * 60 * 1000)

        local now = os.time()

        for id, banner in pairs(banners) do
            if BANNER_TTL > 0 and now - (banner.createdAt or now) >= BANNER_TTL then
                banners[id] = nil
                usedIds[id] = nil
                DB.Delete(COLLECTION, tostring(id))
                unpublish(id)
            end
        end
    end
end)
