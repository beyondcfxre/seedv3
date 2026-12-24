--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-sync')

if not m then
    return
end

local strpack = string.pack
local strunpack = string.unpack
local tconcat = table.concat
local tinsert = table.insert
local sformat = string.format

local PROTOCOL_VERSION = m.PROTOCOL_VERSION or 1

local REV = 0
local SNAPSHOT_SEQ = 0
local SWAP_SEQ = 0

local readyPlayers = {}
local playerBuckets = {}
local playerGeneration = {}

local idToStr = {}
local strToId = {}
local nextStrId = 1

local function internString(value)
    local id = strToId[value]

    if id then
        return id
    end

    if nextStrId > 65535 then
        return 0
    end

    id = nextStrId
    nextStrId = nextStrId + 1
    strToId[value] = id
    idToStr[id] = value

    return id
end

local function attachServerChannel(channel)
    if channel.__serverAttached then
        return
    end

    channel.__serverAttached = true
    channel.records = {}
    channel.count = 0
    channel.bucketById = {}
    channel._pendingUpserts = {}
    channel._pendingRemoves = {}
    channel._bucketUpserts = {}
    channel._bucketRemoves = {}
    channel._lastSentAt = 0
    channel._forceFull = false

    function channel:Upsert(id, data, bucket)
        local key = tostring(id)

        if type(data) ~= 'table' then
            return self
        end

        if self.bucketed then
            bucket = math.floor(tonumber(bucket) or 0)

            local oldBucket = self.bucketById[key]
            if oldBucket and oldBucket ~= bucket then
                self._bucketRemoves[oldBucket] = self._bucketRemoves[oldBucket] or {}
                self._bucketRemoves[oldBucket][key] = true
            end

            self.bucketById[key] = bucket
        end

        if self.records[key] == nil then
            self.count = self.count + 1
        end

        self.records[key] = data
        self._pendingRemoves[key] = nil

        if self.bucketed then
            local b = self.bucketById[key] or 0
            self._bucketUpserts[b] = self._bucketUpserts[b] or {}
            self._bucketUpserts[b][key] = true
        else
            self._pendingUpserts[key] = true
        end

        return self
    end

    function channel:Remove(id)
        local key = tostring(id)

        if self.records[key] == nil then
            return self
        end

        self.records[key] = nil
        self.count = self.count - 1
        self._pendingUpserts[key] = nil

        if self.bucketed then
            local bucket = self.bucketById[key] or 0
            self._bucketUpserts[bucket] = self._bucketUpserts[bucket] or {}
            self._bucketUpserts[bucket][key] = nil

            self._bucketRemoves[bucket] = self._bucketRemoves[bucket] or {}
            self._bucketRemoves[bucket][key] = true
            self.bucketById[key] = nil
        else
            self._pendingRemoves[key] = true
        end

        return self
    end

    function channel:Get(id)
        return self.records[tostring(id)]
    end

    function channel:GetAll()
        return self.records
    end

    function channel:Count()
        return self.count
    end

    function channel:Clear()
        self.records = {}
        self.count = 0
        self.bucketById = {}
        self._pendingUpserts = {}
        self._pendingRemoves = {}
        self._bucketUpserts = {}
        self._bucketRemoves = {}

        return self
    end

    function channel:SetAll(records, bucket)
        self.records = {}
        self.count = 0
        self.bucketById = {}
        self._pendingUpserts = {}
        self._pendingRemoves = {}
        self._bucketUpserts = {}
        self._bucketRemoves = {}

        for key, record in pairs(records) do
            self:Upsert(key, record, bucket)
        end

        return self
    end

    function channel:GetBuckets()
        return self.bucketById
    end

    channel.Set = channel.Upsert
    channel.Add = channel.Upsert
    channel.Update = channel.Upsert
    channel.Delete = channel.Remove
    channel.GetRecord = channel.Get

    function channel:ForEach(fn)
        for key, record in pairs(self.records) do
            fn(key, record)
        end
    end

    function channel:GetNearby(coords, radius)
        local found = {}
        local posField = self.posField or 'pos'

        if not self.spatial then
            return self.records
        end

        for key, record in pairs(self.records) do
            local position = record[posField]

            if position and #(position - coords) <= radius then
                found[key] = record
            end
        end

        return found
    end
end

m._onChannelRegistered = attachServerChannel

for i = 1, m._channelCount do
    attachServerChannel(m._channelsById[i])
end

