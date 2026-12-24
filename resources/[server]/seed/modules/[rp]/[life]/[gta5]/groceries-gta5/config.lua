--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.RobberyPoliceAmountRequired = DEV and 0 or 6
CFG.RobberyDuration = DEV and 25 * 1000 or 2.5 * 60 * 1000
CFG.RobberyDistanceToFail = 15.0
CFG.RobberyHeightToFail = 4.0
CFG.RobberyInfluencePoints = 100
CFG.RobberyClerkAttackChance = 10
CFG.RobberyAlarmChance = 30

if CHECK_SERVER_ID("hurricane") then
    CFG.RobberyCooldownMinutes = 25
    CFG.RobberyCharacterCooldownMinutes = 3 * 60
else
    CFG.RobberyCooldownMinutes = 90
    CFG.RobberyCharacterCooldownMinutes = 2 * 60
end

if CHECK_SERVER_ID("hurricane") then
    CFG.RobberyReward = { min = 56000, max = 64000 }
elseif CHECK_SERVER_ID("hurricane") then
    CFG.RobberyReward = { min = 96000, max = 144000 }
else
    CFG.RobberyReward = { min = 75000, max = 90000 }
end

local SNACKS <const> = {
    { name = "cs_meteorite", label = "Meteorite", price = 60 },
    { name = "cs_ecola", label = "eCola", price = 50 },
    { name = "cs_sprunk", label = "Sprunk", price = 50 },
    { name = "cs_redbull", label = "Boisson énergisante", price = 100 },
    { name = "cs_chips", label = "Chips", price = 150 },
    { name = "cs_mixapero", label = "Mix Apéritif", price = 150 },
    { name = "cs_cookie", label = "Cookie", price = 200 },
    { name = "cs_donut", label = "Donut", price = 200 },
    { name = "cs_hotdog", label = "Hotdog", price = 300 },
    { name = "cs_cheeseburger", label = "Cheeseburger", price = 300 },
}

local BOARD_GAMES <const> = {
    { name = "chess_set", label = i18nU("boardgames_item_chess_set"), price = 2500 },
    { name = "checkers_set", label = i18nU("boardgames_item_checkers_set"), price = 1500 },
    { name = "connect4_set", label = i18nU("boardgames_item_connect4_set"), price = 1500 },
    { name = "monopoly_box", label = i18nU("boardgames_item_monopoly_box"), price = 3000 },
    { name = "ouija_board", label = i18nU("boardgames_item_ouija_board"), price = 2000 },
}

