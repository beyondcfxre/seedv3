--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('peds')

local L <const> = m.LazyClothes

local GetEntityModel <const> = GetEntityModel
local GetPedDrawableVariation <const> = GetPedDrawableVariation
local SetPedComponentVariation <const> = SetPedComponentVariation
local RegisterStreamingFileFromCache <const> = RegisterStreamingFileFromCache
local readRecord <const> = L.ReadRecord

local COMPONENTS <const> = #L.SLOTS
local DRAWABLE_BITS <const> = 16
local PASS_SEEN <const> = COMPONENTS + 1
local FIRST_DRAWABLE <const> = 0

local MODEL_PREFIXES <const> = {
    [`mp_m_freemode_01`] = 'mp_m_freemode_01_',
    [`mp_f_freemode_01`] = 'mp_f_freemode_01_',
}

local pack
local folderNames, folderRanges, folderIds

local garments = {}

local state = {}

local seen = {}

local unsent, unsentCount = {}, 0
local pending = 0
local pass = 0

local function unload()
    pack, garments, state, seen, unsent, unsentCount, pending = nil, {}, {}, {}, {}, 0, 0
end

local function load()
    local name <const> = GetConvar(L.PACK_CONVAR, L.DEFAULT_PACK)
    local raw <const> = GetResourceState(name) == 'started' and LoadResourceFile(name, L.RANGES_FILE)

    unload()

    if raw then
        folderNames, folderRanges, folderIds = L.ReadFolders(json.decode(raw))
        pack = name

        for model in pairs(MODEL_PREFIXES) do
            garments[model] = {}
        end
    end
end

local function resolve(ped, model, slot, drawable)
    local collection <const> = GetPedCollectionNameFromDrawable(ped, slot, drawable)
    local folder <const> = collection and folderIds[MODEL_PREFIXES[model] .. collection:lower()]
    local ranges <const> = folder and folderRanges[folder][slot]

    if not ranges then
        return false
    end

    local index <const> = GetPedCollectionLocalIndexFromDrawable(ped, slot, drawable)

    return L.InRanges(ranges, index) and L.Key(folder, slot, index)
end

local function redraw(ped, slot, drawable)
    if DoesEntityExist(ped) and GetPedDrawableVariation(ped, slot) == drawable then
        local texture <const>, palette <const> = GetPedTextureVariation(ped, slot), GetPedPaletteVariation(ped, slot)

        SetPedComponentVariation(ped, slot, FIRST_DRAWABLE, 0, 0)
        SetPedComponentVariation(ped, slot, drawable, texture, palette)
    end
end

local function wear(key, ped, slot, drawable)
    local known <const> = state[key]

    if known == nil then
        state[key] = { ped, slot, drawable }
        unsentCount = unsentCount + 1
        unsent[unsentCount] = key
    elseif known == pass then
        redraw(ped, slot, drawable)
    elseif type(known) == 'table' then
        local count <const> = #known

        known[count + 1], known[count + 2], known[count + 3] = ped, slot, drawable
    end
end

function m.ScanPedClothes(ped)
    local model <const> = GetEntityModel(ped)
    local known <const> = garments[model]

    if not known then
        return
    end

    local slots = seen[ped]

    if not slots then
        slots = {}
        seen[ped] = slots
    end

    slots[PASS_SEEN] = pass

    for slot = 1, COMPONENTS do
        local drawable <const> = GetPedDrawableVariation(ped, slot)

        if slots[slot] ~= drawable then
            slots[slot] = drawable

            local id <const> = slot << DRAWABLE_BITS | drawable
            local key = known[id]

            if key == nil then
                key = resolve(ped, model, slot, drawable)
                known[id] = key
            end

            if key then
                wear(key, ped, slot, drawable)
            end
        end
    end
end

function m.EndClothesScan()
    if not pack then
        return
    end

    for ped, slots in pairs(seen) do
        if slots[PASS_SEEN] ~= pass then
            seen[ped] = nil
        end
    end

    pass = pass + 1

    while unsentCount > 0 and pending < L.MAX_PENDING do
        local count <const> = math.min(unsentCount, L.MAX_KEYS, L.MAX_PENDING - pending)

        m:EmitServer(L.EVENT, table.unpack(unsent, unsentCount - count + 1, unsentCount))
        unsentCount = unsentCount - count
        pending = pending + count
    end
end

m:OnNet(L.EVENT, function(...)
    local reply <const> = { ... }

    for i = 1, #reply, 2 do
        local key <const>, records <const> = reply[i], reply[i + 1]

        if type(state[key]) == 'table' then
            pending = pending - 1

            if records then
                local prefix <const> = folderNames[L.Split(key)] .. '^'
                local position = 1

                while position <= #records do
                    local name, cache

                    name, cache, position = readRecord(records, position)
                    RegisterStreamingFileFromCache(pack, prefix .. name, cache)
                end
            else
                state[key] = false
            end
        end
    end

    local frame <const> = GetFrameCount()

    repeat
        Wait(0)
    until GetFrameCount() ~= frame

    for i = 1, #reply, 2 do
        local waiting <const> = state[reply[i]]

        if type(waiting) == 'table' then
            state[reply[i]] = pass

            for j = 1, #waiting, 3 do
                redraw(waiting[j], waiting[j + 1], waiting[j + 2])
            end
        end
    end
end)

AddEventHandler('onClientResourceStart', function(name)
    if name == GetConvar(L.PACK_CONVAR, L.DEFAULT_PACK) then
        load()
    end
end)

AddEventHandler('onClientResourceStop', function(name)
    if name == pack then
        unload()
    end
end)

load()
