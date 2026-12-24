--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local spack, sunpack, spacksize = string.pack, string.unpack, string.packsize
local srep, ssub, sbyte = string.rep, string.sub, string.byte
local tconcat, tunpack, tsort = table.concat, table.unpack, table.sort
local mmax = math.max

Spak = {
    MAGIC = 'SPAK',
    VERSION = 1,
    DRAW_FAKE = 1,
    DRAW_BUY_WITHOUT_TOP = 2,
    DRAW_HAS_NAMES = 4,
    DRAW_PROP = 8,
    DRAW_HELMET = 16,
    DRAW_UR_SET = 32,
    DRAW_UR = 64,
    SLOT_UNKNOWN = 0xFF,
    ORDER_NONE = 0xFFFF,
}

local U32 <const> = 0xFFFFFFFF
local PROP_BIT <const> = 0x80

function Spak.U32(hash)
    return hash & U32
end

function Spak.I32(value)
    value = value & U32
    return value >= 0x80000000 and value - 0x100000000 or value
end

local u32, i32 = Spak.U32, Spak.I32

function Spak.UndershirtOf(flags)
    if flags & Spak.DRAW_UR_SET == 0 then
        return nil
    end

    return flags & Spak.DRAW_UR ~= 0
end

local function packU32s(values, n)
    local parts = {}
    for i = 1, n do parts[i] = spack('<I4', values[i]) end
    return tconcat(parts)
end

local function pad4(s)
    local r = #s % 4
    return r == 0 and s or (s .. srep('\0', 4 - r))
end

local function widthOf(maxValue)
    if maxValue <= 0xFF then return 'B' end
    if maxValue <= 0xFFFF then return 'H' end
    assert(maxValue <= U32, 'spak: value exceeds u32')
    return 'I4'
end

