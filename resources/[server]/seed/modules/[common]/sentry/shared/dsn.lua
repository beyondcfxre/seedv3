--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sentry')

local DSN_PATTERN = "^(%w+)://(%w+)(:?)(%w-)@([%w%.%-]+)(:?)(%d-)/(.+)"

local function isValidProtocol(protocol)
    return protocol == "http" or protocol == "https"
end

local function dsnFromComponents(components)
    return {
        protocol = components.protocol,
        publicKey = components.publicKey,
        pass = components.pass,
        host = components.host,
        port = components.port,
        path = components.path,
        projectId = components.projectId
    }
end

local function validateDsn(dsn)
    local requiredComponents = { "protocol", "publicKey", "host", "projectId" }
    for i = 1, #requiredComponents do
        local component = requiredComponents[i]
        if not dsn[component] then
            return false, ("Missing %s"):format(component)
        end
    end

    if not dsn.projectId:match("^%d+$") then
        return false, ("Invalid projectId %s"):format(dsn.projectId)
    end

    if not isValidProtocol(dsn.protocol) then
        return false, ("Invalid protocol %s"):format(dsn.protocol)
    end

    if dsn.port and not tonumber(dsn.port) then
        return false, ("Invalid port %s"):format(dsn.port)
    end

    return true
end

function m.DsnToString(dsn, withPassword)
    return ('%s://%s%s@%s%s/%s%s'):format(
        dsn.protocol,
        dsn.publicKey,
        (withPassword and dsn.pass) and (':' .. dsn.pass) or '',
        dsn.host,
        dsn.port and (':' .. dsn.port) or '',
        dsn.path and (dsn.path .. '/') or '',
        dsn.projectId
    )
end

function m.DsnFromString(str)
    local protocol, publicKey, _, pass, host, _, port, lastPath = str:match(DSN_PATTERN)
    if not protocol then
        IO.Warn(("[%s] Invalid DSN !"):format(m:GetName()))
        return nil
    end

    local path = nil
    local projectId = lastPath

    local startPos = lastPath:rFind('/')
    if startPos then
        path = lastPath:sub(1, startPos - 1)
        projectId = lastPath:sub(startPos + 1)
    end

    if projectId then
        local projectMatch = projectId:match("^%d+")
        if projectMatch then
            projectId = projectMatch
        end
    end

    return {
        protocol = protocol,
        publicKey = publicKey,
        pass = pass ~= '' and pass or nil,
        host = host,
        port = port ~= '' and port or nil,
        path = path ~= '' and path or nil,
        projectId = projectId
    }
end

function m.MakeDsn(from)
    local components <const> = type(from) == "string" and m.DsnFromString(from) or from
    if not components then
        return nil
    end

    local isValid, err = validateDsn(components)
    if not isValid then
        IO.Warn(("[%s] Invalid DSN: %s"):format(m:GetName(), err))
        return nil
    end

    return components
end

if DEV then
    function TEST_MAKE_DSN()
        local dsn = m.MakeDsn("https://publicKey:pass@host:80/path/1")
        assert(dsn.protocol == "https")
        assert(dsn.publicKey == "publicKey")
        assert(dsn.pass == "pass")
        assert(dsn.host == "host")
        assert(dsn.port == "80")
        assert(dsn.path == "path")
        assert(dsn.projectId == "1")

        dsn = m.MakeDsn("https://publicKey@host:80/path/1")
        assert(dsn.protocol == "https")
        assert(dsn.publicKey == "publicKey")
        assert(dsn.pass == nil)
        assert(dsn.host == "host")
        assert(dsn.port == "80")
        assert(dsn.path == "path")
        assert(dsn.projectId == "1")

        dsn = m.MakeDsn("https://publicKey@host/path/1")
        assert(dsn.protocol == "https")
        assert(dsn.publicKey == "publicKey")
        assert(dsn.pass == nil)
        assert(dsn.host == "host")
        assert(dsn.port == nil)
        assert(dsn.path == "path")
        assert(dsn.projectId == "1")

        dsn = m.MakeDsn("https://publicKey@host/path/1")
        assert(dsn.protocol == "https")
        assert(dsn.publicKey == "publicKey")
        assert(dsn.pass == nil)
        assert(dsn.host == "host")
        assert(dsn.port == nil)
        assert(dsn.path == "path")
        assert(dsn.projectId == "1")

        dsn = m.MakeDsn("https://publicKey@host/1")
        assert(dsn.protocol == "https")
        assert(dsn.publicKey == "publicKey")
        assert(dsn.pass == nil)
        assert(dsn.host == "host")
        assert(dsn.port == nil)
        assert(dsn.path == nil)
        assert(dsn.projectId == "1")

        dsn = m.MakeDsn("https://publicKey@host:80/1")
        assert(dsn.protocol == "https")
        assert(dsn.publicKey == "publicKey")
        assert(dsn.pass == nil)
        assert(dsn.host == "host")
        assert(dsn.port == "80")
        assert(dsn.path == nil)
        assert(dsn.projectId == "1")

        print("TEST_MAKE_DSN passed")
    end
end