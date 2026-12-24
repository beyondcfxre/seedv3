--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-sync')

local strpack = string.pack
local strunpack = string.unpack
local strformat = string.format
local tconcat = table.concat
local floor = math.floor
local sqrt = math.sqrt
local type = type
local load = load
local vector3 = vector3
local vector4 = vector4

local VEC3_Q_SCALE <const> = 512.0
local VEC3_Q_INV <const> = 1.0 / 512.0
local VEC3_Q_MIN <const> = -8388608
local VEC3_Q_MAX <const> = 8388607
local HEADING_SCALE <const> = 65536.0 / 360.0
local HEADING_INV <const> = 360.0 / 65536.0

m.Priority = {
    P0 = 1,
    P1 = 2,
    P2 = 3,
}
m.PRIORITY = m.Priority

m.PriorityIntervalMs = {
    [m.Priority.P0] = 100,
    [m.Priority.P1] = 500,
    [m.Priority.P2] = 3000,
}

m.PROTOCOL_VERSION = 1

local ID_FORMATS <const> = {
    u16 = 'I2',
    u32 = 'I4',
    str = 's2',
}

local function clampInt(v, lo, hi)
    if type(v) ~= 'number' or v ~= v then
        return 0
    end
    local n = floor(v + 0.5)
    if n < lo then return lo end
    if n > hi then return hi end
    return n
end

local function safeFloat(v)
    if type(v) ~= 'number' or v ~= v or v == math.huge or v == -math.huge then
        return 0.0
    end
    return v
end

local function packCoordQ(v)
    if type(v) ~= 'number' or v ~= v then
        return 0
    end
    local n = floor(v * VEC3_Q_SCALE + 0.5)
    if n < VEC3_Q_MIN then return VEC3_Q_MIN end
    if n > VEC3_Q_MAX then return VEC3_Q_MAX end
    return n
end

local function packHeading16(v)
    if type(v) ~= 'number' or v ~= v or v == math.huge or v == -math.huge then
        return 0
    end
    local deg = v % 360.0
    local n = floor(deg * HEADING_SCALE + 0.5)
    if not (n >= 0 and n < 65536) then return 0 end
    return n
end

local function packNormByte(v)
    if type(v) ~= 'number' or v ~= v then
        return 0
    end
    local n = floor(v * 127.0 + 0.5)
    if n < -127 then return -127 end
    if n > 127 then return 127 end
    return n
end

local function unpackNormal3(nx, ny, nz)
    local x, y, z = nx / 127.0, ny / 127.0, nz / 127.0
    local len = sqrt(x * x + y * y + z * z)
    if len > 1e-5 then
        local inv = 1.0 / len
        return vector3(x * inv, y * inv, z * inv)
    end
    return vector3(0.0, 0.0, 1.0)
end

local CODEC_ENV <const> = {
    strpack = strpack,
    strunpack = strunpack,
    clampInt = clampInt,
    safeFloat = safeFloat,
    packCoordQ = packCoordQ,
    packHeading16 = packHeading16,
    packNormByte = packNormByte,
    unpackNormal3 = unpackNormal3,
    vector3 = vector3,
    vector4 = vector4,
    type = type,
    tostring = tostring,
    VEC3_Q_INV = VEC3_Q_INV,
    HEADING_INV = HEADING_INV,
}

