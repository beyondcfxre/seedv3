--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

ConfigOverrides = ConfigOverrides or {}

local SUPPORTED_VERSION <const> = 1
local FILES <const> = { 'data/config-overrides/shared.lua', 'data/config-overrides/server.lua' }
local STASH_DIR <const> = '.fivedeploy-local'
local MAX_DEPTH <const> = 32

local function newReport() return { applied = {}, orphans = {}, drift = {}, errors = {}, harvest = {} } end

local store = {}
local order = {}
local dirty = {}
local owners = {}
local ownerByKey = {}
local scanned
local report = newReport()
local loaded = false

local function warn(message)
    if IO and IO.Warn then
        IO.Warn(message)
    else
        print(message)
    end
end

local function canonicalNumber(n)
    if n ~= n or n == math.huge or n == -math.huge then return tostring(n) end
    if n == math.floor(n) and n > -2 ^ 53 and n < 2 ^ 53 then return string.format('%d', n) end
    return string.format('%.14g', n)
end

local canonical

local VECTORS <const> = { vector2 = 'vec2', vector3 = 'vec3', vector4 = 'vec4' }

local function canonicalTable(t, seen)
    if seen[t] then return '<cycle>' end
    seen[t] = true
    local parts, n = {}, #t
    for i = 1, n do parts[#parts + 1] = canonical(t[i], seen) end
    local keyed = {}
    for k, v in pairs(t) do
        if not (math.type(k) == 'integer' and k >= 1 and k <= n) then
            keyed[#keyed + 1] = { canonical(k, seen), canonical(v, seen) }
        end
    end
    table.sort(keyed, function(a, b) return a[1] < b[1] end)
    for i = 1, #keyed do parts[#parts + 1] = keyed[i][1] .. '=' .. keyed[i][2] end
    seen[t] = nil
    return '{' .. table.concat(parts, ',') .. '}'
end

canonical = function(v, seen)
    local kind = type(v)
    if kind == 'nil' then return 'nil' end
    if kind == 'boolean' then return tostring(v) end
    if kind == 'number' then return canonicalNumber(v) end
    if kind == 'string' then return string.format('%q', v) end
    if kind == 'table' then return canonicalTable(v, seen or {}) end
    if VECTORS[kind] then
        local parts = {}
        local components = { v.x, v.y, v.z, v.w }
        for i = 1, (kind == 'vector2' and 2) or (kind == 'vector3' and 3) or 4 do
            parts[i] = canonicalNumber(components[i])
        end
        return VECTORS[kind] .. '(' .. table.concat(parts, ',') .. ')'
    end
    return '<' .. kind .. '>'
end

function ConfigOverrides.Canonical(v) return canonical(v) end

function ConfigOverrides.Fingerprint(v)
    local text = canonical(v)
    local h = 0x811C9DC5
    for i = 1, #text do
        h = ((h ~ text:byte(i)) * 0x01000193) & 0xFFFFFFFF
    end
    return string.format('%08x', h)
end

local fingerprint = ConfigOverrides.Fingerprint

local function describe(path)
    local parts = {}
    for i = 1, #path do parts[i] = tostring(path[i]) end
    return table.concat(parts, '.')
end

local function deepCopy(v, seen)
    if type(v) ~= 'table' then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local out = {}
    seen[v] = out
    for k, x in pairs(v) do out[k] = deepCopy(x, seen) end
    return out
end

function ConfigOverrides.Clone(v) return deepCopy(v) end

local function fileFor(key)
    if key:find('/server/', 1, true) or key:find('%.server%.lua$') then return FILES[2] end
    return FILES[1]
end

local function slotFor(file)
    local slot = store[file]
    if not slot then
        slot = { configs = {}, harvested = {} }
        store[file] = slot
        order[#order + 1] = file
    end
    return slot
end

local function entriesFor(key)
    local list = {}
    for i = 1, #order do
        local entries = store[order[i]].configs[key]
        if entries then
            for j = 1, #entries do list[#list + 1] = entries[j] end
        end
    end
    return list
end

local function samePath(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end
    return true
end

local function isPrefix(p, q)
    if #p > #q then return false end
    for i = 1, #p do
        if p[i] ~= q[i] then return false end
    end
    return true
end

local function validEntry(entry)
    if type(entry) ~= 'table' or type(entry.path) ~= 'table' or #entry.path == 0 then return false, 'path must be a non-empty list of keys' end
    for i = 1, #entry.path do
        local kind = type(entry.path[i])
        if kind ~= 'string' and kind ~= 'number' then return false, 'a key of the path is neither a string nor a number' end
    end
    if not entry.unset and entry.value == nil then return false, 'neither value nor unset' end
    if entry.base ~= nil and type(entry.base) ~= 'string' then return false, 'base must be a string' end
    return true
end

function ConfigOverrides.Register(data, source)
    if type(data) ~= 'table' or type(data.configs) ~= 'table' then
        report.errors[#report.errors + 1] = { source = source, reason = 'the file does not return { version, configs }' }
        return
    end
    if data.version ~= SUPPORTED_VERSION then
        report.errors[#report.errors + 1] = { source = source, reason = ('version %s is not supported (expected %d)'):format(tostring(data.version), SUPPORTED_VERSION) }
        return
    end
    local slot = slotFor(source)
    if type(data.harvested) == 'table' then
        for _, mark in ipairs(data.harvested) do
            if type(mark) == 'string' then slot.harvested[mark] = true end
        end
    end
    for key, entries in pairs(data.configs) do
        if type(key) == 'string' and type(entries) == 'table' then
            for i = 1, #entries do
                local ok, why = validEntry(entries[i])
                if ok then
                    slot.configs[key] = slot.configs[key] or {}
                    slot.configs[key][#slot.configs[key] + 1] = entries[i]
                else
                    report.errors[#report.errors + 1] = { source = source, key = key, index = i, reason = why }
                end
            end
        else
            report.errors[#report.errors + 1] = { source = source, reason = 'a config key must be a string holding a list of overrides' }
        end
    end
end

local SANDBOX = {}
for _, name in ipairs({ 'vec2', 'vec3', 'vec4', 'vector2', 'vector3', 'vector4', 'vec', 'vector' }) do SANDBOX[name] = _G[name] end

function ConfigOverrides.Parse(text, name)
    local fn, err = load(text, '@' .. name, 't', setmetatable({}, { __index = SANDBOX }))
    if not fn then return nil, 'does not compile: ' .. tostring(err) end
    local ok, data = pcall(fn)
    if not ok then return nil, 'raised an error: ' .. tostring(data) end
    return data
end

local function loadOne(name)
    local raw = LoadResourceFile and LoadResourceFile(CURRENT_RESOURCE, name)
    if not raw or raw == '' then return end
    local data, err = ConfigOverrides.Parse(raw, name)
    if err then
        report.errors[#report.errors + 1] = { source = name, reason = err }
        warn(('[config-overrides] %s %s, ignored'):format(name, err))
        return
    end
    ConfigOverrides.Register(data, name)
end

function ConfigOverrides.Reload(keepReport)
    store, order, dirty, scanned = {}, {}, {}, nil
    if keepReport then report.errors = {} else report = newReport() end
    for i = 1, #FILES do loadOne(FILES[i]) end
    loaded = true
end

local function ensureLoaded()
    if not loaded then ConfigOverrides.Reload() end
end

local KEYWORDS <const> = {}
for word in ('and break do else elseif end false for function goto if in local nil not or repeat return then true until while'):gmatch('%a+') do
    KEYWORDS[word] = true
end

local function serNumber(n)
    if math.type(n) == 'integer' then return string.format('%d', n) end
    if n == math.floor(n) and n > -2 ^ 53 and n < 2 ^ 53 then return string.format('%d.0', n) end
    return string.format('%.17g', n)
end

local function keyText(k)
    if type(k) == 'string' and k:find('^[%a_][%w_]*$') and not KEYWORDS[k] then return k end
    if math.type(k) == 'integer' then return '[' .. string.format('%d', k) .. ']' end
    return '[' .. string.format('%q', k):gsub('\\\n', '\\n') .. ']'
end

local function serValue(v, indent)
    local kind = type(v)
    if kind == 'boolean' then return tostring(v) end
    if kind == 'number' then return serNumber(v) end
    if kind == 'string' then return (string.format('%q', v):gsub('\\\n', '\\n')) end
    if VECTORS[kind] then
        local parts = {}
        local components = { v.x, v.y, v.z, v.w }
        for i = 1, (kind == 'vector2' and 2) or (kind == 'vector3' and 3) or 4 do parts[i] = serNumber(components[i]) end
        return VECTORS[kind] .. '(' .. table.concat(parts, ', ') .. ')'
    end
    if kind == 'table' then
        local inner = indent .. '    '
        local parts, n = {}, #v
        for i = 1, n do parts[#parts + 1] = serValue(v[i], inner) end
        local keyed = {}
        for k, x in pairs(v) do
            if not (math.type(k) == 'integer' and k >= 1 and k <= n) then
                if type(k) ~= 'string' and math.type(k) ~= 'integer' then error('a table key of type ' .. type(k) .. ' cannot be written') end
                keyed[#keyed + 1] = { k, x, canonical(k) }
            end
        end
        table.sort(keyed, function(a, b) return a[3] < b[3] end)
        for i = 1, #keyed do parts[#parts + 1] = keyText(keyed[i][1]) .. ' = ' .. serValue(keyed[i][2], inner) end
        if #parts == 0 then return '{}' end
        local oneLine = '{ ' .. table.concat(parts, ', ') .. ' }'
        if #oneLine <= 72 and not oneLine:find('\n', 1, true) then return oneLine end
        return '{\n' .. inner .. table.concat(parts, ',\n' .. inner) .. ',\n' .. indent .. '}'
    end
    error('a ' .. kind .. ' cannot be written')
end

function ConfigOverrides.Serialize(data)
    local out = {
        '-- Written by SEED (the staff panel): what this server changed in the shipped configs.',
        '-- Data, not code to maintain: see shared/libs/config-overrides.lua.',
        'return {',
        string.format('    version = %d,', SUPPORTED_VERSION),
    }

    local marks = {}
    for k, v in pairs(data.harvested or {}) do
        marks[#marks + 1] = type(k) == 'number' and v or k
    end
    table.sort(marks)
    if #marks > 0 then
        out[#out + 1] = '    harvested = {'
        for _, mark in ipairs(marks) do out[#out + 1] = '        ' .. serValue(mark, '') .. ',' end
        out[#out + 1] = '    },'
    end

    local keys = {}
    for key, entries in pairs(data.configs) do
        if #entries > 0 then keys[#keys + 1] = key end
    end
    table.sort(keys)
    out[#out + 1] = '    configs = {'
    for _, key in ipairs(keys) do
        out[#out + 1] = '        [' .. serValue(key, '') .. '] = {'
        for _, e in ipairs(data.configs[key]) do
            local parts = { 'path = ' .. serValue(e.path, '') }
            if e.unset then
                parts[#parts + 1] = 'unset = true'
            else
                parts[#parts + 1] = 'value = ' .. serValue(e.value, '            ')
            end
            if e.base then parts[#parts + 1] = 'base = ' .. serValue(e.base, '') end
            out[#out + 1] = '            { ' .. table.concat(parts, ', ') .. ' },'
        end
        out[#out + 1] = '        },'
    end
    out[#out + 1] = '    },'
    out[#out + 1] = '}'
    return table.concat(out, '\n') .. '\n'
end

local function isList(t)
    local n = #t
    if n == 0 then return false end
    for k in pairs(t) do
        if math.type(k) ~= 'integer' or k < 1 or k > n then return false end
    end
    return true
end

local function serializable(v, seen)
    local kind = type(v)
    if kind == 'boolean' or kind == 'string' or VECTORS[kind] then return true end
    if kind == 'number' then return v == v and v ~= math.huge and v ~= -math.huge end
    if kind ~= 'table' or seen[v] then return false end
    seen[v] = true
    for k, x in pairs(v) do
        if (type(k) ~= 'string' and math.type(k) ~= 'integer') or not serializable(x, seen) then
            seen[v] = nil
            return false
        end
    end
    seen[v] = nil
    return true
end

local function pathCopy(path, k)
    local out = { table.unpack(path) }
    out[#out + 1] = k
    return out
end

local function addValue(out, skipped, path, value, base)
    if serializable(value, {}) then
        out[#out + 1] = { path = path, value = value, base = base }
    else
        skipped[#skipped + 1] = { path = describe(path), reason = 'the value cannot be written to a data file (a function, or an odd key)' }
    end
end

local function diffInto(old, new, path, out, skipped, depth)
    if depth > MAX_DEPTH then
        skipped[#skipped + 1] = { path = describe(path), reason = 'nested too deep' }
        return
    end
    local keys, listed = {}, {}
    for k in pairs(old) do keys[#keys + 1] = k listed[k] = true end
    for k in pairs(new) do
        if not listed[k] then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b) return canonical(a) < canonical(b) end)

    for _, k in ipairs(keys) do
        local o, n, p = old[k], new[k], pathCopy(path, k)
        if type(k) ~= 'string' and math.type(k) ~= 'integer' then
            skipped[#skipped + 1] = { path = describe(p), reason = 'the key is neither a string nor an integer' }
        elseif n == nil then
            if o ~= nil then out[#out + 1] = { path = p, unset = true, base = fingerprint(o) } end
        elseif o == nil then
            addValue(out, skipped, p, n, nil)
        elseif type(o) == 'table' and type(n) == 'table' and not isList(o) and not isList(n) then
            diffInto(o, n, p, out, skipped, depth + 1)
        elseif canonical(o) ~= canonical(n) then
            addValue(out, skipped, p, n, fingerprint(o))
        end
    end
end

function ConfigOverrides.Diff(old, new)
    local out, skipped = {}, {}
    diffInto(old, new, {}, out, skipped, 1)
    return out, skipped
end

function ConfigOverrides.Merge(list, delta, mode)
    local out = {}
    for i = 1, #list do out[i] = list[i] end
    local touched = 0

    for _, d in ipairs(delta) do
        if mode == 'fill' then
            local related = false
            for _, e in ipairs(out) do
                if isPrefix(e.path, d.path) or isPrefix(d.path, e.path) then
                    related = true
                    break
                end
            end
            if not related then
                out[#out + 1] = deepCopy(d)
                touched = touched + 1
            end
        else
            local base, kept = d.base, {}
            for _, e in ipairs(out) do
                if samePath(e.path, d.path) then
                    base = e.base
                elseif not isPrefix(d.path, e.path) then
                    kept[#kept + 1] = e
                end
            end
            out = kept
            if not (d.value ~= nil and base ~= nil and fingerprint(d.value) == base) then
                out[#out + 1] = { path = deepCopy(d.path), value = deepCopy(d.value), unset = d.unset, base = base }
            end
            touched = touched + 1
        end
    end
    return out, touched
end

function ConfigOverrides.Own(rel, key, evaluate)
    owners[rel] = { key = key, evaluate = evaluate }
    ownerByKey[key] = rel
end

local SINK <const> = {}

function ConfigOverrides.Sink(fn) return setmetatable({ fn = fn }, SINK) end

function ConfigOverrides.IsSink(v) return type(v) == 'table' and getmetatable(v) == SINK end

function ConfigOverrides.KeyFor(rel)
    return owners[rel] and owners[rel].key
end

local function plain(v)
    local kind = type(v)
    if VECTORS[kind] then
        local out = { vec = VECTORS[kind], x = v.x, y = v.y }
        if kind ~= 'vector2' then out.z = v.z end
        if kind == 'vector4' then out.w = v.w end
        return out
    end
    if kind == 'table' then
        local out = {}
        for k, x in pairs(v) do out[k] = plain(x) end
        return out
    end
    return v
end

function ConfigOverrides.Describe(rel, text)
    local owner = owners[rel]
    if not owner then return nil end
    ensureLoaded()

    local tree
    if text then
        local ok, evaluated = pcall(owner.evaluate, text)
        if ok then tree = evaluated end
    end

    local entries = {}
    for _, e in ipairs(entriesFor(owner.key)) do
        local item = { path = deepCopy(e.path), unset = e.unset, base = e.base }
        if not e.unset then item.value = plain(e.value) end
        if tree and e.base then
            local current = tree
            for _, k in ipairs(e.path) do
                if type(current) ~= 'table' then
                    current = nil
                    break
                end
                current = current[k]
            end
            if current ~= nil and fingerprint(current) == e.base then item.shipped = plain(current) end
        end
        entries[#entries + 1] = item
    end
    return { key = owner.key, file = fileFor(owner.key), entries = entries }
end

function ConfigOverrides.Forget(rel, path)
    local owner = owners[rel]
    if not owner then return nil, 'this server does not load that file itself (a client config?)' end
    ensureLoaded()

    local file = fileFor(owner.key)
    local slot = slotFor(file)
    local kept, removed = {}, 0
    for _, e in ipairs(slot.configs[owner.key] or {}) do
        if samePath(e.path, path) then removed = removed + 1 else kept[#kept + 1] = e end
    end
    if removed == 0 then return { key = owner.key, file = file, removed = 0 } end

    local configs = {}
    for key, entries in pairs(slot.configs) do configs[key] = entries end
    configs[owner.key] = kept
    local ok, text = pcall(ConfigOverrides.Serialize, { configs = configs, harvested = slot.harvested })
    if not ok then return nil, tostring(text) end
    return { key = owner.key, file = file, text = text, removed = removed }
end

function ConfigOverrides.Capture(rel, before, after)
    local owner = owners[rel]
    if not owner then return nil, 'this server does not load that file itself (a client config?)' end
    ensureLoaded()

    local old, oldErr = owner.evaluate(before)
    if not old then return nil, 'the file on disk does not evaluate: ' .. tostring(oldErr) end
    local new, newErr = owner.evaluate(after)
    if not new then return nil, 'the new text does not evaluate: ' .. tostring(newErr) end

    local delta, skipped = ConfigOverrides.Diff(old, new)
    local file = fileFor(owner.key)
    if #delta == 0 then return { key = owner.key, file = file, changed = 0, skipped = skipped } end

    local slot = slotFor(file)
    local configs = {}
    for key, entries in pairs(slot.configs) do configs[key] = entries end
    local merged, touched = ConfigOverrides.Merge(configs[owner.key] or {}, delta, 'replace')
    configs[owner.key] = merged

    local ok, text = pcall(ConfigOverrides.Serialize, { configs = configs, harvested = slot.harvested })
    if not ok then return nil, tostring(text) end
    return { key = owner.key, file = file, text = text, changed = touched, skipped = skipped }
end

function ConfigOverrides.ListDir(dir)
    local names = {}
    if not (io and io.readdir) then return names end
    local handle = io.readdir('@' .. CURRENT_RESOURCE .. '/' .. dir)
    if handle then
        for name in handle:lines() do names[#names + 1] = name end
        handle:close()
    end
    return names
end

local function stashes()
    if scanned then return scanned end
    scanned = {}
    if not (json and json.decode) then return scanned end
    local names = ConfigOverrides.ListDir(STASH_DIR) or {}
    table.sort(names)
    for _, name in ipairs(names) do
        if not name:find('^%.') and not name:find('[/\\]') and name:find('-to-', 1, true) then
            local raw = LoadResourceFile(CURRENT_RESOURCE, STASH_DIR .. '/' .. name .. '/manifest.json')
            local ok, manifest = pcall(json.decode, raw)
            if ok and type(manifest) == 'table' and type(manifest.files) == 'table' then
                local byPath = {}
                for _, f in ipairs(manifest.files) do
                    if type(f) == 'table' and type(f.path) == 'string' then byPath[f.path] = f end
                end
                scanned[#scanned + 1] = { name = name, files = byPath }
            end
        end
    end
    return scanned
end

local function harvest(key)
    local rel = ownerByKey[key]
    local owner = rel and owners[rel]
    if not owner then return end

    local file = fileFor(key)
    local slot = slotFor(file)
    for _, stash in ipairs(stashes()) do
        local sub = stash.files[rel] and rel or (CURRENT_RESOURCE .. '/' .. rel)
        local entry = stash.files[sub]
        local mark = stash.name .. '/' .. rel
        if entry and entry.reason ~= 'removed' and not slot.harvested[mark] then
            local dir = STASH_DIR .. '/' .. stash.name
            local base = LoadResourceFile(CURRENT_RESOURCE, dir .. '/base/' .. sub)
            local mine = LoadResourceFile(CURRENT_RESOURCE, dir .. '/local/' .. sub)
            local item = { stash = stash.name, path = rel, key = key }

            if not base or not mine then
                item.status, item.reason = 'review', 'no shipped copy to compare the edited file with: .fivedeploy-local/' .. stash.name .. '/local/' .. sub
            else
                local before, e1 = owner.evaluate(base)
                local after, e2 = owner.evaluate(mine)
                if not before or not after then
                    item.status, item.reason = 'error', tostring(e1 or e2)
                else
                    local delta, skipped = ConfigOverrides.Diff(before, after)
                    local sets, dropped = {}, 0
                    for _, d in ipairs(delta) do
                        if d.unset then dropped = dropped + 1 else sets[#sets + 1] = d end
                    end
                    local merged, touched = ConfigOverrides.Merge(slot.configs[key] or {}, sets, 'fill')
                    slot.configs[key] = merged
                    slot.harvested[mark] = true
                    dirty[file] = true
                    item.status, item.added, item.skipped, item.unset = 'harvested', touched, #skipped, dropped
                end
            end
            report.harvest[#report.harvest + 1] = item
        end
    end
end

function ConfigOverrides.Pending()
    local list = {}
    for _, file in ipairs(FILES) do
        if dirty[file] then
            local slot = slotFor(file)
            list[#list + 1] = { file = file, text = ConfigOverrides.Serialize({ configs = slot.configs, harvested = slot.harvested }) }
        end
    end
    return list
end

local function applyOne(cfg, entry, key)
    local path = entry.path
    local target = cfg
    for i = 1, #path - 1 do
        local nextT = type(target) == 'table' and target[path[i]] or nil
        if type(nextT) ~= 'table' then
            return 'orphans', { key = key, path = describe(path), reason = ('the config has no table at %s any more'):format(describe({ table.unpack(path, 1, i) })) }
        end
        target = nextT
    end
    local last = path[#path]
    local current = target[last]

    if entry.unset then
        if current == nil then return 'applied', nil end
        target[last] = nil
        return 'applied', { key = key, path = describe(path), unset = true }
    end

    if current ~= nil and type(current) ~= type(entry.value) and not (entry.base ~= nil and fingerprint(current) == entry.base) then
        return 'orphans', { key = key, path = describe(path), reason = ('the default is a %s, the override a %s'):format(type(current), type(entry.value)), type = true }
    end

    local drifted
    if entry.base ~= nil and current ~= nil and fingerprint(current) ~= entry.base then
        drifted = { key = key, path = describe(path), reason = 'the shipped default changed since this override was made' }
    end
    target[last] = deepCopy(entry.value)
    return 'applied', { key = key, path = describe(path), added = current == nil or nil }, drifted
end

local function applyTo(key, cfg)
    ensureLoaded()

    local ok, err = pcall(harvest, key)
    if not ok then report.errors[#report.errors + 1] = { key = key, reason = 'harvest: ' .. tostring(err) } end

    local entries = entriesFor(key)
    if #entries == 0 then return end

    local orphans, drifts = 0, 0
    for i = 1, #entries do
        local applied, bucket, item, drifted = pcall(applyOne, cfg, entries[i], key)
        if not applied then
            report.errors[#report.errors + 1] = { key = key, index = i, reason = tostring(bucket) }
        else
            if item then
                local list = report[bucket]
                list[#list + 1] = item
            end
            if bucket == 'orphans' then orphans = orphans + 1 end
            if drifted then
                report.drift[#report.drift + 1] = drifted
                drifts = drifts + 1
            end
        end
    end
    if orphans > 0 or drifts > 0 then
        warn(('[config-overrides] %s: %d override(s) no longer apply, %d shipped default(s) changed since they were made'):format(key, orphans, drifts))
    end
end

function ConfigOverrides.ApplyTo(key, cfg)
    local ok, err = pcall(applyTo, key, cfg)
    if not ok then
        report.errors[#report.errors + 1] = { key = key, reason = tostring(err) }
        warn(('[config-overrides] %s: could not apply the overrides: %s'):format(key, tostring(err)))
    end
end

function ConfigOverrides.For(key)
    ensureLoaded()
    return deepCopy(entriesFor(key))
end

function ConfigOverrides.GetReport()
    ensureLoaded()
    return deepCopy(report)
end
