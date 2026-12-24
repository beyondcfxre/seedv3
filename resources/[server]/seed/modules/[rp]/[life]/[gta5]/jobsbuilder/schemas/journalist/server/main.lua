--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('journalist')

local SCHEMA <const> = 'journalist'
local SCHEDULES <const> = 'journalist_schedules'
local DAY <const> = 86400

local function cfg()
    return s:Get('cfg') or {}
end

local function societyMod()
    return Modules.Get('society')
end

local function journalistOf(playerId, jobId)
    local player = SEED.GetPlayer(playerId)
    local entry, society = player and m.CheckJob(player, jobId, SCHEMA, true)

    if not entry then
        return nil
    end

    return player, society
end

local function isImageUrl(value)
    return value == nil or (type(value) == 'string' and #value < 500 and value:match('^https://') ~= nil)
end

local function societyInfo(id)
    local society = id and societyMod() and societyMod().GetSociety(id)
    return society and { id = society.id, name = society.name, logo = society.logoUrl } or nil
end

local lastNews = {}

local function broadcast(jobId, society, title, description, bigNews)
    local c = cfg()

    if type(title) ~= 'string' or type(description) ~= 'string' or #title < 1 or #description < 1 then
        return 0x1
    end

    title = title:sub(1, c.AnnounceTitleMaxChars or 50)
    description = description:sub(1, c.AnnounceMaxChars or 150)

    local payload = nil

    if bigNews then
        if type(bigNews) ~= 'table' or not isImageUrl(bigNews.image) then
            return 0x3
        end

        local brand = societyInfo(bigNews.societyId)
        if not brand then
            return 0x1
        end

        local coords = bigNews.coords
        if coords ~= nil and (type(coords) ~= 'vector3' and type(coords) ~= 'table') then
            coords = nil
        end

        payload = {
            image = bigNews.image,
            imageCrop = type(bigNews.imageCrop) == 'table' and bigNews.imageCrop or nil,
            time = type(bigNews.time) == 'string' and bigNews.time:sub(1, 5) or os.date('%H:%M'),
            coords = coords and vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0) or nil,
            brandName = brand.name,
            logo = brand.logo,
        }
    end

    m:EmitClient('journalist:receiveBreakingNews', -1, title, description, society and society.logoUrl or nil, payload)
    return nil
end

m:OnNetCb('journalist:sendBreakingNews', function(playerId, reply, jobId, title, description, bigNews)
    local player, society = journalistOf(playerId, jobId)
    if not player then
        return reply(0x1)
    end

    local c = cfg()
    local now = GetGameTimer()
    local last = lastNews[jobId] or {}
    local delay = bigNews and (c.BigNewsDelayPerJob or 300000) or (c.NewsDelayPerJob or 10000)
    local lastAt = bigNews and last.big or last.small

    if lastAt and now - lastAt < delay then
        return reply(0x2, delay - (now - lastAt))
    end

    local err = broadcast(jobId, society, title, description, bigNews)
    if err then
        return reply(err)
    end

    if bigNews then
        last.big = now
    else
        last.small = now
    end

    lastNews[jobId] = last
    reply(nil)
end)

