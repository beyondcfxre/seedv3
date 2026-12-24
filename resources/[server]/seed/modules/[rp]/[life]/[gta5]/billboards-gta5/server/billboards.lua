--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('billboards-gta5')

if not m then
    return
end

local CFG = m:CFG() or {}

local COLLECTION <const> = 'billboards'
local SETTINGS_COLLECTION <const> = 'settings'
local SETTINGS_ID <const> = 'billboards'

local MAX_URL_LENGTH <const> = 512

m.Catalog = {}
local byId = {}

m.Settings = nil

local function toVector3(pos)
    if type(pos) == 'vector3' then
        return pos
    end

    if type(pos) ~= 'table' then
        return nil
    end

    local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)

    if not x or not y or not z then
        return nil
    end

    if x ~= x or y ~= y or z ~= z then
        return nil
    end

    return vector3(x, y, z)
end

local function faceCount(model)
    local modelCfg = type(model) == 'string' and CFG.models and CFG.models[model]
    return modelCfg and modelCfg.faces and #modelCfg.faces or 1
end

local function activeReservation(bb)
    local reservation = bb.reservation

    if type(reservation) ~= 'table' then
        return nil
    end

    if (reservation.ttl or 0) <= os.time() then
        return nil
    end

    return reservation
end

function m.ValidateImageUrl(url)
    if type(url) ~= 'string' then
        return nil
    end

    url = Utils.String.Trim(url)

    if #url < 12 or #url > MAX_URL_LENGTH or url:sub(1, 8) ~= 'https://' then
        return nil
    end

    if url:find('[%s%c<>"\'`\\]') then
        return nil
    end

    local host = url:sub(9):match('^([%w%.%-]+)/')

    if not host or not host:find('%.%a[%w%-]*$') then
        return nil
    end

    return url
end

function m.LoadSettings()
    local saved = DB.Get(SETTINGS_COLLECTION, SETTINGS_ID) or {}
    local maxDays = tonumber(saved.maxReservationDays)

    m.Settings = {
        pricePerFacePerDay = math.max(0, math.floor(tonumber(saved.pricePerFacePerDay) or CFG.pricePerFacePerDay or 1000)),
        maxReservationDays = math.max(1, math.floor(maxDays or CFG.maxReservationDays or 7)),
    }

    return m.Settings
end

function m.UpdateSettings(patch)
    if type(patch) ~= 'table' then
        return false, 0x3
    end

    local settings = m.Settings or m.LoadSettings()
    local changed = false

    if patch.pricePerFacePerDay ~= nil then
        local price = Utils.ValidateInteger(patch.pricePerFacePerDay, 0, 1000000000)

        if not price then
            return false, 0x3
        end

        settings.pricePerFacePerDay = price
        changed = true
    end

    if patch.maxReservationDays ~= nil then
        local days = Utils.ValidateInteger(patch.maxReservationDays, 1, 365)

        if not days then
            return false, 0x3
        end

        settings.maxReservationDays = days
        changed = true
    end

    if changed then
        DB.Set(SETTINGS_COLLECTION, SETTINGS_ID, settings)
    end

    return true
end

local function syncRecord(bb)
    local reservation = activeReservation(bb)

    if not reservation then
        return nil
    end

    local pos = toVector3(bb.pos)

    if not pos then
        return nil
    end

    return {
        pos = pos,
        heading = tonumber(bb.heading) or 0.0,
        model = bb.model,
        url = reservation.url,
        billboardId = tostring(bb.id),
        ttl = math.floor(reservation.ttl),
    }
end

function m.SyncBillboard(bb)
    if not m.BillboardsSync or not m.BillboardsSync.Upsert then
        return
    end

    local netId = tonumber(bb.netId)

    if not netId then
        return
    end

    netId = math.tointeger(netId)

    if not netId or netId <= 0 then
        return
    end

    local record = syncRecord(bb)

    if record then
        m.BillboardsSync:Upsert(netId, record)
    else
        m.BillboardsSync:Remove(netId)
    end
end

function m.GetBillboard(id)
    return id and byId[tostring(id)] or nil
end

function m.GetCatalog()
    local catalog = {}

    for _, bb in pairs(byId) do
        local pos = toVector3(bb.pos)

        if pos then
            local reservation = activeReservation(bb)

            catalog[#catalog + 1] = {
                id = bb.id,
                model = bb.model,
                pos = pos,
                preview = reservation and reservation.url or bb.preview,
                reservation = reservation and {
                    url = reservation.url,
                    ttl = reservation.ttl,
                } or nil,
            }
        end
    end

    table.sort(catalog, function(a, b)
        return tostring(a.id) < tostring(b.id)
    end)

    return catalog
end