local function encodeTable(columns, n)
    while #columns > 0 and columns[#columns].optional do
        local values, used = columns[#columns].values, false
        for i = 1, n do
            if (values[i] or 0) ~= 0 then
                used = true
                break
            end
        end
        if used then break end
        columns[#columns] = nil
    end

    local fmt = { '<' }
    for c = 1, #columns do
        local column = columns[c]
        local code = column.code
        if not code then
            local mx = 0
            for i = 1, n do mx = mmax(mx, column.values[i] or 0) end
            code = widthOf(mx)
        end
        fmt[c + 1] = code
    end
    fmt = tconcat(fmt)

    local nc = #columns
    local parts, row = {}, {}
    for i = 1, n do
        for c = 1, nc do row[c] = columns[c].values[i] or 0 end
        parts[i] = spack(fmt, tunpack(row, 1, nc))
    end

    return pad4(spack('<I4BB', n, spacksize(fmt), #fmt) .. fmt) .. tconcat(parts)
end

local function encodeKidx(keys)
    local n = #keys
    local bits = 0
    while bits < 16 and (1 << (bits + 1)) * 8 <= n do
        bits = bits + 1
    end
    local buckets, shift = 1 << bits, 32 - bits
    local dir, i = {}, 1
    for b = 0, buckets - 1 do
        while i <= n and (keys[i] >> shift) < b do
            i = i + 1
        end
        dir[b + 1] = i - 1
    end
    dir[buckets + 1] = n
    return spack('<I4Bxxx', n, bits) .. packU32s(dir, buckets + 1) .. packU32s(keys, n)
end

local function newPool()
    local list, ids = {}, {}
    local pool = {}

    function pool.Add(value)
        if value == nil or value == '' then return 0 end
        value = tostring(value)
        local id = ids[value]
        if not id then
            id = #list + 1
            list[id], ids[value] = value, id
        end
        return id
    end

    function pool.Encode()
        local offsets = { 0 }
        for i = 1, #list do offsets[i + 1] = offsets[i] + #list[i] end
        return spack('<I4', #list) .. packU32s(offsets, #list + 1) .. tconcat(list)
    end

    return pool
end

local function encodeContainer(sections)
    local n = #sections
    local offset = 12 + n * 12

    local directory, payloads = {}, {}
    for i = 1, n do
        local section = sections[i]
        directory[i] = spack('<c4I4I4', section.tag, offset, #section.data)
        payloads[i] = pad4(section.data)
        offset = offset + #payloads[i]
    end

    return spack('<c4HHI4', Spak.MAGIC, Spak.VERSION, n, offset) .. tconcat(directory) .. tconcat(payloads)
end

local function variationKey(slotByte, drawable, texture)
    return (slotByte << 24) | (drawable << 8) | texture
end

local function encodeComponentRefs(parts, list)
    parts[#parts + 1] = spack('<B', #list)
    for i = 1, #list do
        local ref = list[i]
        parts[#parts + 1] = spack('<I4HB', u32(ref.hash or 0), ref.enum or 0, ref.slot or 0)
    end
end

function Spak.Encode(model)
    local strings = newPool()
    local stats = { apparel = 0, collections = 0, drawables = 0, hashes = 0 }
    local sections = {
        { tag = 'META', data = encodeTable({ { code = 'H', values = { strings.Add(model.pedName) } }, { code = 'H', values = { strings.Add(model.dlcName) } } }, 1) },
    }

    local apparel = model.apparel or {}
    if #apparel > 0 then
        local byHash, keys = {}, {}
        for i = 1, #apparel do
            local entry = apparel[i]
            local hash = u32(entry.hash)
            if not byHash[hash] then
                byHash[hash] = entry
                keys[#keys + 1] = hash
            end
        end
        tsort(keys)

        local n = #keys
        local extras = newPool()
        local cSlot, cDraw, cTex, cExt, cLabel, cCost, cEnum = {}, {}, {}, {}, {}, {}, {}
        local variations = {}

        for i = 1, n do
            local entry = byHash[keys[i]]
            local tags, forced, variants = entry.tags or {}, entry.forced or {}, entry.variants or {}
            local ext = 0
            if #tags + #forced + #variants > 0 then
                local parts = { spack('<B', #tags) }
                for t = 1, #tags do parts[#parts + 1] = spack('<I4', u32(tags[t])) end
                encodeComponentRefs(parts, forced)
                encodeComponentRefs(parts, variants)
                ext = extras.Add(tconcat(parts))
            end

            local slotByte = entry.slot | (entry.prop and PROP_BIT or 0)
            cSlot[i], cDraw[i], cTex[i], cExt[i] = slotByte, entry.drawable, entry.texture, ext
            cLabel[i], cCost[i], cEnum[i] = strings.Add(entry.label), entry.cost or 0, entry.enum and entry.enum + 1 or 0
            variations[i - 1] = variationKey(slotByte, entry.drawable, entry.texture)
        end

        local perm = {}
        for i = 1, n do perm[i] = i - 1 end
        tsort(perm, function(a, b)
            local ka, kb = variations[a], variations[b]
            if ka ~= kb then return ka < kb end
            return a < b
        end)

        sections[#sections + 1] = { tag = 'AKEY', data = encodeKidx(keys) }
        sections[#sections + 1] = { tag = 'AREC', data = encodeTable({
            { code = 'B', values = cSlot }, { values = cDraw }, { code = 'B', values = cTex }, { values = cExt },
            { values = cLabel, optional = true }, { values = cCost, optional = true }, { values = cEnum, optional = true },
        }, n) }
        sections[#sections + 1] = { tag = 'ARVP', data = encodeTable({ { values = perm } }, n) }
        sections[#sections + 1] = { tag = 'AEXT', data = extras.Encode() }
        stats.apparel = n
    end

    local collections = model.collections or {}
    if #collections > 0 then
        local prices, priceIds = {}, {}
        local function priceId(price)
            if price == nil then return 0 end
            local id = priceIds[price]
            if not id then
                id = #prices + 1
                prices[id] = price
                priceIds[price] = id
            end
            return id
        end

        local brandSets = newPool()
        local function brandSetId(set)
            local ids = {}
            for brand in pairs(set) do ids[#ids + 1] = brand end
            if #ids == 0 then return 0 end
            tsort(ids)
            return brandSets.Add(string.char(tunpack(ids)))
        end

        local cName, cGate, cBrand, cOrder, cStart = {}, {}, {}, {}, {}
        local dStart, dCount, dSlot, dW, dFlags, dPrice, dOrder = {}, {}, {}, {}, {}, {}, {}
        local refHash = {}
        local infoByHash, hashes = {}, {}
        local nDraw, nRef = 0, 0

        for ci = 1, #collections do
            local collection = collections[ci]
            local collectionBrands = {}
            for _, brand in ipairs(collection.brands or {}) do collectionBrands[brand] = true end

            local gated = collection.gate ~= nil and collection.gate ~= ''
            local collectionOrder = collection.order or (ci - 1)
            assert(collectionOrder < Spak.ORDER_NONE, 'spak: too many collections')

            cStart[ci] = nDraw
            local drawables = collection.drawables or {}

            for di = 1, #drawables do
                local drawable = drawables[di]
                local texs = drawable.texs or {}
                assert(#texs <= 0xFF, 'spak: too many textures in one drawable')

                nDraw = nDraw + 1
                dStart[nDraw], dCount[nDraw] = nRef, #texs
                dSlot[nDraw] = drawable.slot or Spak.SLOT_UNKNOWN
                dW[nDraw] = drawable.w or 0
                dFlags[nDraw] = (drawable.fake and Spak.DRAW_FAKE or 0) | (drawable.bwt and Spak.DRAW_BUY_WITHOUT_TOP or 0) | (drawable.prop and Spak.DRAW_PROP or 0)
                    | (drawable.hl and Spak.DRAW_HELMET or 0) | (drawable.ur ~= nil and (Spak.DRAW_UR_SET | (drawable.ur and Spak.DRAW_UR or 0)) or 0)
                dPrice[nDraw] = priceId(drawable.price)
                dOrder[nDraw] = drawable.order or (di - 1)

                for ti = 1, #texs do
                    local tex = texs[ti]
                    local hash = u32(tex.hash)
                    nRef = nRef + 1
                    refHash[nRef] = hash

                    local info = infoByHash[hash]
                    if not info then
                        info = { draw = nDraw - 1, order = Spak.ORDER_NONE, price = tex.price ~= drawable.price and tex.price or nil, brands = {} }
                        infoByHash[hash] = info
                        hashes[#hashes + 1] = hash
                    end
                    if info.name == nil and tex.name ~= nil then
                        info.name = tex.name
                    end
                    if not gated then
                        if info.order == Spak.ORDER_NONE then
                            info.draw, info.order = nDraw - 1, collectionOrder
                        end
                        for brand in pairs(collectionBrands) do info.brands[brand] = true end
                    end
                end
            end

            cName[ci], cGate[ci] = strings.Add(collection.name), strings.Add(collection.gate)
            cBrand[ci], cOrder[ci] = brandSetId(collectionBrands), collectionOrder
        end

        tsort(hashes)
        local indexOf = {}
        for i = 1, #hashes do indexOf[hashes[i]] = i - 1 end

        local hDraw, hBrand, hPrice, hOrder, nIdx, nStr = {}, {}, {}, {}, {}, {}
        for i = 1, #hashes do
            local info = infoByHash[hashes[i]]
            hDraw[i], hBrand[i], hPrice[i], hOrder[i] = info.draw, brandSetId(info.brands), priceId(info.price), info.order
            if info.name ~= nil then
                nIdx[#nIdx + 1], nStr[#nStr + 1] = i - 1, strings.Add(info.name)
            end
        end

        local refIdx = {}
        for r = 1, nRef do refIdx[r] = indexOf[refHash[r]] end

        for d = 1, nDraw do
            for r = dStart[d] + 1, dStart[d] + dCount[d] do
                if infoByHash[refHash[r]].name ~= nil then
                    dFlags[d] = dFlags[d] | Spak.DRAW_HAS_NAMES
                    break
                end
            end
        end

        sections[#sections + 1] = { tag = 'PRCE', data = encodeTable({ { code = 'I4', values = prices } }, #prices) }
        sections[#sections + 1] = { tag = 'BRND', data = brandSets.Encode() }
        sections[#sections + 1] = { tag = 'COLL', data = encodeTable({
            { code = 'H', values = cName }, { code = 'H', values = cGate }, { values = cBrand }, { values = cOrder }, { values = cStart },
        }, #collections) }
        sections[#sections + 1] = { tag = 'DRAW', data = encodeTable({
            { values = dStart }, { code = 'B', values = dCount }, { code = 'B', values = dSlot }, { code = 'B', values = dW },
            { code = 'B', values = dFlags }, { values = dPrice }, { values = dOrder },
        }, nDraw) }
        sections[#sections + 1] = { tag = 'TREF', data = encodeTable({ { values = refIdx } }, nRef) }
        sections[#sections + 1] = { tag = 'HKEY', data = encodeKidx(hashes) }
        sections[#sections + 1] = { tag = 'HREC', data = encodeTable({
            { values = hDraw }, { values = hBrand }, { code = 'H', values = hOrder }, { values = hPrice, optional = true },
        }, #hashes) }
        sections[#sections + 1] = { tag = 'HNAM', data = encodeTable({ { values = nIdx }, { code = 'H', values = nStr } }, #nIdx) }

        stats.collections, stats.drawables, stats.hashes = #collections, nDraw, #hashes
    end

    table.insert(sections, 2, { tag = 'STRS', data = strings.Encode() })
    return encodeContainer(sections), stats
end

local function tableHeader(blob, base, minFields)
    local n, recordSize, fmtLen = sunpack('<I4BB', blob, base)
    local fmt = ssub(blob, base + 6, base + 5 + fmtLen)
    if spacksize(fmt) ~= recordSize then
        error('spak: record format does not match its size')
    end
    local fieldCount = select('#', sunpack(fmt, srep('\0', recordSize))) - 1
    if fieldCount < (minFields or 0) then
        error('spak: record has fewer fields than expected')
    end
    local headLen = 6 + fmtLen
    return n, recordSize, fmt, base + headLen + (4 - headLen % 4) % 4, fieldCount
end

local function keyIndex(blob, base)
    local n, bits = sunpack('<I4B', blob, base)
    local dirBase = base + 8
    local keysBase = dirBase + ((1 << bits) + 1) * 4
    local shift = 32 - bits

    local function find(key)
        key = key & U32
        local lo, hi = sunpack('<I4I4', blob, dirBase + ((key >> shift) << 2))
        hi = hi - 1
        while lo <= hi do
            local mid = (lo + hi) >> 1
            local k = sunpack('<I4', blob, keysBase + (mid << 2))
            if k == key then return mid end
            if k < key then lo = mid + 1 else hi = mid - 1 end
        end
        return nil
    end

    local function keyAt(i)
        return (sunpack('<i4', blob, keysBase + (i << 2)))
    end

    return find, keyAt, n
end

local function poolIndex(blob, base)
    local n = sunpack('<I4', blob, base)
    local offsetsBase = base + 4
    local bytesBase = offsetsBase + (n + 1) * 4
    return function(id)
        local a, b = sunpack('<I4I4', blob, offsetsBase + (id - 1) * 4)
        return bytesBase + a, bytesBase + b
    end
end

local function notFound()
    return nil
end

function Spak.Reader(blob)
    if type(blob) ~= 'string' then
        return nil, 'file not found'
    end

    if #blob < 12 then
        return nil, 'truncated file'
    end

    local magic, version, count, size = sunpack('<c4HHI4', blob)
    if magic ~= Spak.MAGIC then return nil, 'not a SPAK file' end
    if version ~= Spak.VERSION then return nil, ('unsupported SPAK version %d'):format(version) end
    if size ~= #blob then return nil, ('size mismatch (%d bytes, header says %d)'):format(#blob, size) end

    local sec, pos = {}, 13
    for _ = 1, count do
        local tag, offset, length
        tag, offset, length, pos = sunpack('<c4I4I4', blob, pos)
        if offset + length > size then
            return nil, ('section %s out of bounds'):format(tag)
        end
        sec[tag] = offset + 1
    end

    if not sec.META or not sec.STRS then
        return nil, 'missing META/STRS sections'
    end

    local ok, reader = pcall(function()
        local self = {
            apparelCount = 0, hashCount = 0, collectionCount = 0,
            FindApparel = notFound, FindApparelByVariation = notFound, FindFakeByEnum = notFound, FindCatalog = notFound,
        }

        local strAt = poolIndex(blob, sec.STRS)
        local function str(id)
            if id == 0 then return nil end
            local a, b = strAt(id)
            return ssub(blob, a, b - 1)
        end

        local _, _, metaFmt, metaBase = tableHeader(blob, sec.META, 2)
        local pedName, dlcName = sunpack(metaFmt, blob, metaBase)
        self.pedName = str(pedName) or error('spak: no ped name')
        self.dlcName = str(dlcName) or ''

        if sec.AKEY then
            local find, keyAt, n = keyIndex(blob, sec.AKEY)
            local _, recSize, recFmt, recBase, recFields = tableHeader(blob, sec.AREC, 4)
            local _, permSize, permFmt, permBase = tableHeader(blob, sec.ARVP, 1)
            local block = poolIndex(blob, sec.AEXT)
            local hasOptional = recFields >= 7
            self.apparelCount = n

            self.FindApparel = find

            if hasOptional then
                function self.ApparelAt(i)
                    local slot, drawable, texture, ext, label, cost, enum = sunpack(recFmt, blob, recBase + i * recSize)
                    return keyAt(i), slot & 0x7F, slot >= PROP_BIT, drawable, texture, ext, str(label), cost, enum > 0 and enum - 1 or nil
                end
            else
                function self.ApparelAt(i)
                    local slot, drawable, texture, ext = sunpack(recFmt, blob, recBase + i * recSize)
                    return keyAt(i), slot & 0x7F, slot >= PROP_BIT, drawable, texture, ext, nil, 0, nil
                end
            end

            local function permKey(p)
                local i = sunpack(permFmt, blob, permBase + p * permSize)
                local slot, drawable, texture = sunpack(recFmt, blob, recBase + i * recSize)
                return variationKey(slot, drawable, texture), i
            end

            function self.FindApparelByVariation(slot, isProp, drawable, texture)
                local want = variationKey(slot | (isProp and PROP_BIT or 0), drawable, texture)
                local lo, hi = 0, n - 1
                while lo <= hi do
                    local mid = (lo + hi) >> 1
                    local k, i = permKey(mid)
                    if k == want then return i end
                    if k < want then lo = mid + 1 else hi = mid - 1 end
                end
                return nil
            end

            function self.FindFakeByEnum(slot, isProp, enum)
                if not hasOptional then return nil end
                local slotByte = slot | (isProp and PROP_BIT or 0)
                local first = variationKey(slotByte, 0, 0)
                local lo, hi = 0, n
                while lo < hi do
                    local mid = (lo + hi) >> 1
                    if permKey(mid) < first then lo = mid + 1 else hi = mid end
                end
                local p = lo + enum
                if p >= n then return nil end
                local i = sunpack(permFmt, blob, permBase + p * permSize)
                local s, _, _, _, _, _, e = sunpack(recFmt, blob, recBase + i * recSize)
                if s == slotByte and e == enum + 1 then
                    return i
                end
                return nil
            end

            function self.HasTag(ext, tag)
                if ext == 0 then return false end
                tag = tag & U32
                local p = block(ext)
                for t = 0, sbyte(blob, p) - 1 do
                    if sunpack('<I4', blob, p + 1 + t * 4) == tag then return true end
                end
                return false
            end

            local function refsBase(ext, list)
                local p = block(ext)
                p = p + 1 + sbyte(blob, p) * 4
                if list == 2 then
                    p = p + 1 + sbyte(blob, p) * 7
                end
                return p
            end

            function self.RefCount(ext, list)
                if ext == 0 then return 0 end
                return sbyte(blob, refsBase(ext, list))
            end

            function self.RefAt(ext, list, i)
                if ext == 0 then return nil end
                local p = refsBase(ext, list)
                if i < 0 or i >= sbyte(blob, p) then return nil end
                local hash, enum, slot = sunpack('<I4HB', blob, p + 1 + i * 7)
                return i32(hash), enum, slot
            end

            function self.Tags(ext)
                local tags = {}
                if ext == 0 then return tags end
                local p = block(ext)
                for t = 0, sbyte(blob, p) - 1 do
                    tags[t + 1] = i32(sunpack('<I4', blob, p + 1 + t * 4))
                end
                return tags
            end
        end

        if sec.HKEY then
            local find, keyAt, n = keyIndex(blob, sec.HKEY)
            local _, hrecSize, hrecFmt, hrecBase, hrecFields = tableHeader(blob, sec.HREC, 3)
            local nameCount, nameSize, nameFmt, nameBase = tableHeader(blob, sec.HNAM, 2)
            local drawCount, drawSize, drawFmt, drawBase = tableHeader(blob, sec.DRAW, 7)
            local _, refSize, refFmt, refBase = tableHeader(blob, sec.TREF, 1)
            local _, priceSize, priceFmt, priceBase = tableHeader(blob, sec.PRCE, 1)
            local collCount, collSize, collFmt, collBase = tableHeader(blob, sec.COLL, 5)
            local brandBlock = poolIndex(blob, sec.BRND)
            local hasHashPrice = hrecFields >= 4
            self.hashCount, self.collectionCount = n, collCount

            self.FindCatalog = find

            self.CatalogHashAt = keyAt

            if hasHashPrice then
                function self.CatalogAt(i)
                    local d, b, o, p = sunpack(hrecFmt, blob, hrecBase + i * hrecSize)
                    return keyAt(i), d, b, p, o
                end
            else
                function self.CatalogAt(i)
                    local d, b, o = sunpack(hrecFmt, blob, hrecBase + i * hrecSize)
                    return keyAt(i), d, b, 0, o
                end
            end

            function self.Drawable(d)
                return sunpack(drawFmt, blob, drawBase + d * drawSize)
            end

            function self.Ref(r)
                return (sunpack(refFmt, blob, refBase + r * refSize))
            end

            function self.Price(id)
                if id == 0 then return nil end
                return (sunpack(priceFmt, blob, priceBase + (id - 1) * priceSize))
            end

            function self.Name(i)
                local lo, hi = 0, nameCount - 1
                while lo <= hi do
                    local mid = (lo + hi) >> 1
                    local idx, sid = sunpack(nameFmt, blob, nameBase + mid * nameSize)
                    if idx == i then return str(sid) end
                    if idx < i then lo = mid + 1 else hi = mid - 1 end
                end
                return nil
            end

            function self.BrandMask(id)
                if id == 0 then return 0 end
                local a, b = brandBlock(id)
                local mask = 0
                for p = a, b - 1 do
                    mask = mask | (1 << sbyte(blob, p))
                end
                return mask
            end

            function self.BrandIds(id)
                local ids = {}
                if id == 0 then return ids end
                local a, b = brandBlock(id)
                for p = a, b - 1 do
                    ids[#ids + 1] = sbyte(blob, p)
                end
                return ids
            end

            function self.Collection(ci)
                local name, gate, brandSet, order, drawStart = sunpack(collFmt, blob, collBase + ci * collSize)
                local drawEnd = drawCount
                if ci + 1 < collCount then
                    drawEnd = select(5, sunpack(collFmt, blob, collBase + (ci + 1) * collSize))
                end
                return str(name) or '', str(gate), brandSet, order, drawStart, drawEnd
            end
        end

        return self
    end)

    if not ok then
        return nil, tostring(reader)
    end

    return reader
end

function Spak.Decode(reader)
    local model = { pedName = reader.pedName, dlcName = reader.dlcName, apparel = {}, collections = {} }

    for i = 0, reader.apparelCount - 1 do
        local hash, slot, isProp, drawable, texture, ext, label, cost, enum = reader.ApparelAt(i)
        local entry = {
            hash = hash, prop = isProp, slot = slot, drawable = drawable, texture = texture,
            label = label, cost = cost ~= 0 and cost or nil, enum = enum,
        }
        if ext ~= 0 then
            entry.tags = reader.Tags(ext)
            for list, key in ipairs({ 'forced', 'variants' }) do
                local refs = {}
                for r = 0, reader.RefCount(ext, list) - 1 do
                    local refHash, refEnum, refSlot = reader.RefAt(ext, list, r)
                    refs[r + 1] = { hash = refHash, enum = refEnum, slot = refSlot }
                end
                entry[key] = refs
            end
        end
        model.apparel[#model.apparel + 1] = entry
    end

    for ci = 0, reader.collectionCount - 1 do
        local name, gate, brandSet, order, drawStart, drawEnd = reader.Collection(ci)
        local collection = { name = name, gate = gate, order = order, brands = reader.BrandIds(brandSet), drawables = {} }

        for d = drawStart, drawEnd - 1 do
            local refStart, refCount, slot, w, flags, priceIdx, drawOrder = reader.Drawable(d)
            local drawablePrice = reader.Price(priceIdx)
            local drawable = {
                prop = flags & Spak.DRAW_PROP ~= 0,
                order = drawOrder,
                slot = slot ~= Spak.SLOT_UNKNOWN and slot or nil,
                w = w ~= 0 and w or nil,
                bwt = flags & Spak.DRAW_BUY_WITHOUT_TOP ~= 0 or nil,
                fake = flags & Spak.DRAW_FAKE ~= 0 or nil,
                hl = flags & Spak.DRAW_HELMET ~= 0 or nil,
                ur = Spak.UndershirtOf(flags),
                price = drawablePrice,
                texs = {},
            }

            for r = refStart, refStart + refCount - 1 do
                local hashIdx = reader.Ref(r)
                local hash, _, _, hashPriceIdx = reader.CatalogAt(hashIdx)
                local price = drawablePrice
                if hashPriceIdx ~= 0 then
                    price = reader.Price(hashPriceIdx)
                end
                drawable.texs[#drawable.texs + 1] = { hash = hash, name = reader.Name(hashIdx), price = price }
            end

            collection.drawables[#collection.drawables + 1] = drawable
        end

        model.collections[#model.collections + 1] = collection
    end

    return model
end
