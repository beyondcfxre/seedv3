--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

DB = {}

local IS_SQL = false
local DRIVER = 'json'
local ready = false

local memory = {}
local dirty = {}
local lastFlush = 0

local pending = {}
local writing = {}

local STORE_FILE <const> = 'data/seed-store.json'
local FLUSH_INTERVAL <const> = 5000
local RETRY_INTERVAL <const> = 5000

local SQL_SCHEMA <const> = [[
CREATE TABLE IF NOT EXISTS `seed_documents` (
    `collection` VARCHAR(64) NOT NULL,
    `id` VARCHAR(191) NOT NULL,
    `data` LONGTEXT NOT NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`collection`, `id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin ROW_FORMAT=DYNAMIC
]]
local SQL_LOAD <const> = 'SELECT `collection`, `id`, `data` FROM `seed_documents`'
local SQL_UPSERT <const> = 'INSERT INTO `seed_documents` (`collection`, `id`, `data`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `data` = VALUES(`data`)'
local SQL_DELETE <const> = 'DELETE FROM `seed_documents` WHERE `collection` = ? AND `id` = ?'

local toJson = json.encode
local fromJson = json.decode

local function generateId()
    local alphabet <const> = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
    local parts <const> = {}

    local time = os.time()
    for i = 4, 0, -1 do
        local value = (time >> (i * 8)) & 0xFF
        parts[#parts + 1] = alphabet:sub((value % 62) + 1, (value % 62) + 1)
    end

    for _ = 1, 18 do
        local index = math.random(1, #alphabet)
        parts[#parts + 1] = alphabet:sub(index, index)
    end

    return table.concat(parts)
end

DB.GenerateId = generateId

local function oxmysqlQuery(query, params)
    local done, result, failure = false, nil, nil

    exports.oxmysql:query(query, params, function(rows, err)
        result, failure, done = rows, err, true
    end, CURRENT_RESOURCE, true)

    while not done do
        Wait(0)
    end

    if failure then
        error(failure, 0)
    end

    return result
end

local function sqlQuery(query, params)
    local ok, result = pcall(function()
        if DRIVER == 'oxmysql' then
            return oxmysqlQuery(query, params or {})
        end

        return exports.xdb:Query(query, params or {})
    end)

    if not ok or result == nil then
        IO.Warn(('DB.%s failed: %s'):format(DRIVER, tostring(result)))
        return nil
    end

    return result
end

local function ensureCollection(collection)
    local docs = memory[collection]
    if not docs then
        docs = {}
        memory[collection] = docs
    end
    return docs
end

local function normalizeId(id)
    if IS_SQL and type(id) ~= 'string' then
        return tostring(id)
    end
    return id
end

local function persist(collection, id, encoded)
    local key = collection .. '\0' .. id
    pending[key] = { collection, id, encoded }

    if writing[key] then
        return true
    end

    writing[key] = true
    local success = true

    while pending[key] do
        local job = pending[key]
        pending[key] = nil

        if job[3] then
            success = sqlQuery(SQL_UPSERT, job) ~= nil
        else
            success = sqlQuery(SQL_DELETE, { job[1], job[2] }) ~= nil
        end
    end

    writing[key] = nil
    return success
end

local function loadSql()
    if not sqlQuery(SQL_SCHEMA) then
        return false
    end

    local rows = sqlQuery(SQL_LOAD)
    if not rows then
        return false
    end

    table.wipe(memory)

    for i = 1, #rows do
        local row = rows[i]
        local ok, decoded = pcall(fromJson, row.data)

        if ok and type(decoded) == 'table' then
            ensureCollection(row.collection)[row.id] = decoded
        else
            IO.Warn(('DB: skipped unreadable document %s/%s'):format(tostring(row.collection), tostring(row.id)))
        end
    end

    IO.Debug(('DB: loaded %d document(s) from SQL'):format(#rows))
    return true
end

local function loadStore()
    local raw = LoadResourceFile(CURRENT_RESOURCE, STORE_FILE)
    if not raw or raw == '' then
        return
    end

    local ok, decoded = pcall(fromJson, raw)
    if not ok or type(decoded) ~= 'table' then
        IO.Warn('DB: data/seed-store.json is not valid JSON, starting empty')
        return
    end

    for collection, docs in pairs(decoded) do
        if type(docs) == 'table' then
            memory[collection] = docs
        end
    end

    IO.Debug('DB: loaded the JSON store')
end

local function flushStore()
    if DRIVER ~= 'json' or not next(dirty) then
        return
    end

    lastFlush = GetGameTimer()

    local ok, encoded = pcall(toJson, memory)
    if not ok then
        IO.Warn(('DB: cannot serialize the store: %s'):format(tostring(encoded)))
        return
    end

    if not SaveResourceFile(CURRENT_RESOURCE, STORE_FILE, encoded, -1) then
        IO.Warn('DB: cannot write data/seed-store.json (is the resource writable?)')
        return
    end

    table.wipe(dirty)
end

DB.Flush = flushStore

function DB.Initialize()
    if ready then
        return DRIVER
    end

    local configured = GetConvar('seed_dbDriver', 'auto')

    local function available(resource)
        local state = GetResourceState(resource)
        return state == 'started' or state == 'starting'
    end

    if configured == 'oxmysql' or (configured == 'auto' and available('oxmysql')) then
        DRIVER = 'oxmysql'
    elseif configured == 'xdb' then
        DRIVER = 'xdb'
    else
        DRIVER = 'json'
    end

    if DRIVER == 'json' then
        loadStore()
    else
        IS_SQL = true

        while not loadSql() do
            IO.Warn(('DB: %s unreachable, retrying in %ds'):format(DRIVER, RETRY_INTERVAL // 1000))
            Wait(RETRY_INTERVAL)
        end
    end

    ready = true
    IO.Info(('DB ready (driver: %s)'):format(DRIVER))

    if DRIVER == 'json' then
        CreateThread(function()
            while true do
                Wait(FLUSH_INTERVAL)
                flushStore()
            end
        end)
    end

    return DRIVER
end

function DB.IsReady()
    return ready
end

function DB.GetDriver()
    return DRIVER
end

function DB.IsSQL()
    return IS_SQL
end

function DB.Get(collection, id)
    local docs = ready and memory[collection]
    return docs and docs[normalizeId(id)] or nil
end

function DB.All(collection)
    if not ready then
        return {}
    end

    return table.clone(memory[collection] or {})
end

function DB.Set(collection, id, document)
    if not ready or id == nil or type(document) ~= 'table' then
        return false
    end

    id = normalizeId(id)

    local ok, encoded = pcall(toJson, document)
    if not ok then
        IO.Warn(('DB: cannot serialize %s/%s: %s'):format(collection, id, tostring(encoded)))
        return false
    end

    ensureCollection(collection)[id] = document

    if not IS_SQL then
        dirty[collection] = true

        if GetGameTimer() - lastFlush > FLUSH_INTERVAL then
            flushStore()
        end

        return true
    end

    return persist(collection, id, encoded)
end

function DB.Delete(collection, id)
    if not ready or id == nil then
        return false
    end

    id = normalizeId(id)

    local docs = memory[collection]
    if docs then
        docs[id] = nil
    end

    if not IS_SQL then
        dirty[collection] = true
        return true
    end

    return persist(collection, id, false)
end

function DB.Count(collection)
    if not ready then
        return 0
    end

    local count = 0
    for _ in pairs(memory[collection] or {}) do
        count = count + 1
    end
    return count
end

local function matches(document, filter)
    if type(document) ~= 'table' then
        return false
    end

    for key, value in pairs(filter) do
        if document[key] ~= value then
            return false
        end
    end
    return true
end

function DB.FindFirst(collection, filter)
    if not ready then
        return nil
    end

    for id, document in pairs(memory[collection] or {}) do
        if matches(document, filter) then
            return document, id
        end
    end

    return nil
end

function DB.Find(collection, filter)
    local found = {}

    if not ready then
        return found
    end

    for id, document in pairs(memory[collection] or {}) do
        if matches(document, filter) then
            found[id] = document
        end
    end

    return found
end