function m.RegisterBillboard(def)
    if type(def) ~= 'table' or type(def.model) ~= 'string' or def.model == '' then
        return nil
    end

    local pos = toVector3(def.pos)

    if not pos then
        return nil
    end

    local id = def.id and tostring(def.id) or DB.GenerateId()
    local existing = byId[id]

    local bb = {
        id = id,
        netId = tonumber(def.netId) or (existing and existing.netId) or nil,
        model = def.model:sub(1, 64),
        pos = { x = pos.x, y = pos.y, z = pos.z },
        heading = math.floor(tonumber(def.heading) or 0.0),
        preview = def.preview,
        reservation = existing and existing.reservation or nil,
        updatedAt = os.time(),
    }

    byId[id] = bb
    m.Catalog[id] = bb
    DB.Set(COLLECTION, id, bb)
    m.SyncBillboard(bb)

    return bb
end

function m.SetBillboardNetId(id, netId)
    local bb = m.GetBillboard(id)

    if not bb then
        return false
    end

    local value = tonumber(netId)

    if value then
        value = math.tointeger(value)

        if not value or value <= 0 then
            return false
        end
    end

    bb.netId = value
    DB.Set(COLLECTION, id, bb)
    m.SyncBillboard(bb)

    return true
end

function m.Load()
    m.LoadSettings()

    for id, document in pairs(DB.All(COLLECTION)) do
        local pos = toVector3(document.pos)

        if pos and type(document.model) == 'string' then
            document.id = document.id or id
            byId[tostring(document.id)] = document
            m.Catalog[tostring(document.id)] = document
        end
    end

    local raw = LoadResourceFile(CURRENT_RESOURCE, 'modules/[rp]/[life]/[gta5]/billboards-gta5/data/billboards.json')

    if raw then
        local ok, decoded = pcall(json.decode, raw)

        if ok and type(decoded) == 'table' then
            for i = 1, #decoded do
                local def = decoded[i]

                if not byId[tostring(def.id or '')] then
                    m.RegisterBillboard(def)
                end
            end
        end
    end

    for _, bb in pairs(byId) do
        if activeReservation(bb) then
            m.SyncBillboard(bb)
        end
    end

    IO.Debug(('billboards: %d catalogue entries loaded'):format(#m.GetCatalog()))
end

local function canManage(player, jobId)
    local society = Modules.Get('society')

    if society and jobId and society.Can then
        local ok, allowed = pcall(society.Can, player, jobId, E.SGPermissions.MANAGE_BILLBOARDS)

        if ok and allowed then
            return true, true
        end
    end

    return player:HasPermission('manage_billboards') or player:HasPermission('staff_remove_billboards'), false
end

local function charge(player, jobId, price)
    if price <= 0 then
        return true
    end

    local society = Modules.Get('society')

    if society and jobId and society.GetSociety and society.GetSociety(jobId) then
        return society.RemoveTreasury(jobId, price, 'billboard_reservation') == true
    end

    return player:RemoveCurrency('cash', price, 'billboard_reservation')
end

local reserving = {}

function m.Reserve(id, days, url, jobId, player)
    local bb = m.GetBillboard(id)

    if not bb or not player then
        return false, 0x1
    end

    local allowed, viaSociety = canManage(player, jobId)

    if not allowed then
        return false, 0x2
    end

    local settings = m.Settings or m.LoadSettings()
    local cleanUrl = m.ValidateImageUrl(url)
    local cleanDays = Utils.ValidateInteger(days, 1, settings.maxReservationDays)

    if not cleanUrl or not cleanDays then
        return false, 0x3
    end

    if activeReservation(bb) or reserving[bb.id] then
        return false, 0x1
    end

    local price = math.floor(settings.pricePerFacePerDay * faceCount(bb.model) * cleanDays)

    reserving[bb.id] = true

    local charged = charge(player, viaSociety and jobId or nil, price)

    reserving[bb.id] = nil

    if not charged then
        return false, 0x1
    end

    bb.reservation = {
        url = cleanUrl,
        ttl = os.time() + cleanDays * 24 * 60 * 60,
        days = cleanDays,
        jobId = jobId,
        price = price,
        by = player:GetCharacterId(),
        createdAt = os.time(),
    }

    DB.Set(COLLECTION, bb.id, bb)
    m.SyncBillboard(bb)

    SEED.Emit('billboard:reserved', bb, player, bb.reservation)

    return true
end

function m.DeleteReservation(id, player, asStaff)
    local bb = m.GetBillboard(id)

    if not bb or not player or not bb.reservation then
        return false
    end

    local owner = tostring(bb.reservation.by) == tostring(player:GetCharacterId())
    local staff = asStaff and player:HasPermission('staff_remove_billboards')

    if not owner and not staff then
        return false
    end

    bb.reservation = nil
    DB.Set(COLLECTION, bb.id, bb)
    m.SyncBillboard(bb)

    SEED.Emit('billboard:reservationDeleted', bb, player, asStaff == true)

    return true
end

CreateThread(function()
    while true do
        Wait(60 * 1000)

        local now = os.time()

        for _, bb in pairs(byId) do
            if bb.reservation and (bb.reservation.ttl or 0) <= now then
                bb.reservation = nil
                DB.Set(COLLECTION, bb.id, bb)
                m.SyncBillboard(bb)
            end
        end
    end
end)

exports('addBillboard', m.RegisterBillboard)
exports('getBillboard', m.GetBillboard)
exports('getBillboards', m.GetCatalog)
