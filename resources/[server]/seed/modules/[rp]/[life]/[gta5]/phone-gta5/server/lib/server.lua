--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('phone-gta5')

if not m then
    return
end

m.impl = m.impl or {}
m.cb = m.cb or {}

local callbacks = {}

function m.cb.Register(name, handler, options)
    assert(type(name) == 'string', 'callback name must be a string')
    assert(type(handler) == 'function', 'callback handler must be a function')

    if callbacks[name] then
        IO.Warn(('phone callback %s registered twice'):format(name))
    end

    callbacks[name] = { handler = handler, options = options or {} }
end

local function reply(source, requestId, ...)
    m:EmitClient('cbr', source, requestId, ...)
end

m:OnNet('cb', function(source, requestId, name, ...)
    if type(name) ~= 'string' then
        return
    end

    local entry = callbacks[name]

    if not entry then
        IO.Debug(('phone: no server callback %s'):format(name))
        reply(source, requestId)
        return
    end

    local options = entry.options
    local number = m.GetEquippedNumber and m.GetEquippedNumber(source) or nil

    if not number and not options.noPhone then
        reply(source, requestId, options.default)
        return
    end

    if number and not options.locked and m.IsLocked and m.IsLocked(source, number) then
        reply(source, requestId, options.default)
        return
    end

    local results = table.pack(xpcall(entry.handler, debug.traceback, source, number, ...))

    if not results[1] then
        IO.Error(('phone callback %s failed: %s'):format(name, tostring(results[2])))
        reply(source, requestId, options.default)
        return
    end

    reply(source, requestId, table.unpack(results, 2, results.n))
end)

local clientRequests = {}
local clientRequestOwners = {}
local lastClientRequest = 0

function m.cb.AwaitClient(source, name, ...)
    lastClientRequest = lastClientRequest + 1

    local requestId = lastClientRequest
    local p = promise.new()

    clientRequests[requestId] = p
    clientRequestOwners[requestId] = source

    SetTimeout(10000, function()
        if clientRequests[requestId] then
            clientRequests[requestId] = nil
            clientRequestOwners[requestId] = nil
            p:resolve({ n = 0 })
        end
    end)

    m:EmitClient('ccb', source, requestId, name, ...)

    local result = Citizen.Await(p)

    return table.unpack(result, 1, result.n)
end

m:OnNet('ccbr', function(src, requestId, ...)
    local p = clientRequests[requestId]

    if p and clientRequestOwners[requestId] == src then
        clientRequests[requestId] = nil
        clientRequestOwners[requestId] = nil
        p:resolve(table.pack(...))
    end
end)

local Store = {}
Store.__index = Store

local stores = {}

local function waitForDb()
    while not DB or not DB.IsReady() do
        Wait(100)
    end
end

function Store:Load()
    if self.loaded then
        return self
    end

    waitForDb()

    if self.loaded then
        return self
    end

    local rows = {}
    local nextId = 1

    for docId, row in pairs(DB.All(self.collection) or {}) do
        local id = row.id

        if id == nil then
            id = tonumber(docId) or docId
            row.id = id
        end

        rows[id] = row

        if math.type(id) == 'integer' and id >= nextId then
            nextId = id + 1
        end
    end

    self.rows = rows
    self.nextId = nextId
    self.loaded = true

    return self
end

function Store:All()
    return self:Load().rows
end

function Store:Get(id)
    if id == nil then
        return nil
    end

    return self:Load().rows[id]
end

function Store:Save(row)
    self:Load()
    assert(row.id ~= nil, ('phone store %s: row without id'):format(self.name))

    self.rows[row.id] = row
    DB.Set(self.collection, tostring(row.id), row)

    return row
end

function Store:Insert(row)
    self:Load()

    row.id = self.nextId
    self.nextId = self.nextId + 1

    return self:Save(row)
end

function Store:Delete(id)
    self:Load()

    if id ~= nil and self.rows[id] then
        self.rows[id] = nil
        DB.Delete(self.collection, tostring(id))
    end
end