m:OnNetCb('journalist:getSocieties', function(playerId, reply, jobId)
    if not journalistOf(playerId, jobId) then
        return reply({})
    end

    local list = {}

    for _, society in pairs(societyMod() and societyMod().GetAllSocieties() or {}) do
        if society.type == 'job' then
            list[#list + 1] = { id = society.id, name = society.name, logo = society.logoUrl }
        end
    end

    table.sort(list, function(a, b)
        return tostring(a.name) < tostring(b.name)
    end)

    reply(list)
end)

local function nowInfo()
    local now = os.time()
    local t = os.date('*t', now)
    return now, t.hour * 60 + t.min, t.sec
end

local function limits()
    local c = cfg()

    return {
        minInterval = c.ScheduleMinIntervalSeconds or 60,
        bigMinInterval = math.floor((c.BigNewsDelayPerJob or 300000) / 1000),
        maxPassages = c.ScheduleMaxPassages or 24,
        maxDays = c.ScheduleMaxDays or 7,
    }
end

local function schedulesOf(jobId)
    local list = {}

    for _, item in pairs(DB.Find(SCHEDULES, { societyId = jobId }) or {}) do
        list[#list + 1] = item
    end

    table.sort(list, function(a, b)
        return (a.startAt or 0) < (b.startAt or 0)
    end)

    return list
end

local function passageAt(item, k)
    return item.dayStarts[math.floor(k / item.count) + 1] + (k % item.count) * (item.interval or 0)
end

m:OnNetCb('journalist:getSchedules', function(playerId, reply, jobId)
    if not journalistOf(playerId, jobId) then
        return reply(nil)
    end

    local now, minute, second = nowInfo()

    reply({ items = schedulesOf(jobId), now = now, nowMinute = minute, nowSecond = second, limits = limits() })
end)

m:OnNetCb('journalist:saveSchedule', function(playerId, reply, jobId, scheduleId, schedule)
    local player = journalistOf(playerId, jobId)
    if not player or type(schedule) ~= 'table' then
        return reply(0x1)
    end

    local lim = limits()
    local c = cfg()

    local title = type(schedule.title) == 'string' and schedule.title:sub(1, c.AnnounceTitleMaxChars or 50) or ''
    local description = type(schedule.description) == 'string' and schedule.description:sub(1, c.AnnounceMaxChars or 150) or ''
    local dayOffset = math.floor(tonumber(schedule.dayOffset) or 0)
    local days = math.floor(tonumber(schedule.days) or 1)
    local startMinute = math.floor(tonumber(schedule.startMinute) or 0)
    local count = math.floor(tonumber(schedule.count) or 1)
    local interval = math.floor(tonumber(schedule.interval) or 0)

    if #title < 1 or #description < 1 or not (dayOffset >= 0 and dayOffset < lim.maxDays and days >= 1 and dayOffset + days <= lim.maxDays
        and startMinute >= 0 and startMinute < 1440 and count >= 1 and count * days <= lim.maxPassages) then
        return reply(0x7)
    end

    if count > 1 and not (interval >= lim.minInterval and interval <= DAY) then
        return reply(0x7)
    end

    local bigNews = schedule.bigNews

    if bigNews then
        if count > 1 and interval < lim.bigMinInterval then
            return reply(0x9, math.ceil(lim.bigMinInterval / 60))
        end

        if type(bigNews) ~= 'table' or not isImageUrl(bigNews.image) or not societyInfo(bigNews.societyId) then
            return reply(0x3)
        end
    end

    local now, minute = nowInfo()
    local startAt = now + ((dayOffset * 1440 + startMinute) - minute) * 60 - (os.date('*t', now).sec)

    local existing = scheduleId and DB.Get(SCHEDULES, scheduleId)
    if scheduleId and (not existing or existing.societyId ~= jobId) then
        return reply(0x8)
    end

    if not existing and #schedulesOf(jobId) >= 50 then
        return reply(0x7)
    end

    if not existing or (existing.sent or 0) == 0 then
        if startAt < now - 30 then
            return reply(0x6)
        end
    end

    for _, other in ipairs(schedulesOf(jobId)) do
        if other.id ~= scheduleId and not other.doneAt and other.dayOffset == dayOffset and other.startMinute == startMinute then
            local nextMinute = startMinute + 5
            return reply(0xA, { dayOffset = dayOffset, minute = startMinute, gap = 300, suggestion = { dayOffset = dayOffset + math.floor(nextMinute / 1440), startMinute = nextMinute % 1440 } })
        end
    end

    local dayStarts = {}
    for i = 0, days - 1 do
        dayStarts[#dayStarts + 1] = startAt + i * DAY
    end

    local brand = bigNews and societyInfo(bigNews.societyId)

    local item = {
        id = existing and existing.id or DB.GenerateId(),
        societyId = jobId,
        author = existing and existing.author or m.FullName(player),
        title = title,
        description = description,
        dayOffset = dayOffset,
        days = days,
        startMinute = startMinute,
        count = count,
        interval = count > 1 and interval or 0,
        startAt = startAt,
        endAt = dayStarts[#dayStarts] + (count > 1 and (count - 1) * interval or 0),
        dayStarts = dayStarts,
        sent = existing and existing.sent or 0,
        bigNews = bigNews and {
            societyId = bigNews.societyId,
            image = bigNews.image,
            imageCrop = bigNews.imageCrop,
            coords = bigNews.coords and { x = bigNews.coords.x, y = bigNews.coords.y, z = bigNews.coords.z } or nil,
            societyName = brand and brand.name,
            societyLogo = brand and brand.logo,
        } or nil,
    }

    DB.Set(SCHEDULES, item.id, item)
    reply(nil, item)
end)

m:OnNetCb('journalist:cancelSchedule', function(playerId, reply, jobId, scheduleId)
    if not journalistOf(playerId, jobId) then
        return reply(0x1)
    end

    local item = type(scheduleId) == 'string' and DB.Get(SCHEDULES, scheduleId)
    if not item or item.societyId ~= jobId then
        return reply(0x8)
    end

    DB.Delete(SCHEDULES, scheduleId)
    reply(nil)
end)

CreateThread(function()
    while not DB.IsReady() do
        Wait(1000)
    end

    while true do
        Wait(15000)

        local now = os.time()
        local tolerance = cfg().ScheduleMissedToleranceSeconds or 120

        for id, item in pairs(DB.All(SCHEDULES) or {}) do
            if not item.doneAt and type(item.dayStarts) == 'table' and (item.count or 0) > 0 then
                local total = item.count * #item.dayStarts
                local changed = false

                while (item.sent or 0) < total and passageAt(item, item.sent or 0) <= now do
                    local at = passageAt(item, item.sent or 0)
                    item.sent = (item.sent or 0) + 1
                    changed = true

                    if now - at <= tolerance then
                        local society = societyMod() and societyMod().GetSociety(item.societyId)
                        local big = item.bigNews and {
                            societyId = item.bigNews.societyId,
                            image = item.bigNews.image,
                            imageCrop = item.bigNews.imageCrop,
                            coords = item.bigNews.coords,
                        } or nil

                        broadcast(item.societyId, society, item.title, item.description, big)
                    end
                end

                if (item.sent or 0) >= total then
                    item.doneAt = now
                    changed = true
                end

                if changed then
                    DB.Set(SCHEDULES, id, item)
                end
            elseif item.doneAt and now - item.doneAt > 7 * DAY then
                DB.Delete(SCHEDULES, id)
            end
        end
    end
end)

local cameras = {}

local function countCameras(jobId)
    local count = 0

    for _, cam in pairs(cameras) do
        if cam.societyId == jobId then
            count = count + 1
        end
    end

    return count
end

m:OnNetCb('journalist:deployCamera', function(playerId, reply, jobId)
    local player = journalistOf(playerId, jobId)
    if not player then
        return reply(0x1)
    end

    if countCameras(jobId) >= (cfg().MaxCamsPerJob or 9) then
        return reply(0x1)
    end

    local ped = GetPlayerPed(playerId)
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local forward = vector3(-math.sin(math.rad(heading)), math.cos(math.rad(heading)), 0.0)
    local at = coords + forward * 1.0

    local model = cfg().CamObjectModel or `prop_tv_cam_02`
    model = type(model) == 'string' and joaat(model) or model
    local object = CreateObjectNoOffset(model, at.x, at.y, at.z - 1.0, true, true, false)

    local timeout = GetGameTimer() + 3000
    while not DoesEntityExist(object) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not DoesEntityExist(object) then
        return reply(0x1)
    end

    SetEntityHeading(object, heading)
    FreezeEntityPosition(object, true)

    local netId = NetworkGetNetworkIdFromEntity(object)
    cameras[netId] = { societyId = jobId, owner = playerId }
    Entity(object).state:set('journalistCam', jobId, true)

    reply(nil)
end)

m:OnNetCb('journalist:deleteCamera', function(playerId, reply, netId)
    netId = tonumber(netId)
    local cam = netId and cameras[netId]
    local player = SEED.GetPlayer(playerId)

    if not cam or not player or not m.GetMembership(player, cam.societyId) then
        return reply(0x1)
    end

    local object = NetworkGetEntityFromNetworkId(netId)
    if object ~= 0 and DoesEntityExist(object) then
        DeleteEntity(object)
    end

    cameras[netId] = nil
    reply(nil)
end)

m:OnNet('journalist:spawnHelicopter', function(playerId, jobId)
    local player = journalistOf(playerId, jobId)
    if player then
        m.SpawnJobHelicopter(player, jobId, `frogger`, 'NEWS')
    end
end)

IO.Info('jobsbuilder: journalist server ready')