function m.Upsert(channelName, id, data, bucket)
    local channel = m._channelsByName[channelName]

    if not channel or not channel.__serverAttached then
        return false
    end

    channel:Upsert(id, data, bucket)
    return true
end

function m.Remove(channelName, id)
    local channel = m._channelsByName[channelName]

    if not channel or not channel.__serverAttached then
        return false
    end

    channel:Remove(id)
    return true
end

local function packId(id, channel)
    local idType = channel.idType

    if idType == 'u16' then
        return strpack('<I2', tonumber(id) or 0)
    elseif idType == 'u32' then
        return strpack('<I4', tonumber(id) or 0)
    end

    return strpack('<s2', tostring(id))
end

local function encodeRecord(channel, id, record, newStrings)
    local strIds = nil

    if channel.codec.hasInternStrings then
        strIds = {}

        for i = 1, #channel.codec.internFields do
            local field = channel.codec.internFields[i]
            local value = record[field]

            if type(value) == 'string' and value ~= '' then
                local previous = strToId[value]

                if previous then
                    strIds[field] = previous
                else
                    local strId = internString(value)
                    if strId ~= 0 then
                        newStrings[strId] = true
                    end
                    strIds[field] = strId
                end
            else
                strIds[field] = 0
            end
        end
    end

    local wireId = id
    if channel.idType ~= 'str' then
        wireId = tonumber(id) or 0
    end

    local ok, packed = pcall(channel.codec.encode, wireId, record, strIds)

    if not ok then
        IO.Warn(('[world-sync] Failed to encode %s/%s: %s'):format(channel.name, tostring(id), tostring(packed)))
        return nil
    end

    return packed
end

