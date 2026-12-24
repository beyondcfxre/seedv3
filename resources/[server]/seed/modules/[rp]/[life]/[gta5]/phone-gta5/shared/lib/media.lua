--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local cfg <const> = m:CFG()

local anyExternalAllowed = false

for _, allowed in pairs(cfg.AllowExternal or {}) do
    if allowed then
        anyExternalAllowed = true
    end
end

local externalOpen <const> = anyExternalAllowed
    and #(cfg.ExternalWhitelistedHostnames or {}) == 0
    and #(cfg.ExternalWhitelistedDomains or {}) == 0

local allowedPatterns = {}
local blockedPatterns = {}

local function escapePattern(text)
    local escaped <const> = text:gsub('(%W)', '%%%1')

    return escaped
end

local function addHostnamePatterns(target, entries)
    for i = 1, #(entries or {}) do
        local parts = {}

        for segment in entries[i]:lower():gmatch('[^%.]+') do
            parts[#parts + 1] = segment == '*' and '[^.]+' or escapePattern(segment)
        end

        target[#target + 1] = '^' .. table.concat(parts, '%.') .. '$'
    end
end

local function addDomainPatterns(target, entries)
    for i = 1, #(entries or {}) do
        local escaped <const> = escapePattern(entries[i]:lower())

        target[#target + 1] = '^' .. escaped .. '$'
        target[#target + 1] = '^.+%.' .. escaped .. '$'
    end
end

if anyExternalAllowed then
    addHostnamePatterns(allowedPatterns, cfg.ExternalWhitelistedHostnames)
    addDomainPatterns(allowedPatterns, cfg.ExternalWhitelistedDomains)
    addHostnamePatterns(blockedPatterns, cfg.ExternalBlacklistedHostnames)
    addDomainPatterns(blockedPatterns, cfg.ExternalBlacklistedDomains)
end

local uploadPatterns = {}

addHostnamePatterns(uploadPatterns, cfg.UploadWhitelistedHostnames)
addDomainPatterns(uploadPatterns, cfg.UploadWhitelistedDomains)

for i = 1, #uploadPatterns do
    allowedPatterns[#allowedPatterns + 1] = uploadPatterns[i]
end

local gifPatterns = {}

if cfg.EnableGIFs then
    addDomainPatterns(gifPatterns, { 'klipy.com' })
end

local function matchesAny(hostname, patterns)
    for i = 1, #patterns do
        if hostname:find(patterns[i]) then
            return true
        end
    end

    return false
end

local function parseLink(link)
    if type(link) ~= 'string' then
        return nil, nil
    end

    local scheme, hostname = link:match('^(%a+)://([^/\\?#]+)')
    hostname = hostname and hostname:gsub('^.*@', ''):gsub(':%d*$', ''):gsub('%.$', ''):lower()

    return scheme, hostname
end

m.media = {}

function m.media.IsMediaLinkAllowed(link, src)
    if #allowedPatterns == 0 and #blockedPatterns == 0 then
        return true
    end

    local scheme, hostname = parseLink(link)

    if (scheme ~= 'http' and scheme ~= 'https') or not hostname:find('^[%w%-]+%.[%w%-%.]*[%w%-]$')
        or hostname:find('%.%.') then
        IO.Debug(('phone-gta5 / media link refused (no hostname): %s from %s'):format(tostring(link), tostring(src)))
        return false
    end

    if matchesAny(hostname, blockedPatterns) then
        IO.Debug(('phone-gta5 / media link blocked by config: %s from %s'):format(link, tostring(src)))
        return false
    end

    return externalOpen or #allowedPatterns == 0 or matchesAny(hostname, allowedPatterns)
end

function m.media.IsUploadHost(link)
    if #uploadPatterns == 0 then
        return true
    end

    local _, hostname = parseLink(link)

    return hostname ~= nil and matchesAny(hostname, uploadPatterns)
end

local MAX_LINK_LENGTH <const> = 500

m.media.MAX_LINKS = 10

function m.media.IsPostableLink(link, src)
    if type(link) ~= 'string' or #link > MAX_LINK_LENGTH or not m.media.IsMediaLinkAllowed(link, src) then
        return false
    end

    local _, hostname = parseLink(link)

    return m.media.IsUploadHost(link) or (hostname ~= nil and matchesAny(hostname, gifPatterns))
        or m.bridge.IsPlayerCanImportMedia(src)
end

function m.media.PostableLinks(links, src)
    if type(links) ~= 'table' then
        return nil
    end

    local kept = {}

    for i = 1, math.min(#links, m.media.MAX_LINKS) do
        if m.media.IsPostableLink(links[i], src) then
            kept[#kept + 1] = links[i]
        end
    end

    return kept
end
