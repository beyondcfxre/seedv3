--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

ShopApparel = {
    FILE_TYPE = 'SHOP_PED_APPAREL_SPAK_FILE',
    generation = 0,
}

local files = {}

local loadedModels = {}

local readyByModel = {}

local readyFiles = {}

local NO_FILES <const> = {}

local function rebuildReady()
    readyFiles = {}
    readyByModel = {}

    for i = 1, #files do
        local file = files[i]
        if file.reader then
            readyFiles[#readyFiles + 1] = file

            local list = readyByModel[file.model]
            if not list then
                list = {}
                readyByModel[file.model] = list
            end
            list[#list + 1] = file
        end
    end

    ShopApparel.generation = ShopApparel.generation + 1
end

local function readFile(resource, path)
    local reader, err = Spak.Reader(Utils.LoadBinaryFile(resource, path))
    if not reader then
        IO.Warn(('shop apparel: cannot load %s from %s: %s'):format(path, resource, err))
    end

    return reader
end

local function readyFilesOf(model)
    if model == nil then
        return readyFiles
    end

    return readyByModel[Spak.I32(model)] or NO_FILES
end

function ShopApparel.RegisterFile(resource, path)
    for i = 1, #files do
        local file = files[i]
        if file.resource == resource and file.path == path then
            return file
        end
    end

    local reader = readFile(resource, path)
    if not reader then
        return nil
    end

    local file = { resource = resource, path = path, model = Spak.I32(GetHashKey(reader.pedName)), dlc = reader.dlcName, reader = reader }
    files[#files + 1] = file

    if not IS_SERVER and not loadedModels[file.model] then
        file.reader = nil
        return file
    end

    rebuildReady()
    SEED.Emit('shopApparelChanged', file.model)

    return file
end

function ShopApparel.UnregisterResource(resource)
    local changedModels = {}

    for i = #files, 1, -1 do
        local file = files[i]
        if file.resource == resource then
            table.remove(files, i)

            if file.reader then
                changedModels[file.model] = true
            end
        end
    end

    if next(changedModels) then
        rebuildReady()

        for model in pairs(changedModels) do
            SEED.Emit('shopApparelChanged', model)
        end
    end
end

function ShopApparel.ReloadFile(file)
    if not file.reader then
        return
    end

    file.reader = readFile(file.resource, file.path)
    rebuildReady()
    SEED.Emit('shopApparelChanged', file.model)
end

function ShopApparel.LoadModel(model)
    model = Spak.I32(model)

    if not loadedModels[model] then
        loadedModels[model] = true

        local loaded = false
        for i = 1, #files do
            local file = files[i]
            if file.model == model and not file.reader then
                file.reader = readFile(file.resource, file.path)
                loaded = loaded or file.reader ~= nil
            end
        end

        if loaded then
            rebuildReady()
        end
    end

    return readyByModel[model] ~= nil
end

function ShopApparel.LoadAllModels()
    for i = 1, #files do
        ShopApparel.LoadModel(files[i].model)
    end
end

function ShopApparel.GetFiles()
    return files
end

function ShopApparel.FindApparel(hash, model)
    local list = readyFilesOf(model)
    for i = 1, #list do
        local file = list[i]
        local index = file.reader.FindApparel(hash)
        if index then
            return file, index
        end
    end

    return nil, nil
end

local gateFilter = nil

local gateOverrides = {}
local gateOverridesGeneration = -1

function ShopApparel.SetCollectionGateFilter(filter)
    gateFilter = filter
    gateOverridesGeneration = -1
end

local function isGateAllowed(gate)
    return gate == nil or gateFilter == nil or gateFilter(gate) == true
end
ShopApparel.IsGateAllowed = isGateAllowed

local function getGateOverrides()
    if gateOverridesGeneration == ShopApparel.generation then
        return gateOverrides
    end

    gateOverrides = {}
    gateOverridesGeneration = ShopApparel.generation

    for i = 1, #readyFiles do
        local file = readyFiles[i]
        local reader = file.reader

        for ci = 0, reader.collectionCount - 1 do
            local _, gate, brandSet, order, drawStart, drawEnd = reader.Collection(ci)
            if gate and isGateAllowed(gate) then
                local brandMask = reader.BrandMask(brandSet)

                for d = drawStart, drawEnd - 1 do
                    local refStart, refCount = reader.Drawable(d)
                    for r = refStart, refStart + refCount - 1 do
                        local key = Spak.U32(reader.CatalogHashAt(reader.Ref(r)))
                        local override = gateOverrides[key]
                        if not override then
                            override = { order = Spak.ORDER_NONE, brandMask = 0 }
                            gateOverrides[key] = override
                        end

                        if order < override.order then
                            override.order, override.file, override.drawIdx = order, file, d
                        end
                        override.brandMask = override.brandMask | brandMask
                    end
                end
            end
        end
    end

    return gateOverrides
end

function ShopApparel.HasGateOverride(hash)
    return getGateOverrides()[Spak.U32(hash)] ~= nil
end

function ShopApparel.FindCatalog(hash, model)
    local list = readyFilesOf(model)
    local owner, ownerIndex, brandMask = nil, nil, 0
    local drawFile, drawIdx, drawOrder = nil, nil, Spak.ORDER_NONE

    for i = 1, #list do
        local file = list[i]
        local reader = file.reader
        local index = reader.FindCatalog(hash)
        if index then
            if not owner then
                owner, ownerIndex = file, index
            end

            local _, d, brandSet, _, order = reader.CatalogAt(index)
            if order < drawOrder then
                drawFile, drawIdx, drawOrder = file, d, order
            end
            brandMask = brandMask | reader.BrandMask(brandSet)
        end
    end

    if owner then
        local override = getGateOverrides()[Spak.U32(hash)]
        if override then
            if override.order < drawOrder then
                drawFile, drawIdx, drawOrder = override.file, override.drawIdx, override.order
            end
            brandMask = brandMask | override.brandMask
        end

        if not drawFile then
            return nil, nil, 0, nil, nil
        end
    end

    return owner, ownerIndex, brandMask, drawFile, drawIdx
end

function ShopApparel.GetCatalogInfo(hash, model)
    local file, index, brandMask, drawFile, drawIdx = ShopApparel.FindCatalog(hash, model)
    if not file then
        return false, nil, false, false, nil, 0, 0, hash, false, false, nil
    end

    local reader = drawFile.reader
    local _, _, _, hashPriceIdx = file.reader.CatalogAt(index)
    local refStart, _, slot, bagWeight, flags, drawPriceIdx = reader.Drawable(drawIdx)
    local isProp = flags & Spak.DRAW_PROP ~= 0
    local price
    if hashPriceIdx ~= 0 then
        price = file.reader.Price(hashPriceIdx)
    else
        price = reader.Price(drawPriceIdx)
    end

    local apparelFile, apparelIndex = ShopApparel.FindApparel(hash, model)
    if apparelFile then
        local _, apparelSlot, apparelIsProp, _, _, _, _, cost = apparelFile.reader.ApparelAt(apparelIndex)
        slot, isProp = apparelSlot, apparelIsProp
        if not price and cost ~= 0 then
            price = cost
        end
    elseif slot == Spak.SLOT_UNKNOWN then
        slot = nil
    end

    local mainHash = reader.CatalogAt(reader.Ref(refStart))

    return true, slot, isProp, flags & Spak.DRAW_FAKE ~= 0, price, bagWeight, brandMask, mainHash, flags & Spak.DRAW_BUY_WITHOUT_TOP ~= 0, flags & Spak.DRAW_HELMET ~= 0, Spak.UndershirtOf(flags)
end

function ShopApparel.ForEachCatalogHash(model, fn)
    local list = readyFilesOf(model)
    for i = 1, #list do
        local reader = list[i].reader
        local hashAt = reader.CatalogHashAt
        for index = 0, reader.hashCount - 1 do
            fn(hashAt(index))
        end
    end
end

function ShopApparel.GetCatalogName(hash, model)
    local file, index = ShopApparel.FindCatalog(hash, model)
    if not file then
        return nil
    end

    return file.reader.Name(index)
end

function ShopApparel.FindHashForVariation(model, dlcName, slot, isProp, localDrawable, texture)
    local wanted <const> = dlcName:lower()
    local list = readyFilesOf(model)
    for i = 1, #list do
        local file = list[i]
        if file.dlc:lower() == wanted then
            local index = file.reader.FindApparelByVariation(slot, isProp, localDrawable, texture)
            if index then
                return (file.reader.ApparelAt(index))
            end
        end
    end

    return nil
end

function ShopApparel.FindFakeHashByEnum(model, slot, isProp, enum)
    local list = readyFilesOf(model)
    for i = 1, #list do
        local file = list[i]
        if file.dlc == '' then
            local index = file.reader.FindFakeByEnum(slot, isProp, enum)
            if index then
                return (file.reader.ApparelAt(index))
            end
        end
    end

    return nil
end

function ShopApparel.GetCollections(model)
    local list = readyFilesOf(model)
    local byName, collections = {}, {}

    for i = 1, #list do
        local file = list[i]
        local reader = file.reader

        for ci = 0, reader.collectionCount - 1 do
            local name, gate, brandSet, order, drawStart, drawEnd = reader.Collection(ci)
            local collection = byName[name]

            if not collection then
                collection = { name = name, gate = gate, order = order, brandMask = 0, segments = {} }
                byName[name] = collection
                collections[#collections + 1] = collection
            elseif order < collection.order then
                collection.order = order
            end

            collection.brandMask = collection.brandMask | reader.BrandMask(brandSet)
            collection.segments[#collection.segments + 1] = { file = file, drawStart = drawStart, drawEnd = drawEnd }
        end
    end

    table.sort(collections, function(a, b)
        return a.order < b.order
    end)

    return collections
end

function ShopApparel.ForEachCollectionDrawable(collection, fn)
    local entries = {}

    for s, segment in ipairs(collection.segments) do
        for d = segment.drawStart, segment.drawEnd - 1 do
            local _, _, _, _, flags, _, order = segment.file.reader.Drawable(d)
            local key = (((flags & Spak.DRAW_PROP ~= 0 and 0x10000 or 0) + order) << 8) + s
            entries[#entries + 1] = { key = key, file = segment.file, drawIdx = d }
        end
    end

    table.sort(entries, function(a, b) return a.key < b.key end)

    for i = 1, #entries do
        fn(entries[i].file, entries[i].drawIdx)
    end
end

local function onDataFile(resourceName, _, filePath)
    ShopApparel.RegisterFile(resourceName, filePath)
end

SEED.RegisterDataFileLoader({ ShopApparel.FILE_TYPE }, onDataFile, { key = 'seed_data_file' })

SEED.LoadDataFile(CURRENT_RESOURCE, ShopApparel.FILE_TYPE, ('shared/data/%s/apparel/*.spak'):format(GAMENAME), onDataFile)

SEED.On('resourceMetadataUnmounting', function(resourceName, metadataKey, metadataValue)
    if metadataKey == 'seed_data_file' and metadataValue == ShopApparel.FILE_TYPE then
        ShopApparel.UnregisterResource(resourceName)
    end
end)

if not IS_SERVER then
    SEED.On('modelUpdated', function(model)
        ShopApparel.LoadModel(model)
    end)
end