function m.CompileCodec(channelName, idType, fields)
    local idFmt = ID_FORMATS[idType]
    assert(idFmt, ('[world-sync] Invalid idType "%s" for channel "%s"'):format(tostring(idType), channelName))
    assert(type(fields) == 'table', ('[world-sync] Codec fields must be a table for channel "%s"'):format(channelName))

    local fmtParts = { '<', idFmt }
    local encLines = {}
    local encArgs = { 'id' }
    local decVars = { '_id' }
    local decAssigns = {}
    local internFields = {}
    local tmpIdx = 0

    local function nextTmp()
        tmpIdx = tmpIdx + 1
        return 't' .. tmpIdx
    end

    for i = 1, #fields do
        local def = fields[i]
        local fname = def[1]
        local ftype = def[2]
        local farg = def[3]

        assert(type(fname) == 'string' and fname:match('^[%a_][%w_]*$'),
            ('[world-sync] Invalid field name "%s" in channel "%s"'):format(tostring(fname), channelName))

        if ftype == 'u8' then
            fmtParts[#fmtParts + 1] = 'B'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('clampInt(rec.%s, 0, 255)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        elseif ftype == 'u16' then
            fmtParts[#fmtParts + 1] = 'I2'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('clampInt(rec.%s, 0, 65535)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        elseif ftype == 'u32' then
            fmtParts[#fmtParts + 1] = 'I4'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('clampInt(rec.%s, 0, 4294967295)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        elseif ftype == 'i16' then
            fmtParts[#fmtParts + 1] = 'i2'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('clampInt(rec.%s, -32768, 32767)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        elseif ftype == 'i32' then
            fmtParts[#fmtParts + 1] = 'i4'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('clampInt(rec.%s, -2147483648, 2147483647)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        elseif ftype == 'f32' then
            fmtParts[#fmtParts + 1] = 'f'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('safeFloat(rec.%s)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        elseif ftype == 'bool' then
            fmtParts[#fmtParts + 1] = 'B'
            local v = nextTmp()
            encArgs[#encArgs + 1] = ('(rec.%s and 1 or 0)'):format(fname)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = (%s ~= 0)'):format(fname, v)

        elseif ftype == 'bitmask' then
            fmtParts[#fmtParts + 1] = 'B'
            local v = nextTmp()
            if type(farg) == 'table' and #farg > 0 then
                assert(#farg <= 8, ('[world-sync] bitmask "%s" supports at most 8 bits'):format(fname))
                local bitExprs = {}
                for b = 1, #farg do
                    local bname = farg[b]
                    local mask = 1 << (b - 1)
                    bitExprs[#bitExprs + 1] = ('(rec.%s and %d or 0)'):format(bname, mask)
                    decAssigns[#decAssigns + 1] = ('%s = ((%s & %d) ~= 0)'):format(bname, v, mask)
                end
                encArgs[#encArgs + 1] = ('(%s)'):format(tconcat(bitExprs, ' | '))
            else
                encArgs[#encArgs + 1] = ('clampInt(rec.%s, 0, 255)'):format(fname)
                decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)
            end
            decVars[#decVars + 1] = v

        elseif ftype == 'u16_s' then
            local scale = tonumber(farg) or 100.0
            local inv = 1.0 / scale
            fmtParts[#fmtParts + 1] = 'I2'
            local v = nextTmp()
            encArgs[#encArgs + 1] = strformat('clampInt((rec.%s or 0) * %.17g, 0, 65535)', fname, scale)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = strformat('%s = %s * %.17g', fname, v, inv)

        elseif ftype == 'i16_s' then
            local scale = tonumber(farg) or 100.0
            local inv = 1.0 / scale
            fmtParts[#fmtParts + 1] = 'i2'
            local v = nextTmp()
            encArgs[#encArgs + 1] = strformat('clampInt((rec.%s or 0) * %.17g, -32768, 32767)', fname, scale)
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = strformat('%s = %s * %.17g', fname, v, inv)

        elseif ftype == 'vec3_q' then
            fmtParts[#fmtParts + 1] = 'i3i3i3'
            local rv = nextTmp()
            encLines[#encLines + 1] = ('local %s = rec.%s'):format(rv, fname)
            encArgs[#encArgs + 1] = ('(%s and packCoordQ(%s.x) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packCoordQ(%s.y) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packCoordQ(%s.z) or 0)'):format(rv, rv)
            local vx, vy, vz = nextTmp(), nextTmp(), nextTmp()
            decVars[#decVars + 1] = vx
            decVars[#decVars + 1] = vy
            decVars[#decVars + 1] = vz
            decAssigns[#decAssigns + 1] = ('%s = vector3(%s * VEC3_Q_INV, %s * VEC3_Q_INV, %s * VEC3_Q_INV)'):format(fname, vx, vy, vz)

        elseif ftype == 'vec3' then
            fmtParts[#fmtParts + 1] = 'fff'
            local rv = nextTmp()
            encLines[#encLines + 1] = ('local %s = rec.%s'):format(rv, fname)
            encArgs[#encArgs + 1] = ('(%s and safeFloat(%s.x) or 0.0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and safeFloat(%s.y) or 0.0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and safeFloat(%s.z) or 0.0)'):format(rv, rv)
            local vx, vy, vz = nextTmp(), nextTmp(), nextTmp()
            decVars[#decVars + 1] = vx
            decVars[#decVars + 1] = vy
            decVars[#decVars + 1] = vz
            decAssigns[#decAssigns + 1] = ('%s = vector3(%s, %s, %s)'):format(fname, vx, vy, vz)

        elseif ftype == 'vec4_q' then
            fmtParts[#fmtParts + 1] = 'i3i3i3I2'
            local rv = nextTmp()
            encLines[#encLines + 1] = ('local %s = rec.%s'):format(rv, fname)
            encArgs[#encArgs + 1] = ('(%s and packCoordQ(%s.x) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packCoordQ(%s.y) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packCoordQ(%s.z) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packHeading16(%s.w) or 0)'):format(rv, rv)
            local vx, vy, vz, vw = nextTmp(), nextTmp(), nextTmp(), nextTmp()
            decVars[#decVars + 1] = vx
            decVars[#decVars + 1] = vy
            decVars[#decVars + 1] = vz
            decVars[#decVars + 1] = vw
            decAssigns[#decAssigns + 1] = ('%s = vector4(%s * VEC3_Q_INV, %s * VEC3_Q_INV, %s * VEC3_Q_INV, %s * HEADING_INV)'):format(fname, vx, vy, vz, vw)

        elseif ftype == 'normal3' then
            fmtParts[#fmtParts + 1] = 'bbb'
            local rv = nextTmp()
            encLines[#encLines + 1] = ('local %s = rec.%s'):format(rv, fname)
            encArgs[#encArgs + 1] = ('(%s and packNormByte(%s.x) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packNormByte(%s.y) or 0)'):format(rv, rv)
            encArgs[#encArgs + 1] = ('(%s and packNormByte(%s.z) or 127)'):format(rv, rv)
            local vx, vy, vz = nextTmp(), nextTmp(), nextTmp()
            decVars[#decVars + 1] = vx
            decVars[#decVars + 1] = vy
            decVars[#decVars + 1] = vz
            decAssigns[#decAssigns + 1] = ('%s = unpackNormal3(%s, %s, %s)'):format(fname, vx, vy, vz)

        elseif ftype == 'intern_str' then
            fmtParts[#fmtParts + 1] = 'I2'
            internFields[#internFields + 1] = fname
            local sv = nextTmp()
            encLines[#encLines + 1] = ('local %s = strIds and strIds.%s or 0'):format(sv, fname)
            encArgs[#encArgs + 1] = sv
            local v = nextTmp()
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = (%s ~= 0 and strTable[%s] or nil)'):format(fname, v, v)

        elseif ftype == 'str' then
            fmtParts[#fmtParts + 1] = 's2'
            local rv = nextTmp()
            encLines[#encLines + 1] = ('local %s = rec.%s; if type(%s) ~= "string" then %s = "" end'):format(rv, fname, rv, rv)
            encArgs[#encArgs + 1] = rv
            local v = nextTmp()
            decVars[#decVars + 1] = v
            decAssigns[#decAssigns + 1] = ('%s = %s'):format(fname, v)

        else
            error(('[world-sync] Unknown codec field type "%s" for "%s.%s"'):format(tostring(ftype), channelName, fname))
        end
    end

    local fmt = tconcat(fmtParts)
    local idPackFmt = '<' .. idFmt

    local encSrc = tconcat({
        'local FMT = ' .. strformat('%q', fmt),
        'return function(id, rec, strIds)',
        tconcat(encLines, '\n'),
        'return strpack(FMT, ' .. tconcat(encArgs, ', ') .. ')',
        'end',
    }, '\n')

    local decSrc = tconcat({
        'local FMT = ' .. strformat('%q', fmt),
        'return function(buf, pos, strTable)',
        'local ' .. tconcat(decVars, ', ') .. ', _next = strunpack(FMT, buf, pos)',
        'return _id, { ' .. tconcat(decAssigns, ', ') .. ' }, _next',
        'end',
    }, '\n')

    local encChunk, encErr = load(encSrc, ('@world-sync:enc:%s'):format(channelName), 't', CODEC_ENV)
    assert(encChunk, ('[world-sync] Encoder compile failed for "%s": %s'):format(channelName, tostring(encErr)))

    local decChunk, decErr = load(decSrc, ('@world-sync:dec:%s'):format(channelName), 't', CODEC_ENV)
    assert(decChunk, ('[world-sync] Decoder compile failed for "%s": %s'):format(channelName, tostring(decErr)))

    return {
        fmt = fmt,
        idType = idType,
        idFmt = idPackFmt,
        internFields = internFields,
        hasInternStrings = #internFields > 0,
        encode = encChunk(),
        decode = decChunk(),
    }
end

m._channelsByName = {}
m._channelsById = {}
m._channelCount = 0

function m.RegisterChannel(name, opts)
    assert(type(name) == 'string' and #name > 0 and #name <= 64, '[world-sync] Channel name must be 1..64 chars')
    assert(not m._channelsByName[name], ('[world-sync] Duplicate channel "%s"'):format(name))
    assert(type(opts) == 'table' and type(opts.codec) == 'table', ('[world-sync] Channel "%s" requires opts.codec'):format(name))

    m._channelCount = m._channelCount + 1
    assert(m._channelCount <= 255, '[world-sync] Exceeded max 255 channels')

    local idType = opts.idType or 'u32'
    local priority = opts.priority or m.Priority.P1
    assert(m.PriorityIntervalMs[priority], ('[world-sync] Invalid priority for channel "%s"'):format(name))

    local compiled = m.CompileCodec(name, idType, opts.codec)
    local channel = {
        id = m._channelCount,
        name = name,
        priority = priority,
        intervalMs = m.PriorityIntervalMs[priority],
        idType = idType,
        spatial = opts.spatial == true,
        posField = opts.posField or 'pos',
        bucketed = opts.bucketed == true,
        codec = compiled,
    }

    m._channelsByName[name] = channel
    m._channelsById[channel.id] = channel

    if m._onChannelRegistered then
        m._onChannelRegistered(channel)
    end

    return channel
end

function m.GetChannel(name)
    return m._channelsByName[name]
end
