--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('peds')

local L = {}
m.LazyClothes = L

L.PACK_CONVAR = 'seed_lazyClothesPack'
L.DEFAULT_PACK = 'ped_unity_rehost_gta5'
L.RANGES_FILE = 'data/lazy-ranges.json'

L.EVENT = 'clothes'

L.MAX_KEYS = 32

L.MAX_PENDING = 256

L.SLOTS = { 'berd', 'hair', 'uppr', 'lowr', 'hand', 'feet', 'teef', 'accs', 'task', 'decl', 'jbib' }

local FOLDER_SHIFT <const> = 12
local SLOT_SHIFT <const> = 8
local SLOT_MASK <const> = 0xF
local INDEX_MASK <const> = 0xFF

function L.Key(folder, slot, index)
    return folder << FOLDER_SHIFT | slot << SLOT_SHIFT | index
end

function L.Split(key)
    return key >> FOLDER_SHIFT, key >> SLOT_SHIFT & SLOT_MASK, key & INDEX_MASK
end

local RECORD <const> = '<s1c20I4I4I4I1'
local SHA1_BYTES <const> = 20

local CACHE_PATTERN <const> = '^{"hash":"(%x+)","isResource":true,"rscPagesPhysical":(%d+),"rscPagesVirtual":(%d+),"rscVersion":(%d+),"size":(%d+)}$'

local CACHE_FORMAT <const> = '{"isResource":true,"rscPagesPhysical":%d,"rscPagesVirtual":%d,"rscVersion":%d,"size":%d,"hash":"' .. ('%02x'):rep(SHA1_BYTES) .. '"}'

local HEX_TO_BYTE <const> = {}

for byte = 0, 0xFF do
    HEX_TO_BYTE[('%02x'):format(byte)] = string.char(byte)
end

function L.Record(name, cache)
    local hash, physical, virtual, version, size = cache:match(CACHE_PATTERN)

    if not hash or #hash ~= SHA1_BYTES * 2 or #name > INDEX_MASK or tonumber(version) > INDEX_MASK then
        return nil
    end

    return RECORD:pack(name, (hash:gsub('%x%x', HEX_TO_BYTE)), tonumber(size), tonumber(virtual), tonumber(physical), tonumber(version))
end

function L.ReadRecord(records, position)
    local name, sha1, size, virtual, physical, version, nextPosition = RECORD:unpack(records, position)

    return name, CACHE_FORMAT:format(physical, virtual, version, size, sha1:byte(1, SHA1_BYTES)), nextPosition
end

local function readRanges(text)
    local list = {}

    for from, to in text:gmatch('(%d+)%-?(%d*)') do
        from = tonumber(from)
        list[#list + 1] = from
        list[#list + 1] = tonumber(to) or from
    end

    return list
end

function L.InRanges(list, index)
    for i = 1, #list, 2 do
        if index >= list[i] and index <= list[i + 1] then
            return true
        end
    end

    return false
end

function L.ReadFolders(decoded)
    local names, ranges, ids = {}, {}, {}

    for id, folder in ipairs(decoded and decoded.folders or {}) do
        local slots = {}

        for slot = 1, #L.SLOTS do
            local text = folder.slots[L.SLOTS[slot]]

            if text then
                slots[slot] = readRanges(text)
            end
        end

        names[id], ranges[id], ids[folder.name] = folder.name, slots, id
    end

    return names, ranges, ids
end