if MAP == 'gta5' then
    if CHECK_SERVER_ID("unity_legacy") then
        CFG.Items = {
            { name = "iphone", label = "uPhone", price = 5000, isUnique = true },
            { name = "diving_mask", label = "Masque de plongée", price = 24000 },
            { name = "boombox", label = i18n('boombox'), price = 8000 },
            { name = "cups", label = 'Gobelets', price = 500 },
            { name = "hair_tie", label = 'Pince à cheveux', price = 1400 },
            { name = "printer_paper", label = 'Papier à imprimer', price = 500 },
            { name = "keyring", label = "Porte-clés", price = 500, isUnique = true },
            { name = "document_holder", label = i18n("items_document_holder"), price = 500, isUnique = true },

            { name = "pet_ball", label = i18nU('pet_ball'), price = 800 },

            { name = "fishingrod", label = "Canne à pêche", price = 1600 },
            { name = "fishingbait", label = "Appât", price = 50 },

            { name = "cs_water", label = "Bouteille d'eau", price = 80 * 5 },
            { name = "cs_bread", label = "Pain", price = 120 * 5 },

            { name = "cleaning_rag", label = "Chiffon", price = 120 * 5 },

            { name = "advent_calendar", label = "Calendrier de l'Avent", price = 200000 },
        }
    elseif CHECK_SERVER_ID("hurricane") then
        local PRICE_MULT = 5.0

        CFG.Items = {
            { name = "diving_mask", label = "Masque de plongée", price = 4000 * PRICE_MULT },
            { name = "boombox", label = i18n('boombox'), price = 3200 * PRICE_MULT },
            { name = "cups", label = 'Gobelets', price = 500 * PRICE_MULT },
            { name = "hair_tie", label = 'Pince à cheveux', price = 1400 * PRICE_MULT },
            { name = "printer_paper", label = 'Papier à imprimer', price = 500 * PRICE_MULT },
            { name = "keyring", label = "Porte-clés", price = 500 * PRICE_MULT, isUnique = true },
            { name = "document_holder", label = i18n("items_document_holder"), price = 500 * PRICE_MULT, isUnique = true },

            { name = "pet_ball", label = i18nU('pet_ball'), price = 160 * PRICE_MULT },

            { name = "fishingrod", label = "Canne à pêche", price = 1600 * PRICE_MULT },
            { name = "fishingbait", label = "Appât", price = 50 * PRICE_MULT },

            { name = "cs_water", label = "Bouteille d'eau", price = 320 * PRICE_MULT },
            { name = "cs_bread", label = "Pain", price = 400 * PRICE_MULT },

            { name = "cleaning_rag", label = "Chiffon", price = 400 * PRICE_MULT },

            { name = "advent_calendar", label = "Calendrier de l'Avent", price = 200000 },
        }
    elseif CHECK_SERVER_ID("hurricane") then
        CFG.Items = {
            { name = "radio", label = "Radio", price = 1000, isUnique = true },
            { name = "iphone", label = "uPhone", price = 5000, isUnique = true },
            { name = "diving_mask", label = "Masque de plongée", price = 20000 },
            { name = "boombox", label = i18n('boombox'), price = 22000 },
            { name = "cups", label = 'Gobelets', price = 500 },
            { name = "hair_tie", label = 'Pince à cheveux', price = 1400 },
            { name = "printer_paper", label = 'Papier à imprimer', price = 500 },
            { name = "keyring", label = "Porte-clés", price = 500, isUnique = true },
            { name = "document_holder", label = i18n("items_document_holder"), price = 500, isUnique = true },

            { name = "pet_ball", label = i18nU('pet_ball'), price = 800 },

            { name = "fishingrod", label = "Canne à pêche", price = 1600 },
            { name = "fishingbait", label = "Appât", price = 50 },

            { name = "cs_water", label = "Bouteille d'eau", price = 1600 },
            { name = "cs_bread", label = "Pain", price = 2000 },

            { name = "cleaning_rag", label = "Chiffon", price = 2000 },

            { name = "advent_calendar", label = "Calendrier de l'Avent", price = 200000 },
        }
    else
        CFG.Items = {
            { name = "radio", label = "Radio", price = 1000, isUnique = true },
            { name = "iphone", label = "uPhone", price = 5000, isUnique = true },
            { name = "diving_mask", label = "Masque de plongée", price = 24000 },
            { name = "boombox", label = i18n('boombox'), price = 8000 },
            { name = "cups", label = 'Gobelets', price = 500 },
            { name = "hair_tie", label = 'Pince à cheveux', price = 1400 },
            { name = "printer_paper", label = 'Papier à imprimer', price = 500 },
            { name = "keyring", label = "Porte-clés", price = 500, isUnique = true },
            { name = "document_holder", label = i18n("items_document_holder"), price = 500, isUnique = true },

            { name = "pet_ball", label = i18nU('pet_ball'), price = 800 },

            { name = "fishingrod", label = "Canne à pêche", price = 1600 },
            { name = "fishingbait", label = "Appât", price = 50 },

            { name = "cs_water", label = "Bouteille d'eau", price = 80 * 5 },
            { name = "cs_bread", label = "Pain", price = 120 * 5 },

            { name = "cleaning_rag", label = "Chiffon", price = 120 * 5 },

            { name = "advent_calendar", label = "Calendrier de l'Avent", price = CHECK_SERVER_ID("unity") and 30000 or 200000 },
        }
    end
    local mult <const> = CHECK_SERVER_ID("hurricane") and 5.0 or 1.0
    for i = 1, #SNACKS do
        local item <const> = SNACKS[i]
        CFG.Items[#CFG.Items + 1] = { name = item.name, label = item.label, price = item.price * mult }
    end
    for i = 1, #BOARD_GAMES do
        local item <const> = BOARD_GAMES[i]
        CFG.Items[#CFG.Items + 1] = { name = item.name, label = item.label, price = item.price * mult }
    end
elseif MAP == 'london' then
    CFG.Items = {
        { name = "iphone", label = "uPhone", price = 1500 },
        { name = "diving_mask", label = "Masque de plongée", price = 2500 },

        { name = "pet_ball", label = i18nU('pet_ball'), price = 250 },

        { name = "fishingrod", label = "Canne à pêche", price = 500 },
        { name = "fishingbait", label = "Appât", price = 50 },

        { name = "uv_lamp", label = "Lampe UV", price = 1100 },

        { name = "cs_water", label = "Bouteille d'eau", price = 50 },
        { name = "cs_bread", label = "Pain", price = 100 },
    }
end

Modules.Get("groceries-gta5"):CFG(CFG)