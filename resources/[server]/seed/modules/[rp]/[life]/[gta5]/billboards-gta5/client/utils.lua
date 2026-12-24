--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('billboards-gta5')

m.DUI_BASE_SIZE = 0.02

local POOL_TXD_NAME <const> = "seed_billboard_pool"
local BASE64_CACHE_LIMIT <const> = 24

local poolTxd = nil

local textureSlots = {}

local base64Cache = {}
local base64CacheTouch = {}
local base64CacheCount = 0
local base64TouchSeq = 0

local function initPool()
    if poolTxd then return end
    poolTxd = CreateRuntimeTxd(POOL_TXD_NAME)
end

function m.GetCachedBase64(assetKey)
    local cached = base64Cache[assetKey]
    if cached then
        base64TouchSeq = base64TouchSeq + 1
        base64CacheTouch[assetKey] = base64TouchSeq
    end

    return cached
end

function m.PutCachedBase64(assetKey, base64)
    if not base64Cache[assetKey] then
        if base64CacheCount >= BASE64_CACHE_LIMIT then
            local oldestKey = nil
            local oldestTouch = math.huge

            for key, touch in pairs(base64CacheTouch) do
                if touch < oldestTouch then
                    oldestTouch = touch
                    oldestKey = key
                end
            end

            if oldestKey then
                base64Cache[oldestKey] = nil
                base64CacheTouch[oldestKey] = nil
                base64CacheCount = base64CacheCount - 1
            end
        end

        base64CacheCount = base64CacheCount + 1
    end

    base64TouchSeq = base64TouchSeq + 1
    base64Cache[assetKey] = base64
    base64CacheTouch[assetKey] = base64TouchSeq
end

function m.EvictCachedBase64(assetKey)
    if base64Cache[assetKey] ~= nil then
        base64Cache[assetKey] = nil
        base64CacheTouch[assetKey] = nil
        base64CacheCount = math.max(0, base64CacheCount - 1)
    end
end

local function acquireSlot(assetKey, width, height)
    local lruSlot = nil
    local lruTime = math.huge

    for i = 1, #textureSlots do
        local slot = textureSlots[i]
        if not slot.isUsed and slot.width == width and slot.height == height then
            if slot.txdObject and slot.assetKey == assetKey then
                slot.isUsed = true
                return slot, true
            end

            if slot.lastUsedAt < lruTime then
                lruTime = slot.lastUsedAt
                lruSlot = slot
            end
        end
    end

    if lruSlot then
        lruSlot.isUsed = true
        return lruSlot, false
    end

    local slotId = #textureSlots + 1
    local slot = {
        name = ('billboard_txt_%d'):format(slotId),
        txdObject = nil,
        isUsed = true,
        width = width,
        height = height,
        assetKey = nil,
        lastUsedAt = 0
    }
    textureSlots[slotId] = slot
    return slot, false
end

function m.ReleaseTextureSlot(slot)
    if not slot then
        return
    end

    slot.isUsed = false
    slot.lastUsedAt = GetGameTimer()
end

function m.PrepareSlotWithBase64(assetKey, base64, width, height)
    initPool()

    if not poolTxd then
        return nil, nil
    end

    local slot, alreadyUploaded = acquireSlot(assetKey, width, height)

    if not slot.txdObject then
        slot.txdObject = CreateRuntimeTexture(poolTxd, slot.name, width, height)
        if not slot.txdObject then
            slot.assetKey = nil
            m.ReleaseTextureSlot(slot)
            return nil, nil
        end
        alreadyUploaded = false
    end

    if alreadyUploaded then
        return slot, POOL_TXD_NAME
    end

    local success = SetRuntimeTextureImage(slot.txdObject, base64)
    if success then
        slot.assetKey = assetKey
        return slot, POOL_TXD_NAME
    end

    slot.assetKey = nil
    m.ReleaseTextureSlot(slot)
    return nil, nil
end
