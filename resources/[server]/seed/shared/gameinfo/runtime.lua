--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

GameInfo = {}

local strfind = string.find
local strsub = string.sub
local strmatch = string.match
local strbyte = string.byte
local strgmatch = string.gmatch
local strgsub = string.gsub
local strchar = string.char

local XML_ENTITIES = {
    ['&lt;'] = '<',
    ['&gt;'] = '>',
    ['&amp;'] = '&',
    ['&quot;'] = '"',
    ['&apos;'] = "'"
}

local function expandEntities(s)
    s = strgsub(s, '&%a+;', XML_ENTITIES)
    if strfind(s, '&#', 1, true) then
        s = strgsub(s, '&#x(%x+);', function(code)
            return strchar(tonumber(code, 16) % 256)
        end)
        s = strgsub(s, '&#(%d+);', function(code)
            return strchar(tonumber(code) % 256)
        end)
    end
    return s
end

local function parseAttrs(xml, from, to)
    if from > to then
        return nil
    end

    local eq = strfind(xml, '=', from, true)
    if not eq or eq > to then
        return nil
    end

    local attrStr = strsub(xml, from, to)
    local attrs = nil

    if strfind(attrStr, '"', 1, true) then
        for k, v in strgmatch(attrStr, '([^%s=]+)%s*=%s*"([^"]*)"') do
            if strfind(v, '&', 1, true) then
                v = expandEntities(v)
            end
            attrs = attrs or {}
            attrs[k] = v
        end
    end

    if strfind(attrStr, "'", 1, true) then
        for k, v in strgmatch(attrStr, "([^%s=]+)%s*=%s*'([^']*)'") do
            if strfind(v, '&', 1, true) then
                v = expandEntities(v)
            end
            attrs = attrs or {}
            attrs[k] = v
        end
    end

    return attrs
end

