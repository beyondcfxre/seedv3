--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local PAUSE <const> = "PAUSE"
local ACCENTS <const> = {
    ["à"] = "A", ["â"] = "A", ["ä"] = "A", ["À"] = "A", ["Â"] = "A",
    ["é"] = "E", ["è"] = "E", ["ê"] = "E", ["ë"] = "E", ["É"] = "E", ["È"] = "E", ["Ê"] = "E",
    ["î"] = "I", ["ï"] = "I", ["Î"] = "I",
    ["ô"] = "O", ["ö"] = "O", ["Ô"] = "O",
    ["ù"] = "U", ["û"] = "U", ["ü"] = "U", ["Û"] = "U",
    ["ç"] = "C", ["Ç"] = "C",
}
local WORD_SPOTS <const> = {
    [m.OuijaWords.YES] = "YES",
    [m.OuijaWords.NO] = "NO",
    [m.OuijaWords.GOODBYE] = "GOODBYE",
}

m.OUIJA_PAUSE = PAUSE

function m.OuijaSpell(text, maxLength)
    local spots = {}
    local count = 0

    text = text:gsub("[\xC3][\x80-\xBF]", ACCENTS):upper()

    for char in text:gmatch(".") do
        if count >= maxLength then
            break
        end

        if char:match("[A-Z0-9]") then
            spots[#spots + 1] = char
            count += 1
        elseif char == " " and #spots > 0 and spots[#spots] ~= PAUSE then
            spots[#spots + 1] = PAUSE
        end
    end

    if spots[#spots] == PAUSE then
        spots[#spots] = nil
    end

    return spots
end

function m.OuijaWordSpot(word)
    return WORD_SPOTS[word]
end
