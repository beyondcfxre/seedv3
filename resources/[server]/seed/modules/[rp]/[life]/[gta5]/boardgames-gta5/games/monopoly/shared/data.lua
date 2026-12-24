--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local CFG = m:CFG()

local DATA_FILE <const> = "games/monopoly/data/monopoly.json"
local TEXTS_FILE <const> = "games/monopoly/data/monopoly.%s.json"
local FALLBACK_LANGUAGE <const> = "fr-FR"

local data

local function loadFile(file)
    local raw = LoadResourceFile(CURRENT_RESOURCE, ("%s/%s"):format(m:GetPath(), file))

    return raw and json.decode(raw)
end

local function loadTexts()
    return loadFile(TEXTS_FILE:format(SEED.GetLanguageCode())) or loadFile(TEXTS_FILE:format(FALLBACK_LANGUAGE))
end

function m.GetMonopolyData()
    if not data then
        local texts = loadTexts()

        data = m.Monopoly.LoadData(loadFile(DATA_FILE))

        for i, square in ipairs(data.squares) do
            square.name = texts.squares[i]
        end

        for _, deck in ipairs({ "chance", "chest" }) do
            for i, card in ipairs(data[deck]) do
                card.text = texts[deck][i]
            end
        end
    end

    data.startMoney = CFG.MonopolyStartMoney
    data.goSalary = CFG.MonopolyGoSalary
    data.jailFine = CFG.MonopolyJailFine

    return data
end
