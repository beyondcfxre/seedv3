--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-sync')

local strunpack = string.unpack
local pairs = pairs
local next = next
local type = type

local getSectorIdFromCoords <const> = Sectorization.GetSectorIdFromCoords
local getNearbySectors <const> = Sectorization.GetNearbySectors

local SNAPSHOT_DECODE_CHUNK <const> = 500

local idToStr = {}
local idToStrRev = {}
local wireIdToChannel = {}
local sectorBlocks = {}

local snapshotApplied = false
local moduleStopped = false
local startGen = 0
local minAcceptedSeq = 0
local snapshotGen = 0
local appliedRev = 0
local currentBucket = 0
local appliedSnapSeq = 0
local appliedSwapSeq = 0
local appliedSwapRev = 0
local appliedBucketRev = 0
local pendingSwapSeq = 0
local pendingSwapBucket = nil
local pendingSwapRev = 0
local pendingSnapSeq = 0
local pendingSnapRev = 0

local pendingDeltas = {}
local pendingSnapDeltas = {}
local pendingSnapBucketDeltas = {}
local MAX_PENDING_SNAP_DELTAS <const> = 256
local pendingBucketDeltas = {}
local pendingBucket0Deltas = {}
local MAX_PENDING_BUCKET_DELTAS <const> = 64