local function packNewStrings(newStrings)
    local strings, count = {}, 0

    for strId in pairs(newStrings) do
        count = count + 1
        strings[count] = strId
    end

    table.sort(strings)

    local parts = { strpack('<I2', count) }

    for i = 1, count do
        parts[#parts + 1] = strpack('<I2s2', strings[i], idToStr[strings[i]] or '')
    end

    return tconcat(parts)
end

local function buildChannelSection(channel, ids, newStrings, bucketFilter)
    local upserts, removes = {}, {}

    if channel.bucketed and bucketFilter ~= nil then
        local bucketUpserts = channel._bucketUpserts[bucketFilter]

        if bucketUpserts then
            for key in pairs(bucketUpserts) do
                local record = channel.records[key]

                if record and (channel.bucketById[key] or 0) == bucketFilter then
                    local packed = encodeRecord(channel, key, record, newStrings)
                    if packed then
                        upserts[#upserts + 1] = packed
                    end
                end
            end
        end

        local bucketRemoves = channel._bucketRemoves[bucketFilter]

        if bucketRemoves then
            for key in pairs(bucketRemoves) do
                removes[#removes + 1] = packId(key, channel)
            end
        end

        return upserts, removes
    end

    for key in pairs(ids) do
        local record = channel.records[key]

        if record then
            local packed = encodeRecord(channel, key, record, newStrings)
            if packed then
                upserts[#upserts + 1] = packed
            end
        end
    end

    return upserts, removes
end

local function buildDeltaFrame(sections, rev)
    local newStrings = {}
    local encodedSections = {}

    for i = 1, #sections do
        local section = sections[i]
        local payloads = {}
        local removes = {}

        for j = 1, #section.records do
            local key = section.records[j]
            local record = section.channel.records[key]

            if record and (section.bucket == nil or (section.channel.bucketById[key] or 0) == section.bucket) then
                local packed = encodeRecord(section.channel, key, record, newStrings)
                if packed then
                    payloads[#payloads + 1] = packed
                end
            end
        end

        for j = 1, #section.removes do
            removes[#removes + 1] = packId(section.removes[j], section.channel)
        end

        if #payloads > 0 or #removes > 0 then
            encodedSections[#encodedSections + 1] = {
                channel = section.channel,
                payloads = payloads,
                removes = removes,
            }
        end
    end

    if #encodedSections == 0 then
        return nil
    end

    local stringBlock = packNewStrings(newStrings)
    local parts = { strpack('<I4', rev) .. stringBlock, strpack('<B', #encodedSections) }

    for i = 1, #encodedSections do
        local section = encodedSections[i]
        parts[#parts + 1] = strpack('<BI2I2', section.channel.id, #section.payloads, #section.removes)

        for j = 1, #section.payloads do
            parts[#parts + 1] = section.payloads[j]
        end

        for j = 1, #section.removes do
            parts[#parts + 1] = section.removes[j]
        end
    end

    return tconcat(parts)
end

local function packStringTable()
    local ids, count = {}, 0

    for strId in pairs(idToStr) do
        count = count + 1
        ids[count] = strId
    end

    table.sort(ids)

    local parts = { strpack('<I2', count) }

    for i = 1, count do
        parts[#parts + 1] = strpack('<I2s2', ids[i], idToStr[ids[i]])
    end

    return tconcat(parts)
end

local function encodeChannelSnapshot(channel, bucketFilter, newStrings)
    local encoded = {}

    for key, record in pairs(channel.records) do
        if not channel.bucketed or (channel.bucketById[key] or 0) == (bucketFilter or 0) then
            local packed = encodeRecord(channel, key, record, newStrings)
            if packed then
                encoded[#encoded + 1] = packed
            end
        end
    end

    return encoded
end

local function buildSnapshotBlob(bucket, snapshot)
    local newStrings = {}
    local channelBlobs = {}
    local manifest = {}

    for i = 1, m._channelCount do
        local channel = m._channelsById[i]
        local records = encodeChannelSnapshot(channel, bucket, newStrings)

        if snapshot then
            manifest[#manifest + 1] = strpack('<Bs1', channel.id, channel.name)
        end

        channelBlobs[#channelBlobs + 1] = {
            channel = channel,
            records = records,
        }
    end

    local header

    if snapshot then
        header = strpack('<BI4I4B', PROTOCOL_VERSION, REV, bucket, #manifest)

        local parts = { header }

        for i = 1, #manifest do
            parts[#parts + 1] = manifest[i]
        end

        for i = 1, #channelBlobs do
        end

        parts[#parts + 1] = packStringTable()
        parts[#parts + 1] = strpack('<B', #channelBlobs)

        for i = 1, #channelBlobs do
            local entry = channelBlobs[i]
            local records = entry.records
            local payload = tconcat(records)

            parts[#parts + 1] = strpack('<BI4I4', entry.channel.id, #records, #payload)
            parts[#parts + 1] = payload
        end

        return tconcat(parts)
    end

    local parts = {
        strpack('<I4I4I4I2', SWAP_SEQ, REV, bucket, 0),
    }

    parts[1] = strpack('<I4I4I4', SWAP_SEQ, REV, bucket)
    parts[#parts + 1] = packStringTable()

    local written = 0
    local body = {}

    for i = 1, #channelBlobs do
        local entry = channelBlobs[i]

        if entry.channel.bucketed then
            written = written + 1
            local payload = tconcat(entry.records)
            body[#body + 1] = strpack('<BI4I4', entry.channel.id, #entry.records, #payload) .. payload
        end
    end

    parts[#parts + 1] = strpack('<B', written)
    parts[#parts + 1] = tconcat(body)

    return tconcat(parts)
end

local function broadcastGlobal(frame)
    for playerId in pairs(readyPlayers) do
        m:EmitClient('d', playerId, frame)
    end
end

local function broadcastBucket(bucket, frame)
    for playerId in pairs(readyPlayers) do
        if (playerBuckets[playerId] or 0) == bucket then
            m:EmitClient('b', playerId, bucket, frame)
        end
    end
end

local function sendSnapshot(playerId, clientGen)
    SNAPSHOT_SEQ = SNAPSHOT_SEQ + 1
    local seq = SNAPSHOT_SEQ
    local bucket = playerBuckets[playerId] or 0

    m:EmitClient('s_begin', playerId, seq, 0, REV, clientGen)

    local blob = buildSnapshotBlob(bucket, true)

    if #blob < 64000 then
        m:EmitClient('s', playerId, blob, seq, clientGen)
    else
        m:EmitLatentClient('s', playerId, 256 * 1024, blob, seq, clientGen)
    end
end

local function sendBucketSwap(playerId, bucket)
    SWAP_SEQ = SWAP_SEQ + 1
    local swapSeq = SWAP_SEQ

    m:EmitClient('bs_begin', playerId, swapSeq, bucket, REV)

    local blob = buildSnapshotBlob(bucket, false)

    if #blob < 64000 then
        m:EmitClient('bs', playerId, blob)
    else
        m:EmitLatentClient('bs', playerId, 256 * 1024, blob)
    end
end

local function pendingKeys(channel)
    local keys = {}

    for key in pairs(channel._pendingUpserts) do
        keys[#keys + 1] = key
    end

    return keys
end

CreateThread(function()
    local now = GetGameTimer()

    while true do
        Wait(100)
        now = GetGameTimer()

        local globalSections = {}

        for i = 1, m._channelCount do
            local channel = m._channelsById[i]

            if now - channel._lastSentAt >= channel.intervalMs then
                if channel.bucketed then
                    for bucket in pairs(channel._bucketUpserts) do
                    end

                    local buckets = {}

                    for bucket in pairs(channel._bucketUpserts) do
                        buckets[bucket] = true
                    end

                    for bucket in pairs(channel._bucketRemoves) do
                        buckets[bucket] = true
                    end

                    for bucket in pairs(buckets) do
                        local upserts = channel._bucketUpserts[bucket] or {}
                        local removes = channel._bucketRemoves[bucket] or {}

                        if next(upserts) or next(removes) then
                            local section = { channel = channel, bucket = bucket, records = {}, removes = {} }

                            for key in pairs(upserts) do
                                section.records[#section.records + 1] = key
                            end

                            for key in pairs(removes) do
                                section.removes[#section.removes + 1] = key
                            end

                            local frame = buildDeltaFrame({ section }, REV + 1)

                            if frame then
                                REV = REV + 1
                                broadcastBucket(bucket, frame)

                                channel._bucketUpserts[bucket] = {}
                                channel._bucketRemoves[bucket] = {}
                            end
                        end
                    end
                else
                    local upserts = channel._pendingUpserts
                    local removes = channel._pendingRemoves

                    if next(upserts) or next(removes) then
                        local section = { channel = channel, records = pendingKeys(channel), removes = {} }

                        for key in pairs(removes) do
                            section.removes[#section.removes + 1] = key
                        end

                        globalSections[#globalSections + 1] = section
                    end
                end

                if #globalSections > 0 or channel.bucketed then
                    channel._lastSentAt = now
                end
            end
        end

        if #globalSections > 0 then
            local frame = buildDeltaFrame(globalSections, REV + 1)

            if frame then
                REV = REV + 1
                broadcastGlobal(frame)

                for i = 1, #globalSections do
                    local channel = globalSections[i].channel
                    channel._pendingUpserts = {}
                    channel._pendingRemoves = {}
                    channel._lastSentAt = now
                end
            end
        end
    end
end)

local function currentBucket(playerId)
    if not GetPlayerRoutingBucket then
        return 0
    end

    local ok, bucket = pcall(GetPlayerRoutingBucket, playerId)
    return ok and tonumber(bucket) or 0
end

CreateThread(function()
    while true do
        Wait(500)

        for playerId in pairs(readyPlayers) do
            local bucket = currentBucket(playerId)
            local previous = playerBuckets[playerId]

            if previous == nil then
                playerBuckets[playerId] = bucket
            elseif previous ~= bucket then
                playerBuckets[playerId] = bucket
                sendBucketSwap(playerId, bucket)
            end
        end
    end
end)

local READY_COOLDOWN_MS <const> = 10000
local snapshotAskedAt = {}

local function snapshotAllowed(playerId)
    local now = GetGameTimer()

    if snapshotAskedAt[playerId] and now - snapshotAskedAt[playerId] < READY_COOLDOWN_MS then
        return false
    end

    snapshotAskedAt[playerId] = now
    return true
end

m:OnNet('ready', function(playerId, clientGen)
    if not snapshotAllowed(playerId) then
        return
    end

    if type(clientGen) ~= 'number' then
        clientGen = nil
    end

    if clientGen then
        playerGeneration[playerId] = clientGen
    end

    playerBuckets[playerId] = currentBucket(playerId)
    readyPlayers[playerId] = true

    sendSnapshot(playerId, clientGen)
end)

m:OnNet('resync', function(playerId, clientGen)
    if not readyPlayers[playerId] or not snapshotAllowed(playerId) then
        return
    end

    playerBuckets[playerId] = currentBucket(playerId)
    sendSnapshot(playerId, type(clientGen) == 'number' and clientGen or nil)
end)

AddEventHandler('playerDropped', function()
    local src = source
    readyPlayers[src] = nil
    playerBuckets[src] = nil
    playerGeneration[src] = nil
    snapshotAskedAt[src] = nil
end)

m:OnStart(function()
    IO.Debug(('world-sync: %d channels, protocol %d'):format(m._channelCount, PROTOCOL_VERSION))
end)
