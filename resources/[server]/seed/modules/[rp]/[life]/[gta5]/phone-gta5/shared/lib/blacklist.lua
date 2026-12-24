--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local homoglyphs = {}

do
    local runs <const> = {
        { 0xAA, "a" }, { 0xB2, "2", 0xB3 }, { 0xB9, "1" }, { 0xBA, "o" }, { 0x17F, "s" }, { 0x2B0, "h" }, { 0x2B2, "j" },
        { 0x2B3, "r" }, { 0x2B7, "w" }, { 0x2B8, "y" }, { 0x2E1, "l" }, { 0x2E2, "s" }, { 0x2E3, "x" }, { 0x1D2C, "a" },
        { 0x1D2E, "b" }, { 0x1D30, "d", 0x1D31 }, { 0x1D33, "g", 0x1D3A }, { 0x1D3C, "o" }, { 0x1D3E, "p" },
        { 0x1D3F, "r" }, { 0x1D40, "t", 0x1D41 }, { 0x1D42, "w" }, { 0x1D43, "a" }, { 0x1D47, "b" },
        { 0x1D48, "d", 0x1D49 }, { 0x1D4D, "g" }, { 0x1D4F, "k" }, { 0x1D50, "m" }, { 0x1D52, "o" }, { 0x1D56, "p" },
        { 0x1D57, "t", 0x1D58 }, { 0x1D5B, "v" }, { 0x1D62, "i" }, { 0x1D63, "r" }, { 0x1D64, "u", 0x1D65 },
        { 0x1D9C, "c" }, { 0x1DA0, "f" }, { 0x1DBB, "z" }, { 0x2070, "0" }, { 0x2071, "i" }, { 0x2074, "4", 0x2079 },
        { 0x207F, "n" }, { 0x2080, "0", 0x2089 }, { 0x2090, "a" }, { 0x2091, "e" }, { 0x2092, "o" }, { 0x2093, "x" },
        { 0x2095, "h" }, { 0x2096, "k", 0x2099 }, { 0x209A, "p" }, { 0x209B, "s", 0x209C }, { 0x2102, "c" },
        { 0x210A, "g", 0x210B }, { 0x210C, "h" }, { 0x210D, "h" }, { 0x210E, "h" }, { 0x2110, "i" }, { 0x2111, "i" },
        { 0x2112, "l" }, { 0x2113, "l" }, { 0x2115, "n" }, { 0x2119, "p", 0x211B }, { 0x211C, "r" }, { 0x211D, "r" },
        { 0x2124, "z" }, { 0x2128, "z" }, { 0x212A, "k" }, { 0x212C, "b", 0x212D }, { 0x212F, "e" },
        { 0x2130, "e", 0x2131 }, { 0x2133, "m" }, { 0x2134, "o" }, { 0x2139, "i" }, { 0x2145, "d" },
        { 0x2146, "d", 0x2147 }, { 0x2148, "i", 0x2149 }, { 0x2160, "i" }, { 0x2164, "v" }, { 0x2169, "x" },
        { 0x216C, "l" }, { 0x216D, "c", 0x216E }, { 0x216F, "m" }, { 0x2170, "i" }, { 0x2174, "v" }, { 0x2179, "x" },
        { 0x217C, "l" }, { 0x217D, "c", 0x217E }, { 0x217F, "m" }, { 0x2460, "1", 0x2468 }, { 0x24B6, "a", 0x24CF },
        { 0x24D0, "a", 0x24E9 }, { 0x24EA, "0" }, { 0x2C7C, "j" }, { 0x2C7D, "v" }, { 0xA7F2, "c" }, { 0xA7F3, "f" },
        { 0xA7F4, "q" }, { 0xFF10, "0", 0xFF19 }, { 0xFF21, "a", 0xFF3A }, { 0xFF41, "a", 0xFF5A }, { 0x107A5, "q" },
        { 0x1F12B, "c" }, { 0x1F12C, "r" }, { 0x1F130, "a", 0x1F149 }, { 0x1FBF0, "0", 0x1FBF9 },
    }

    for i = 1, #runs do
        local first <const>, char <const>, last <const> = runs[i][1], runs[i][2], runs[i][3] or runs[i][1]

        for codepoint = first, last do
            homoglyphs[codepoint] = string.char(char:byte() + codepoint - first)
        end
    end

    for codepoint = 0x1D400, 0x1D6A3 do
        homoglyphs[codepoint] = string.char(97 + (codepoint - 0x1D400) % 52 % 26)
    end

    for codepoint = 0x1D7CE, 0x1D7FF do
        homoglyphs[codepoint] = string.char(48 + (codepoint - 0x1D7CE) % 10)
    end
end

local function foldHomoglyphs(text)
    local out = {}

    for _, codepoint in utf8.codes(text) do
        out[#out + 1] = homoglyphs[codepoint] or utf8.char(codepoint)
    end

    return table.concat(out)
end

local blacklist <const> = m:CFG().WordBlacklist

local lookup = {}

if blacklist and blacklist.Enabled then
    for i = 1, #blacklist.Words do
        lookup[blacklist.Words[i]] = true
    end
end

function m.impl.ContainsBlacklistedWord(src, text, innerMatch, app)
    if not (blacklist and blacklist.Enabled and blacklist.Apps[app or 'Other']) or type(text) ~= 'string' then
        return false
    end

    if not utf8.len(text) then
        IO.Debug(('phone-gta5 / text refused (invalid UTF-8) from %s'):format(tostring(src)))
        return true
    end

    local folded <const> = foldHomoglyphs(text:lower())
    local found

    if innerMatch then
        for word in pairs(lookup) do
            if folded:find(word) then
                found = word
                break
            end
        end
    else
        for token in folded:gmatch('%S+') do
            if lookup[token] then
                found = token
                break
            end
        end
    end

    if found then
        IO.Debug(('phone-gta5 / blacklisted word "%s" from %s'):format(found, tostring(src)))
    end

    return found ~= nil
end