local function scanMeta(xml)
    local root = nil
    local stack = {}
    local top = 0
    local pos = 1

    local leafCandidate = false

    local function closeTop()
        local node = stack[top]
        stack[top] = nil
        top = top - 1

        if node.kids then
            node.text = nil
        end

        if top > 0 then
            local parent = stack[top]
            local kids = parent.kids
            if not kids then
                kids = {}
                parent.kids = kids
            end
            kids[#kids + 1] = node
        elseif not root then
            root = node
        end
    end

    while true do
        local lt = strfind(xml, '<', pos, true)
        if not lt then
            break
        end

        if leafCandidate and lt > pos then
            local ws = strfind(xml, '[^ \t\r\n]', pos)
            if ws < lt then
                local last = lt - 1
                local b = strbyte(xml, last)
                while b == 0x20 or b == 0x09 or b == 0x0D or b == 0x0A do
                    last = last - 1
                    b = strbyte(xml, last)
                end

                local text = strsub(xml, ws, last)
                if strfind(text, '&', 1, true) then
                    text = expandEntities(text)
                end

                local node = stack[top]
                node.text = node.text and (node.text .. text) or text
            end
        end

        local c = strbyte(xml, lt + 1)

        if c == 0x2F then
            local gt = strfind(xml, '>', lt + 2, true)
            if not gt then
                break
            end

            leafCandidate = false

            if top > 0 then
                local tag = stack[top].tag
                local afterTag = lt + 2 + #tag
                local nb = strbyte(xml, afterTag)

                if (nb == 0x3E or nb == 0x20 or nb == 0x09 or nb == 0x0D or nb == 0x0A)
                    and strsub(xml, lt + 2, afterTag - 1) == tag then
                    closeTop()
                else
                    local name = strmatch(xml, '^%s*([^%s>]+)', lt + 2)
                    local matchAt = nil

                    if name then
                        for i = top, 1, -1 do
                            if stack[i].tag == name then
                                matchAt = i
                                break
                            end
                        end
                    end

                    if matchAt then
                        while top >= matchAt do
                            closeTop()
                        end
                    end
                end
            end

            pos = gt + 1
        elseif c == 0x3F then
            local _, stop = strfind(xml, '?>', lt + 2, true)
            if not stop then
                break
            end
            pos = stop + 1
        elseif c == 0x21 then
            local stop
            if strsub(xml, lt + 2, lt + 3) == '--' then
                _, stop = strfind(xml, '-->', lt + 4, true)
            elseif strsub(xml, lt + 2, lt + 8) == '[CDATA[' then
                _, stop = strfind(xml, ']]>', lt + 9, true)
            else
                stop = strfind(xml, '>', lt + 1, true)
            end
            if not stop then
                break
            end
            pos = stop + 1
        else
            local gt = strfind(xml, '>', lt + 1, true)
            if not gt then
                break
            end

            local selfClosing = strbyte(xml, gt - 1) == 0x2F
            local name, afterName = strmatch(xml, '^([^%s/>]+)()', lt + 1)

            if name then
                local attrs = parseAttrs(xml, afterName, (selfClosing and gt - 2 or gt - 1))

                if selfClosing then
                    leafCandidate = false

                    local node = { tag = name, attrs = attrs }
                    if top > 0 then
                        local parent = stack[top]
                        local kids = parent.kids
                        if not kids then
                            kids = {}
                            parent.kids = kids
                        end
                        kids[#kids + 1] = node
                    elseif not root then
                        root = node
                    end
                else
                    leafCandidate = true
                    top = top + 1
                    stack[top] = { tag = name, attrs = attrs }
                end
            end

            pos = gt + 1
        end
    end

    while top > 0 do
        closeTop()
    end

    return root
end

function GameInfo.PeekRootTag(xml)
    local pos = 1

    while true do
        local i = xml:find('<', pos, true)
        if not i then
            return nil
        end

        local nextChar = xml:sub(i + 1, i + 1)

        if nextChar == '?' then
            local _, stop = xml:find('?>', i + 2, true)
            if not stop then return nil end
            pos = stop + 1
        elseif nextChar == '!' then
            if xml:sub(i + 1, i + 3) == '!--' then
                local _, stop = xml:find('-->', i + 4, true)
                if not stop then return nil end
                pos = stop + 1
            else
                local stop = xml:find('>', i + 1, true)
                if not stop then return nil end
                pos = stop + 1
            end
        else
            return xml:match('^([%w_][%w_]*)', i + 1)
        end
    end
end

function GameInfo.ParseMeta(xml)
    local root = scanMeta(xml)
    if not root then
        return nil, 'no root element'
    end

    return root
end

local libTable = nil
local specCache = {}

local function newSpecEnv()
    return {
        joaat = ujoaat,
        log = function(message)
            IO.Debug(('gameinfo: %s'):format(message))
        end,
        wantLabel = function() end,

        assert = assert,
        error = error,
        ipairs = ipairs,
        pairs = pairs,
        next = next,
        select = select,
        tonumber = tonumber,
        tostring = tostring,
        type = type,
        string = string,
        table = table,
        math = math
    }
end

local function loadChunk(filePath, env)
    local code = LoadResourceFile(CURRENT_RESOURCE, filePath)
    if not code then
        return nil
    end

    local chunk, chunkError = load(code, ('@%s'):format(filePath), 't', env)
    if not chunk then
        IO.Error(('gameinfo: failed to compile %s: %s'):format(filePath, chunkError))
        return nil
    end

    return chunk()
end

function GameInfo.LoadSpec(name)
    local cached = specCache[name]
    if cached ~= nil then
        return cached or nil
    end

    if not libTable then
        libTable = loadChunk('shared/gameinfo/lib.lua', newSpecEnv())
        if not libTable then
            IO.Warn('gameinfo: shared/gameinfo/lib.lua missing — format specs unavailable')
            specCache[name] = false
            return nil
        end
    end

    local env = newSpecEnv()
    env.lib = libTable

    local spec = loadChunk(('shared/gameinfo/%s/%s.lua'):format(GAMENAME, name), env)
    specCache[name] = spec or false

    return spec
end

local function sectionConsumesRoot(section, rootTag)
    local roots = section.roots
    for i = 1, #roots do
        if roots[i] == rootTag then
            return true
        end
    end
    return false
end

function GameInfo.SpecConsumesRoot(spec, rootTag)
    if not rootTag then
        return false
    end

    local sections = spec.sections
    for i = 1, #sections do
        if sectionConsumesRoot(sections[i], rootTag) then
            return true
        end
    end

    return false
end

function GameInfo.RunSpec(spec, rootNode, ctx, onRecord)
    local rootTag = rootNode.tag
    local sections = spec.sections

    for i = 1, #sections do
        local section = sections[i]

        if sectionConsumesRoot(section, rootTag) then
            local nodes = section.select(rootNode)

            for j = 1, #nodes do
                local key, record = section.extract(nodes[j], ctx)

                if key ~= nil and record ~= nil then
                    onRecord(section.name, key, record)
                end
            end
        end
    end
end