function Store:Filter(predicate, sorted)
    local list = {}

    for _, row in pairs(self:All()) do
        if predicate(row) then
            list[#list + 1] = row
        end
    end

    if sorted then
        table.sort(list, function(a, b)
            return (tonumber(a.id) or 0) > (tonumber(b.id) or 0)
        end)
    end

    return list
end

function Store:First(predicate)
    for _, row in pairs(self:All()) do
        if predicate(row) then
            return row
        end
    end

    return nil
end

function Store:DeleteWhere(predicate)
    local ids = {}

    for id, row in pairs(self:All()) do
        if predicate(row) then
            ids[#ids + 1] = id
        end
    end

    for i = 1, #ids do
        self:Delete(ids[i])
    end

    return #ids
end

function m.Store(name)
    local store = stores[name]

    if not store then
        store = setmetatable({
            name = name,
            collection = 'phone_' .. name,
            rows = {},
            nextId = 1,
            loaded = false,
        }, Store)
        stores[name] = store
    end

    return store
end

m.sv = m.sv or {}

local resetHooks = {}

function m.sv.OnFactoryReset(fn)
    resetHooks[#resetHooks + 1] = fn
end

function m.sv.RunFactoryReset(number)
    for i = 1, #resetHooks do
        local ok, err = pcall(resetHooks[i], number)

        if not ok then
            IO.Error(('phone factory reset hook failed: %s'):format(tostring(err)))
        end
    end
end

function m.sv.Now()
    return os.time() * 1000
end

function m.sv.Page(list, page, perPage)
    page = math.max(0, math.floor(tonumber(page) or 0))

    local result = {}
    local first = page * perPage + 1

    for i = first, math.min(#list, first + perPage - 1) do
        result[#result + 1] = list[i]
    end

    return result
end

function m.sv.After(list, lastId, perPage)
    lastId = tonumber(lastId)

    local result = {}

    for i = 1, #list do
        local row = list[i]

        if not lastId or (tonumber(row.id) or 0) < lastId then
            result[#result + 1] = row

            if #result >= perPage then
                break
            end
        end
    end

    return result
end

function m.sv.Str(value, max)
    if type(value) == 'number' then
        value = tostring(value)
    end

    if type(value) ~= 'string' then
        return nil
    end

    value = value:gsub('^%s+', ''):gsub('%s+$', '')

    if max and #value > max then
        value = value:sub(1, max)
    end

    return value
end

local loginApps = {}

function m.sv.RegisterLoginApp(app, options)
    loginApps[app] = options
end

function m.sv.GetLogin(number, app)
    local phone = m.GetPhone and m.GetPhone(number)
    local username = phone and phone.logins and phone.logins[app]

    if username and loginApps[app] and not loginApps[app].exists(username) then
        return nil
    end

    return username
end

function m.sv.SetLogin(number, app, username)
    local phone = m.GetPhone and m.GetPhone(number)

    if not phone then
        return
    end

    phone.logins = type(phone.logins) == 'table' and phone.logins or {}
    phone.logins[app] = username

    if username then
        phone.known = type(phone.known) == 'table' and phone.known or {}
        phone.known[app] = type(phone.known[app]) == 'table' and phone.known[app] or {}

        local list = phone.known[app]
        local found = false

        for _, known in ipairs(list) do
            if known == username then
                found = true
            end
        end

        if not found then
            list[#list + 1] = username
        end
    end

    m.SavePhone(phone)
end

function m.sv.LogoutEverywhere(app, username, exceptNumber, uiApp)
    for _, phone in pairs(m.Store('phones'):All()) do
        if phone.phone_number ~= exceptNumber and type(phone.logins) == 'table' and phone.logins[app] == username then
            phone.logins[app] = nil
            m.SavePhone(phone)

            local source = m.GetSourceFromNumber(phone.phone_number)

            if source then
                m:EmitClient('phone:logoutFromApp', source, { app = uiApp, username = username, number = exceptNumber })
            end
        end

        if type(phone.known) == 'table' and type(phone.known[app]) == 'table' then
            for i = #phone.known[app], 1, -1 do
                if phone.known[app][i] == username then
                    table.remove(phone.known[app], i)
                    m.SavePhone(phone)
                end
            end
        end
    end
end

function m.sv.SourcesOfLogin(app, username)
    local list = {}

    for _, playerId in ipairs(GetPlayers()) do
        local source = tonumber(playerId)
        local number = m.GetEquippedNumber and m.GetEquippedNumber(source)

        if number and m.sv.GetLogin(number, app) == username then
            list[#list + 1] = { source = source, number = number }
        end
    end

    return list
end

m.cb.Register('accountSwitcher:getAccounts', function(_, number, app)
    local phone = m.GetPhone(number)
    local list = {}
    local exists = loginApps[app] and loginApps[app].exists

    for _, username in ipairs(phone and phone.known and phone.known[app] or {}) do
        if not exists or exists(username) then
            list[#list + 1] = { username = username }
        end
    end

    return list
end, { default = false })

m.cb.Register('accountSwitcher:switchAccount', function(_, number, app, username)
    local phone = m.GetPhone(number)
    local allowed = false

    for _, known in ipairs(phone and phone.known and phone.known[app] or {}) do
        if known == username then
            allowed = true
        end
    end

    if not allowed or not loginApps[app] or not loginApps[app].exists(username) then
        return false
    end

    m.sv.SetLogin(number, app, username)

    return true
end, { default = false })

function m.sv.IsBlacklisted(source, text, app)
    local check = m.impl.ContainsBlacklistedWord

    if not check or type(text) ~= 'string' then
        return false
    end

    local ok, result = pcall(check, source, text, nil, app)

    return ok and result == true
end