local function pushPendingBucket0Delta(rev, frame)
    if rev <= pendingSwapRev or #pendingBucket0Deltas >= MAX_PENDING_BUCKET_DELTAS then
        return
    end
    for i = #pendingBucket0Deltas, 1, -1 do
        if pendingBucket0Deltas[i].rev == rev then
            return
        end
    end
    pendingBucket0Deltas[#pendingBucket0Deltas + 1] = { rev = rev, frame = frame }
end
local pendingBucketSwap = nil
local pendingBucketSwapSeq = 0

function m.IsSnapshotApplied()
    return snapshotApplied
end

local function getSectorBlock(sectorId)
    local block = sectorBlocks[sectorId]
    if not block then
        block = getNearbySectors(sectorId)
        block[#block + 1] = sectorId
        sectorBlocks[sectorId] = block
    end
    return block
end

local function indexSpatial(ch, id, rec)
    local pos = rec[ch.posField]
    if not pos then
        return
    end

    local newSectorId = getSectorIdFromCoords(pos)
    local oldSectorId = ch.sectorById[id]

    if oldSectorId and oldSectorId ~= newSectorId then
        local oldSector = ch.bySector[oldSectorId]
        if oldSector then
            oldSector[id] = nil
            if next(oldSector) == nil then
                ch.bySector[oldSectorId] = nil
            end
        end
    end

    local sector = ch.bySector[newSectorId]
    if not sector then
        sector = {}
        ch.bySector[newSectorId] = sector
    end

    sector[id] = rec
    ch.sectorById[id] = newSectorId
end

local function unindexSpatial(ch, id)
    local sectorId = ch.sectorById[id]
    if not sectorId then
        return
    end

    local sector = ch.bySector[sectorId]
    if sector then
        sector[id] = nil
        if next(sector) == nil then
            ch.bySector[sectorId] = nil
        end
    end

    ch.sectorById[id] = nil
end

local function applyUpsert(ch, id, rec, isSnapshot)
    local isNew = ch.records[id] == nil
    ch.records[id] = rec
    if isNew then
        ch.count = ch.count + 1
    end

    if ch.spatial then
        indexSpatial(ch, id, rec)
    end

    local listeners = ch._onUpsert
    for i = 1, #listeners do
        listeners[i](id, rec, isSnapshot)
    end
end

local function applyRemove(ch, id)
    local old = ch.records[id]
    if not old then
        return false
    end

    ch.records[id] = nil
    ch.count = ch.count - 1

    if ch.spatial then
        unindexSpatial(ch, id)
    end

    local listeners = ch._onRemove
    for i = 1, #listeners do
        listeners[i](id, old)
    end

    return true
end

local function fireBatchApplied(ch, addedIds, removedIds, isSnapshot)
    local listeners = ch._onBatch
    for i = 1, #listeners do
        listeners[i](addedIds, removedIds, isSnapshot)
    end
end

local function clearChannelRecords(ch)
    local removedIds, removedLen = {}, 0
    for id in pairs(ch.records) do
        removedLen = removedLen + 1
        removedIds[removedLen] = id
    end

    for i = 1, removedLen do
        applyRemove(ch, removedIds[i])
    end

    return removedIds
end

local ClientChannelMethods = {}

function ClientChannelMethods:OnUpsert(fn)
    self._onUpsert[#self._onUpsert + 1] = fn
    return self
end

function ClientChannelMethods:OnRemove(fn)
    self._onRemove[#self._onRemove + 1] = fn
    return self
end

function ClientChannelMethods:OnBatchApplied(fn)
    self._onBatch[#self._onBatch + 1] = fn
    return self
end

function ClientChannelMethods:Get(id)
    return self.records[id]
end

function ClientChannelMethods:GetAll()
    return self.records
end

function ClientChannelMethods:Count()
    return self.count
end

function ClientChannelMethods:ForEachNearby(coords, fn)
    if not self.spatial then
        for id, rec in pairs(self.records) do
            fn(id, rec)
        end
        return
    end

    local block = getSectorBlock(getSectorIdFromCoords(coords))
    local bySector = self.bySector

    for i = 1, #block do
        local sector = bySector[block[i]]
        if sector then
            for id, rec in pairs(sector) do
                fn(id, rec)
            end
        end
    end
end

function ClientChannelMethods:GetNearby(coords)
    local out = {}
    self:ForEachNearby(coords, function(id, rec)
        out[id] = rec
    end)
    return out
end

local function attachClientChannel(channel)
    channel.records = {}
    channel.count = 0
    channel.bySector = {}
    channel.sectorById = {}
    channel._onUpsert = {}
    channel._onRemove = {}
    channel._onBatch = {}

    for k, fn in pairs(ClientChannelMethods) do
        channel[k] = fn
    end

    wireIdToChannel[channel.id] = channel
end

for i = 1, m._channelCount do
    attachClientChannel(m._channelsById[i])
end
m._onChannelRegistered = attachClientChannel

local function applyDeltaFrame(frame, isGlobal, bucketedOnly, touchedChannels, baseStrTable, skipBucketed, replayOverrides)
    local rev, newStrCount, pos = strunpack('<I4I2', frame, 1)

    if isGlobal and not bucketedOnly and rev <= appliedRev then
        return false
    end

    local frameStrTable = baseStrTable or idToStr
    for _ = 1, newStrCount do
        local strId, strVal
        strId, strVal, pos = strunpack('<I2s2', frame, pos)
        if rev >= (idToStrRev[strId] or 0) then
            idToStr[strId] = strVal
            idToStrRev[strId] = rev
            if frameStrTable ~= idToStr then
                frameStrTable[strId] = nil
            end
        else
            if replayOverrides then
                replayOverrides[strId] = strVal
            end
            if frameStrTable == idToStr then
                frameStrTable = setmetatable({}, { __index = idToStr })
            end
            frameStrTable[strId] = strVal
        end
    end

    local sectionCount
    sectionCount, pos = strunpack('<B', frame, pos)
    local hasBucketedSection = false

    for _ = 1, sectionCount do
        local wireChId, upsertCount, removeCount
        wireChId, upsertCount, removeCount, pos = strunpack('<BI2I2', frame, pos)

        local ch = wireIdToChannel[wireChId]
        if not ch then
            IO.Warn(('[world-sync] Unknown wire channel id %d in delta rev %d — aborting frame'):format(wireChId, rev))
            return hasBucketedSection
        end

        if ch.bucketed then
            hasBucketedSection = true
        end

        local decode = ch.codec.decode
        local idFmt = ch.codec.idFmt
        local shouldApply
        if bucketedOnly then
            shouldApply = ch.bucketed == true
        elseif skipBucketed and ch.bucketed then
            shouldApply = false
        else
            shouldApply = not (isGlobal and ch.bucketed and currentBucket ~= 0)
        end

        local addedIds, addedLen = {}, 0
        local removedIds, removedLen = {}, 0

        for _ = 1, upsertCount do
            local id, rec
            id, rec, pos = decode(frame, pos, frameStrTable)
            if shouldApply then
                applyUpsert(ch, id, rec, false)
                addedLen = addedLen + 1
                addedIds[addedLen] = id
            end
        end

        for _ = 1, removeCount do
            local id
            id, pos = strunpack(idFmt, frame, pos)
            if shouldApply then
                if applyRemove(ch, id) then
                    removedLen = removedLen + 1
                    removedIds[removedLen] = id
                end
            end
        end

        if shouldApply and (addedLen > 0 or removedLen > 0) then
            if touchedChannels then
                local batch = touchedChannels[ch]
                if not batch then
                    batch = { added = {}, removed = {} }
                    touchedChannels[ch] = batch
                end
                local bAdded = batch.added
                local bAddedLen = #bAdded
                for i = 1, addedLen do
                    bAddedLen = bAddedLen + 1
                    bAdded[bAddedLen] = addedIds[i]
                end
                local bRemoved = batch.removed
                local bRemovedLen = #bRemoved
                for i = 1, removedLen do
                    bRemovedLen = bRemovedLen + 1
                    bRemoved[bRemovedLen] = removedIds[i]
                end
            else
                fireBatchApplied(ch, addedIds, removedIds, false)
            end
        end
    end

    if isGlobal and not bucketedOnly and rev > appliedRev then
        appliedRev = rev
    end

    return hasBucketedSection
end

local function makeRevStrTable(targetRev, overrides)
    if not overrides or next(overrides) == nil then
        return idToStr
    end
    return setmetatable({}, {
        __index = function(_, strId)
            local curRev = idToStrRev[strId] or 0
            if curRev > targetRev and overrides[strId] ~= nil then
                return overrides[strId]
            end
            return idToStr[strId]
        end,
    })
end

local function applyBucketSwapBlob(blob)
    if moduleStopped then
        return
    end
    local swapSeq, swapRev, newBucket, strCount, pos = strunpack('<I4I4I4I2', blob, 1)
    if swapSeq <= minAcceptedSeq or swapSeq <= appliedSwapSeq or swapSeq < pendingSwapSeq then
        return
    end

    appliedSwapSeq = swapSeq
    appliedSwapRev = swapRev
    appliedBucketRev = swapRev
    pendingSwapSeq = 0
    pendingSwapBucket = nil
    pendingSwapRev = 0

    currentBucket = newBucket

    local blobOverrides = nil
    for _ = 1, strCount do
        local strId, strVal
        strId, strVal, pos = strunpack('<I2s2', blob, pos)
        if swapRev >= (idToStrRev[strId] or 0) then
            idToStr[strId] = strVal
            idToStrRev[strId] = swapRev
        else
            if not blobOverrides then
                blobOverrides = {}
            end
            blobOverrides[strId] = strVal
        end
    end
    local blobStrTable = makeRevStrTable(swapRev, blobOverrides)

    local chCount
    chCount, pos = strunpack('<B', blob, pos)

    for _ = 1, chCount do
        local wireChId, recCount, payloadLen
        wireChId, recCount, payloadLen, pos = strunpack('<BI4I4', blob, pos)

        local ch = wireIdToChannel[wireChId]
        if not ch then
            pos = pos + payloadLen
        else
            local removedIds = clearChannelRecords(ch)
            local addedIds, addedLen = {}, 0
            local decode = ch.codec.decode

            for _ = 1, recCount do
                local id, rec
                id, rec, pos = decode(blob, pos, blobStrTable)
                applyUpsert(ch, id, rec, true)
                addedLen = addedLen + 1
                addedIds[addedLen] = id
            end

            if addedLen > 0 or #removedIds > 0 then
                fireBatchApplied(ch, addedIds, removedIds, true)
            end
        end
    end

    if newBucket == 0 then
        if #pendingBucket0Deltas > 0 then
            local gQueued = pendingBucket0Deltas
            pendingBucket0Deltas = {}
            if #gQueued > 1 then
                table.sort(gQueued, function(a, b) return a.rev < b.rev end)
            end
            local replayOverrides = blobOverrides or {}
            local lastReplayedRev = swapRev
            for i = 1, #gQueued do
                local entry = gQueued[i]
                if entry.rev > lastReplayedRev then
                    lastReplayedRev = entry.rev
                    applyDeltaFrame(entry.frame, false, true, nil, makeRevStrTable(entry.rev, replayOverrides), false, replayOverrides)
                end
            end
            if lastReplayedRev > appliedBucketRev then
                appliedBucketRev = lastReplayedRev
            end
        end
        if #pendingBucketDeltas > 0 then
            pendingBucketDeltas = {}
        end
    else
        if #pendingBucket0Deltas > 0 then
            pendingBucket0Deltas = {}
        end
        if #pendingBucketDeltas > 0 then
            local bQueued = pendingBucketDeltas
            pendingBucketDeltas = {}
            if #bQueued > 1 then
                table.sort(bQueued, function(a, b) return a.rev < b.rev end)
            end
            local replayOverrides = blobOverrides or {}
            local lastReplayedRev = swapRev
            for i = 1, #bQueued do
                local entry = bQueued[i]
                if entry.bucket == newBucket and entry.rev > lastReplayedRev then
                    lastReplayedRev = entry.rev
                    applyDeltaFrame(entry.frame, false, false, nil, makeRevStrTable(entry.rev, replayOverrides), false, replayOverrides)
                end
            end
            if lastReplayedRev > appliedBucketRev then
                appliedBucketRev = lastReplayedRev
            end
        end
    end
end

local function applySnapshotBlob(blob, gen, snapSwapSeq, clientGen)
    if moduleStopped or gen ~= snapshotGen then
        return
    end
    if clientGen ~= nil and clientGen ~= startGen then
        return
    end

    local protoVer, snapshotRev, bucket, manifestCount, pos = strunpack('<BI4I4B', blob, 1)
    if protoVer ~= m.PROTOCOL_VERSION then
        IO.Warn(('[world-sync] Protocol version mismatch (got %d, expected %d)'):format(protoVer, m.PROTOCOL_VERSION))
        return
    end

    local seq = tonumber(snapSwapSeq)
    if not seq or seq ~= seq or seq <= 0 then
        return
    end
    if (clientGen == nil and seq <= minAcceptedSeq) or seq <= appliedSnapSeq or (pendingSnapSeq > 0 and seq < pendingSnapSeq) then
        return
    end

    if clientGen ~= nil and clientGen == startGen and minAcceptedSeq > 0 then
        minAcceptedSeq = 0
    end

    snapshotApplied = false
    if seq > appliedSnapSeq then
        appliedSnapSeq = seq
    end

    local staleBucketState = (seq > 0 and seq < appliedSwapSeq)

    if seq >= pendingSnapSeq then
        local mergedGlobal, mergedGLen = {}, 0
        local seenGlobalRev = {}
        local function appendGlobalIfNewer(list)
            for i = 1, #list do
                local frame = list[i]
                if #frame >= 4 then
                    local rev = strunpack('<I4', frame, 1)
                    if rev > snapshotRev and not seenGlobalRev[rev] and mergedGLen < MAX_PENDING_SNAP_DELTAS then
                        seenGlobalRev[rev] = true
                        mergedGLen = mergedGLen + 1
                        mergedGlobal[mergedGLen] = frame
                    end
                end
            end
        end
        appendGlobalIfNewer(pendingSnapDeltas)
        appendGlobalIfNewer(pendingDeltas)
        pendingSnapDeltas = {}
        pendingDeltas = mergedGlobal

        local keepBucket, minKeepBucketRev
        if pendingSwapSeq > appliedSwapSeq and pendingSwapSeq > seq then
            keepBucket = pendingSwapBucket
            minKeepBucketRev = pendingSwapRev
        elseif staleBucketState then
            keepBucket = currentBucket
            minKeepBucketRev = appliedBucketRev
        else
            keepBucket = bucket
            minKeepBucketRev = snapshotRev
        end
        local mergedBucket, mergedBLen = {}, 0
        local seenBucketKey = {}
        local function appendBucketIfNewer(list)
            for i = 1, #list do
                local entry = list[i]
                if (keepBucket == nil or entry.bucket == keepBucket) and entry.rev > minKeepBucketRev and mergedBLen < MAX_PENDING_BUCKET_DELTAS then
                    local key = tostring(entry.bucket) .. ':' .. tostring(entry.rev)
                    if not seenBucketKey[key] then
                        seenBucketKey[key] = true
                        mergedBLen = mergedBLen + 1
                        mergedBucket[mergedBLen] = entry
                    end
                end
            end
        end
        appendBucketIfNewer(pendingSnapBucketDeltas)
        appendBucketIfNewer(pendingBucketDeltas)
        pendingSnapBucketDeltas = {}
        pendingBucketDeltas = mergedBucket

        pendingSnapSeq = 0
        pendingSnapRev = 0
    end

    if not staleBucketState then
        currentBucket = bucket
        appliedSwapSeq = seq
        appliedSwapRev = snapshotRev
        appliedBucketRev = snapshotRev
        if pendingSwapSeq <= appliedSwapSeq then
            pendingSwapSeq = 0
            pendingSwapBucket = nil
            pendingSwapRev = 0
            pendingBucketSwap = nil
            pendingBucketSwapSeq = 0
            pendingBucket0Deltas = {}
        end
    end

    table.wipe(wireIdToChannel)
    for _ = 1, manifestCount do
        local wireId, chName
        wireId, chName, pos = strunpack('<Bs1', blob, pos)
        local ch = m._channelsByName[chName]
        if ch then
            wireIdToChannel[wireId] = ch
        end
    end

    local snapOverrides = nil
    if not staleBucketState then
        table.wipe(idToStr)
        table.wipe(idToStrRev)
        local strCount
        strCount, pos = strunpack('<I2', blob, pos)
        for _ = 1, strCount do
            local strId, strVal
            strId, strVal, pos = strunpack('<I2s2', blob, pos)
            idToStr[strId] = strVal
            idToStrRev[strId] = snapshotRev
        end
    else
        local strCount
        strCount, pos = strunpack('<I2', blob, pos)
        for _ = 1, strCount do
            local strId, strVal
            strId, strVal, pos = strunpack('<I2s2', blob, pos)
            if snapshotRev >= (idToStrRev[strId] or 0) then
                idToStr[strId] = strVal
                idToStrRev[strId] = snapshotRev
            else
                if not snapOverrides then
                    snapOverrides = {}
                end
                snapOverrides[strId] = strVal
            end
        end
    end
    local snapStrTable = makeRevStrTable(snapshotRev, snapOverrides)

    local touchedChannels = {}
    for i = 1, m._channelCount do
        local ch = m._channelsById[i]
        if not (staleBucketState and ch.bucketed) then
            local removedIds = clearChannelRecords(ch)
            if #removedIds > 0 then
                touchedChannels[ch] = { added = {}, removed = removedIds }
            end
        end
    end

    local chCount
    chCount, pos = strunpack('<B', blob, pos)
    local decodedSinceYield = 0

    for _ = 1, chCount do
        local wireChId, recCount, payloadLen
        wireChId, recCount, payloadLen, pos = strunpack('<BI4I4', blob, pos)

        local ch = wireIdToChannel[wireChId]
        if not ch or (staleBucketState and ch.bucketed) then
            pos = pos + payloadLen
        else
            local decode = ch.codec.decode
            local batch = touchedChannels[ch]
            if not batch then
                batch = { added = {}, removed = {} }
                touchedChannels[ch] = batch
            end

            local added = batch.added
            local addedLen = #added

            for _ = 1, recCount do
                local id, rec
                id, rec, pos = decode(blob, pos, snapStrTable)
                applyUpsert(ch, id, rec, true)
                addedLen = addedLen + 1
                added[addedLen] = id

                decodedSinceYield = decodedSinceYield + 1
                if decodedSinceYield >= SNAPSHOT_DECODE_CHUNK then
                    decodedSinceYield = 0
                    Wait(0)
                    if gen ~= snapshotGen then
                        return
                    end
                end
            end
        end
    end

    if gen ~= snapshotGen then
        return
    end

    appliedRev = snapshotRev
    snapshotApplied = true

    local hasPendingSwap = pendingSwapSeq > appliedSwapSeq
    if not hasPendingSwap then
        local replayList, replayLen = {}, 0
        if #pendingDeltas > 0 then
            local queued = pendingDeltas
            pendingDeltas = {}
            for i = 1, #queued do
                local frame = queued[i]
                if #frame >= 4 then
                    replayLen = replayLen + 1
                    replayList[replayLen] = { rev = strunpack('<I4', frame, 1), frame = frame, isGlobal = true, ord = replayLen }
                end
            end
        end
        if #pendingBucketDeltas > 0 then
            local bQueued = pendingBucketDeltas
            pendingBucketDeltas = {}
            local minBucketRev = staleBucketState and appliedBucketRev or snapshotRev
            for i = 1, #bQueued do
                local entry = bQueued[i]
                if entry.bucket == currentBucket and entry.rev > minBucketRev then
                    replayLen = replayLen + 1
                    replayList[replayLen] = { rev = entry.rev, frame = entry.frame, isGlobal = false, ord = replayLen }
                end
            end
        end
        if replayLen > 1 then
            table.sort(replayList, function(a, b)
                if a.rev ~= b.rev then return a.rev < b.rev end
                return a.ord < b.ord
            end)
        end
        local replayOverrides = snapOverrides or {}
        local lastReplayedBucketRev = staleBucketState and appliedBucketRev or snapshotRev
        for i = 1, replayLen do
            local item = replayList[i]
            if item.isGlobal then
                local skipBucketed = staleBucketState and (item.rev <= lastReplayedBucketRev)
                local hasBucketed = applyDeltaFrame(item.frame, true, false, touchedChannels, makeRevStrTable(item.rev, replayOverrides), skipBucketed, replayOverrides)
                if hasBucketed and currentBucket == 0 and not skipBucketed and item.rev > lastReplayedBucketRev then
                    lastReplayedBucketRev = item.rev
                end
            elseif item.rev > lastReplayedBucketRev then
                lastReplayedBucketRev = item.rev
                applyDeltaFrame(item.frame, false, false, touchedChannels, makeRevStrTable(item.rev, replayOverrides), false, replayOverrides)
            end
        end
        if lastReplayedBucketRev > appliedBucketRev then
            appliedBucketRev = lastReplayedBucketRev
        end
    else
        if #pendingDeltas > 0 then
            local queued = pendingDeltas
            pendingDeltas = {}
            if #queued > 1 then
                table.sort(queued, function(a, b)
                    local ra = #a >= 4 and strunpack('<I4', a, 1) or 0
                    local rb = #b >= 4 and strunpack('<I4', b, 1) or 0
                    return ra < rb
                end)
            end
            local replayOverrides = snapOverrides or {}
            for i = 1, #queued do
                local frame = queued[i]
                local rev = #frame >= 4 and strunpack('<I4', frame, 1) or 0
                local skipBucketed = staleBucketState and (rev <= appliedBucketRev)
                local hasBucketed = applyDeltaFrame(frame, true, false, touchedChannels, makeRevStrTable(rev, replayOverrides), skipBucketed, replayOverrides)
                if hasBucketed and currentBucket == 0 and not skipBucketed and rev > appliedBucketRev then
                    appliedBucketRev = rev
                end
                if hasBucketed and pendingSwapBucket == 0 and rev > 0 then
                    pushPendingBucket0Delta(rev, frame)
                end
            end
        end
        if #pendingBucketDeltas > 0 then
            local retained, rLen = {}, 0
            local seenRev = {}
            for i = 1, #pendingBucketDeltas do
                local entry = pendingBucketDeltas[i]
                if pendingSwapBucket and entry.bucket == pendingSwapBucket and entry.rev > pendingSwapRev and not seenRev[entry.rev] then
                    seenRev[entry.rev] = true
                    rLen = rLen + 1
                    retained[rLen] = entry
                end
            end
            pendingBucketDeltas = retained
        end
    end

    for ch, batch in pairs(touchedChannels) do
        local rawAdded = batch.added
        local finalAdded, finalLen = {}, 0
        local seenAdded = {}
        local records = ch.records
        for i = 1, #rawAdded do
            local id = rawAdded[i]
            if records[id] ~= nil and not seenAdded[id] then
                seenAdded[id] = true
                finalLen = finalLen + 1
                finalAdded[finalLen] = id
            end
        end
        fireBatchApplied(ch, finalAdded, batch.removed, true)
    end

    if pendingBucketSwap then
        local swapBlob = pendingBucketSwap
        local swapSeq = pendingBucketSwapSeq
        pendingBucketSwap = nil
        pendingBucketSwapSeq = 0
        if swapSeq > appliedSwapSeq and swapSeq >= pendingSwapSeq then
            applyBucketSwapBlob(swapBlob)
        end
    end

    if m.Emit then
        m:Emit('snapshotApplied')
    end
end

m:OnNet('d', function(frame)
    if moduleStopped or type(frame) ~= 'string' or #frame < 4 then
        return
    end

    local rev = strunpack('<I4', frame, 1)

    if pendingSnapSeq > 0 and rev > pendingSnapRev and #pendingSnapDeltas < MAX_PENDING_SNAP_DELTAS then
        pendingSnapDeltas[#pendingSnapDeltas + 1] = frame
    end

    if not snapshotApplied then
        if appliedSnapSeq > 0 and #pendingDeltas < MAX_PENDING_SNAP_DELTAS then
            pendingDeltas[#pendingDeltas + 1] = frame
        end
        return
    end

    local hasBucketed = applyDeltaFrame(frame, true, false, nil)
    if hasBucketed and currentBucket == 0 and rev > appliedBucketRev then
        appliedBucketRev = rev
    end

    if hasBucketed and pendingSwapBucket == 0 then
        pushPendingBucket0Delta(rev, frame)
    end
end)

m:OnNet('b', function(bucket, frame)
    if moduleStopped or type(frame) ~= 'string' or #frame < 4 then
        return
    end

    local rev = strunpack('<I4', frame, 1)

    if pendingSnapSeq > 0 and pendingSwapSeq <= pendingSnapSeq and rev > pendingSnapRev and #pendingSnapBucketDeltas < MAX_PENDING_BUCKET_DELTAS then
        pendingSnapBucketDeltas[#pendingSnapBucketDeltas + 1] = { bucket = bucket, rev = rev, frame = frame }
    end

    if not snapshotApplied or bucket ~= currentBucket or pendingSwapSeq > appliedSwapSeq then
        if (appliedSnapSeq > 0 or pendingSwapSeq > 0) and #pendingBucketDeltas < MAX_PENDING_BUCKET_DELTAS then
            pendingBucketDeltas[#pendingBucketDeltas + 1] = { bucket = bucket, rev = rev, frame = frame }
        end
        return
    end

    applyDeltaFrame(frame, false, false, nil)
    if rev > appliedBucketRev then
        appliedBucketRev = rev
    end
end)

m:OnNet('s_begin', function(snapSwapSeq, _, snapRev, clientGen)
    if moduleStopped or type(snapSwapSeq) ~= 'number' or snapSwapSeq ~= snapSwapSeq or snapSwapSeq <= 0 or type(snapRev) ~= 'number' then
        return
    end
    if clientGen ~= nil and clientGen ~= startGen then
        return
    end
    if (clientGen == nil and snapSwapSeq <= minAcceptedSeq) or snapSwapSeq <= appliedSnapSeq or snapSwapSeq <= pendingSnapSeq then
        return
    end
    if clientGen ~= nil and clientGen == startGen and minAcceptedSeq > 0 then
        minAcceptedSeq = snapSwapSeq
    end
    pendingSnapSeq = snapSwapSeq
    pendingSnapRev = snapRev
    pendingSnapDeltas = {}
    pendingSnapBucketDeltas = {}
end)

m:OnNet('bs_begin', function(swapSeq, targetBucket, swapRev)
    if moduleStopped or type(swapSeq) ~= 'number' or type(targetBucket) ~= 'number' or type(swapRev) ~= 'number' then
        return
    end

    if swapSeq <= minAcceptedSeq or swapSeq <= appliedSwapSeq or swapSeq <= pendingSwapSeq then
        return
    end

    pendingSwapSeq = swapSeq
    pendingSwapBucket = targetBucket
    pendingSwapRev = swapRev

    if pendingBucketSwap and pendingBucketSwapSeq < swapSeq then
        pendingBucketSwap = nil
        pendingBucketSwapSeq = 0
    end

    if #pendingBucketDeltas > 0 then
        pendingBucketDeltas = {}
    end
    if #pendingBucket0Deltas > 0 then
        pendingBucket0Deltas = {}
    end
    if pendingSnapSeq > 0 and swapSeq > pendingSnapSeq and #pendingSnapBucketDeltas > 0 then
        pendingSnapBucketDeltas = {}
    end
end)

m:OnNet('bs', function(blob)
    if moduleStopped or type(blob) ~= 'string' or #blob < 14 then
        return
    end

    if not snapshotApplied then
        local swapSeq, swapRev, targetBucket = strunpack('<I4I4I4', blob, 1)
        if swapSeq <= minAcceptedSeq or swapSeq <= appliedSwapSeq or swapSeq < pendingSwapSeq then
            return
        end
        if not pendingBucketSwap or swapSeq > pendingBucketSwapSeq then
            pendingBucketSwap = blob
            pendingBucketSwapSeq = swapSeq
        end
        if swapSeq > pendingSwapSeq then
            pendingSwapSeq = swapSeq
            pendingSwapBucket = targetBucket
            pendingSwapRev = swapRev
            if #pendingBucketDeltas > 0 then
                pendingBucketDeltas = {}
            end
            if #pendingBucket0Deltas > 0 then
                pendingBucket0Deltas = {}
            end
            if pendingSnapSeq > 0 and swapSeq > pendingSnapSeq and #pendingSnapBucketDeltas > 0 then
                pendingSnapBucketDeltas = {}
            end
        end
        return
    end

    applyBucketSwapBlob(blob)
end)

m:OnNet('s', function(blob, snapSwapSeq, clientGen)
    if moduleStopped or type(blob) ~= 'string' then
        return
    end
    if clientGen ~= nil and clientGen ~= startGen then
        return
    end

    local seq = tonumber(snapSwapSeq)
    if not seq or seq ~= seq or seq <= 0 then
        return
    end
    if (clientGen == nil and seq <= minAcceptedSeq) or seq <= appliedSnapSeq or (pendingSnapSeq > 0 and seq < pendingSnapSeq) then
        return
    end
    if clientGen ~= nil and clientGen == startGen and minAcceptedSeq > 0 then
        minAcceptedSeq = seq
    end

    snapshotGen = snapshotGen + 1
    local gen = snapshotGen

    m:Thread(function()
        applySnapshotBlob(blob, gen, seq, clientGen)
    end)
end)

m:OnStart(function()
    moduleStopped = false
    startGen = startGen + 1
    local gen = startGen
    m:EmitServer('ready', gen)

    m:Thread(function()
        for _ = 1, 3 do
            Wait(10500)
            if gen ~= startGen or moduleStopped or snapshotApplied or pendingSnapSeq > 0 or appliedSnapSeq > 0 then
                return
            end
            m:EmitServer('ready', gen)
        end
    end)
end)

m:OnStop(function()
    moduleStopped = true
    startGen = startGen + 1
    minAcceptedSeq = math.max(minAcceptedSeq, appliedSnapSeq, appliedSwapSeq, pendingSnapSeq, pendingSwapSeq)
    snapshotApplied = false
    snapshotGen = snapshotGen + 1
    appliedRev = 0
    currentBucket = 0
    appliedSnapSeq = 0
    appliedSwapSeq = 0
    appliedSwapRev = 0
    appliedBucketRev = 0
    pendingSwapSeq = 0
    pendingSwapBucket = nil
    pendingSwapRev = 0
    pendingSnapSeq = 0
    pendingSnapRev = 0
    pendingDeltas = {}
    pendingSnapDeltas = {}
    pendingSnapBucketDeltas = {}
    pendingBucketDeltas = {}
    pendingBucket0Deltas = {}
    pendingBucketSwap = nil
    pendingBucketSwapSeq = 0
    table.wipe(idToStr)
    table.wipe(idToStrRev)
    table.wipe(wireIdToChannel)

    for i = 1, m._channelCount do
        local ch = m._channelsById[i]
        local removedIds = clearChannelRecords(ch)
        if #removedIds > 0 then
            fireBatchApplied(ch, {}, removedIds, false)
        end
    end
end)
