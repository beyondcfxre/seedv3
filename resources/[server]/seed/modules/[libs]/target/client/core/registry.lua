--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')
m.core = m.core or {}

local Validate = m.core.validate
Validate.Own()

local Registry = { version = 0, seq = 0 }
m.core.registry = Registry

local buckets = { model = {}, entity = {}, type = {} }
local zones = {}
local registered = {}

local TYPE_NAMES <const> = { [1] = 'ped', [2] = 'vehicle', [3] = 'object' }

function Registry.NextSeq()
    Registry.seq = Registry.seq + 1

    return Registry.seq
end

local changedTargets = {}

function Registry.Touch(target)
    Registry.version = Registry.version + 1

    if target then
        changedTargets[target] = true
    end
end

function Registry.TakeChanged()
    if next(changedTargets) == nil then
        return nil
    end

    local taken = changedTargets
    changedTargets = {}

    return taken
end

local function removeFrom(list, target)
    for i = #list, 1, -1 do
        if list[i] == target then
            table.remove(list, i)
            return
        end
    end
end

local function addToBucket(bucketName, key, target)
    local bucket = buckets[bucketName]
    local list = bucket[key]

    if not list then
        list = {}
        bucket[key] = list
    end

    list[#list + 1] = target
end

local function removeFromBucket(bucketName, key, target)
    local bucket = buckets[bucketName]
    local list = bucket[key]

    if list then
        removeFrom(list, target)

        if #list == 0 then
            bucket[key] = nil
        end
    end
end

function Registry.Index(target)
    local kind = target.kind
    registered[target] = true

    if kind == 'zone' then
        target._indexed = true
        zones[#zones + 1] = target
    elseif kind == 'type' then
        target._indexed = true
        addToBucket('type', target.typeName, target)
    elseif kind == 'model' then
        local models = target.models
        target._indexed = models
        for hash in pairs(models) do
            addToBucket('model', hash, target)
        end
    elseif kind == 'entity' then
        local entities = target.entities
        target._indexed = entities
        for entity in pairs(entities) do
            addToBucket('entity', entity, target)
        end
    else
        local selectors = target:_selectors()
        target._indexed = selectors
        for i = 1, #selectors do
            addToBucket(selectors[i][1], selectors[i][2], target)
        end
    end

    Registry.Touch(target)
end

function Registry.Unindex(target)
    local indexed = target._indexed

    if not indexed then
        return
    end

    target._indexed = nil
    registered[target] = nil

    local kind = target.kind

    if kind == 'zone' then
        removeFrom(zones, target)
    elseif kind == 'type' then
        removeFromBucket('type', target.typeName, target)
    elseif kind == 'model' then
        for hash in pairs(indexed) do
            removeFromBucket('model', hash, target)
        end
    elseif kind == 'entity' then
        for entity in pairs(indexed) do
            removeFromBucket('entity', entity, target)
        end
    else
        for i = 1, #indexed do
            removeFromBucket(indexed[i][1], indexed[i][2], target)
        end
    end

    Registry.Touch(target)
end

function Registry.Reindex(target)
    if target._indexed then
        Registry.Unindex(target)
        Registry.Index(target)
    end
end

local function bySeq(a, b)
    return a.seq < b.seq
end

local function append(out, count, list)
    for i = 1, #list do
        count = count + 1
        out[count] = list[i]
    end

    return count
end

function Registry.Collect(entity, entityType, model, isPlayer, out)
    out = out or {}

    for i = #out, 1, -1 do
        out[i] = nil
    end

    local count, lists = 0, 0
    local list = buckets.entity[entity]

    if list then
        count, lists = append(out, count, list), lists + 1
    end

    list = buckets.model[model]

    if list then
        count, lists = append(out, count, list), lists + 1
    end

    list = buckets.type[TYPE_NAMES[entityType]]

    if list then
        count, lists = append(out, count, list), lists + 1
    end

    if isPlayer then
        list = buckets.type.player

        if list then
            count, lists = append(out, count, list), lists + 1
        end
    end

    if lists > 1 then
        table.sort(out, bySeq)
    end

    return out
end

function Registry.Zones()
    return zones
end

function Registry.Targets()
    return registered
end
