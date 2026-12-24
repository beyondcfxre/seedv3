local function await(query, params)
    if GetResourceState('oxmysql') ~= 'started' then
        error('oxmysql is not started')
    end

    local p = promise.new()

    exports.oxmysql:query(query, params or {}, function(result, err)
        if err then
            p:reject(err)
        else
            p:resolve(result)
        end
    end, GetInvokingResource() or GetCurrentResourceName(), true)

    return Citizen.Await(p)
end

local function query(sql, params, cb)
    local ok, result = pcall(await, sql, params)

    if not ok then
        print(('^1[xdb]^7 %s'):format(tostring(result)))
        result = nil
    end

    if cb then
        cb(result)
    end

    return result
end

exports('Query', query)

exports('QuerySingle', function(sql, params, cb)
    local rows = query(sql, params)
    local row = rows and rows[1]

    if cb then
        cb(row)
    end

    return row
end)

exports('Insert', function(sql, params, cb)
    local result = query(sql, params)
    local insertId = result and result.insertId

    if cb then
        cb(insertId)
    end

    return insertId
end)

exports('Initialize', function()
    return GetResourceState('oxmysql') == 'started'
end)

exports('IsReady', function()
    return GetResourceState('oxmysql') == 'started'
end)
