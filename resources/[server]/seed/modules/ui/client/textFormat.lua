--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

local strbyte, strlower, strsub, strlen, strformat = string.byte, string.lower, string.sub, string.len, string.format
local mathfloor, mathtype = math.floor, math.type

local MAX_CHARS_FOR_TEXT_STRING <const> = 2176

local function getTextByteCount(str)
    return #({ strbyte(str, 1, -1) })
end

local FONT_CHAR_TOKEN_COLOUR_RED <const> = 'r'
local FONT_CHAR_TOKEN_COLOUR_GREEN <const> = 'g'
local FONT_CHAR_TOKEN_COLOUR_BLUE <const> = 'b'
local FONT_CHAR_TOKEN_COLOUR_WHITE <const> = 'w'
local FONT_CHAR_TOKEN_COLOUR_YELLOW <const> = 'y'
local FONT_CHAR_TOKEN_COLOUR_PURPLE <const> = 'p'
local FONT_CHAR_TOKEN_COLOUR_PINK <const> = 'q'
local FONT_CHAR_TOKEN_COLOUR_MENU <const> = 'm'
local FONT_CHAR_TOKEN_COLOUR_BLACK <const> = 'l'
local FONT_CHAR_TOKEN_COLOUR_STANDARD <const> = 's'
local FONT_CHAR_TOKEN_COLOUR_GREY <const> = 'c'
local FONT_CHAR_TOKEN_COLOUR_ORANGE <const> = 'o'
local FONT_CHAR_TOKEN_COLOUR_BLUEDARK <const> = 'd'
local FONT_CHAR_TOKEN_COLOUR_FRIENDLY <const> = 'f'

local FONT_CHAR_TOKEN_COLOUR_FOREIGN_LANGUAGE_SUBTITLE <const> = 't'
local FONT_CHAR_TOKEN_SCRIPT_VARIABLE <const> = 'v'
local FONT_CHAR_TOKEN_SCRIPT_VARIABLE_2 <const> = 'u'

local FONT_CHAR_TOKEN_HIGHLIGHT <const> = 'h'
local FONT_CHAR_TOKEN_BOLD <const> = "bold"
local FONT_CHAR_TOKEN_ITALIC <const> = "italic"
local FONT_CHAR_TOKEN_WANTED_STAR <const> = "wanted_star"
local FONT_CHAR_TOKEN_NON_RENDERABLE_TEXT <const> = "nrt"
local FONT_CHAR_TOKEN_ROCKSTAR_LOGO <const> = "ex_r*"
local FONT_CHAR_TOKEN_WANTED_STAR_ABBRIEVIATED <const> = "ws"

local FONT_CHAR <const> = {
    TOKEN_INVALID = nil,

    END = 0,

    TOKEN_DELIMITER = '~',
    TOKEN_UNDERLINE = '_',

    TOKEN_NEWLINE = 'n',

    TOKEN_ESCAPE = '\\',

    TOKEN_NUMBER = 49,
    TOKEN_SUBSTRING = 97,
    TOKEN_DIALOGUE = 122,

    TOKEN_CONTROL_KEY = 107,
    TOKEN_EXCLUDE_FROM_PREVIOUS_BRIEFS = 120,

    TOKEN_ID_BOLD = 200,
    TOKEN_ID_ITALIC = 201,
    TOKEN_ID_NEWLINE = 202,
    TOKEN_ID_DIALOGUE = 203,

    TOKEN_ID_WANTED_STAR = 204,
    TOKEN_ID_ROCKSTAR_LOGO = 205,
    TOKEN_ID_NON_RENDERABLE_TEXT = 206
}

local SPACE_CHAR_ID <const> = 32

local BLIP_STR_LEN <const> = 5

local function getRadarBlipFromToken(pTokenText)
    if strsub(pTokenText, 1, BLIP_STR_LEN) == "BLIP_" then
        return pTokenText + BLIP_STR_LEN
    end

    return nil
end

local STANDARD_TEXT_COLOUR = {255, 255, 255, 255}
local FALLBACK_TOKEN_COLOUR <const> = {0, 0, 0, 0}

local HUD_COLOUR = {
    INVALID = -1,
    PURE_WHITE = 0,
    'WHITE', 'BLACK', 'GREY', 'GREYLIGHT', 'GREYDARK', 'RED', 'REDLIGHT', 'REDDARK', 'BLUE', 'BLUELIGHT', 'BLUEDARK', 'YELLOW', 'YELLOWLIGHT', 'YELLOWDARK', 'ORANGE', 'ORANGELIGHT', 'ORANGEDARK', 'GREEN', 'GREENLIGHT', 'GREENDARK', 'PURPLE', 'PURPLELIGHT', 'PURPLEDARK', 'PINK', 'RADAR_HEALTH', 'RADAR_ARMOUR', 'RADAR_DAMAGE', 'NET_PLAYER1', 'NET_PLAYER2', 'NET_PLAYER3', 'NET_PLAYER4', 'NET_PLAYER5', 'NET_PLAYER6', 'NET_PLAYER7', 'NET_PLAYER8', 'NET_PLAYER9', 'NET_PLAYER10', 'NET_PLAYER11', 'NET_PLAYER12', 'NET_PLAYER13', 'NET_PLAYER14', 'NET_PLAYER15', 'NET_PLAYER16', 'NET_PLAYER17', 'NET_PLAYER18', 'NET_PLAYER19', 'NET_PLAYER20', 'NET_PLAYER21', 'NET_PLAYER22', 'NET_PLAYER23', 'NET_PLAYER24', 'NET_PLAYER25', 'NET_PLAYER26', 'NET_PLAYER27', 'NET_PLAYER28', 'NET_PLAYER29', 'NET_PLAYER30', 'NET_PLAYER31', 'NET_PLAYER32',
    'SIMPLEBLIP_DEFAULT',
    'MENU_BLUE', 'MENU_GREY_LIGHT', 'MENU_BLUE_EXTRA_DARK', 'MENU_YELLOW', 'MENU_YELLOW_DARK', 'MENU_GREEN', 'MENU_GREY', 'MENU_GREY_DARK',
    'MENU_HIGHLIGHT', 'MENU_STANDARD', 'MENU_DIMMED', 'MENU_EXTRA_DIMMED',
    'BRIEF_TITLE',
    'MID_GREY_MP',
    'NET_PLAYER1_DARK', 'NET_PLAYER2_DARK', 'NET_PLAYER3_DARK', 'NET_PLAYER4_DARK', 'NET_PLAYER5_DARK', 'NET_PLAYER6_DARK', 'NET_PLAYER7_DARK', 'NET_PLAYER8_DARK', 'NET_PLAYER9_DARK', 'NET_PLAYER10_DARK', 'NET_PLAYER11_DARK', 'NET_PLAYER12_DARK', 'NET_PLAYER13_DARK', 'NET_PLAYER14_DARK', 'NET_PLAYER15_DARK', 'NET_PLAYER16_DARK', 'NET_PLAYER17_DARK', 'NET_PLAYER18_DARK', 'NET_PLAYER19_DARK', 'NET_PLAYER20_DARK', 'NET_PLAYER21_DARK', 'NET_PLAYER22_DARK', 'NET_PLAYER23_DARK', 'NET_PLAYER24_DARK', 'NET_PLAYER25_DARK', 'NET_PLAYER26_DARK', 'NET_PLAYER27_DARK', 'NET_PLAYER28_DARK', 'NET_PLAYER29_DARK', 'NET_PLAYER30_DARK', 'NET_PLAYER31_DARK', 'NET_PLAYER32_DARK', 'BRONZE', 'SILVER', 'GOLD', 'PLATINUM', 'GANG1', 'GANG2', 'GANG3', 'GANG4', 'SAME_CREW', 'FREEMODE', 'PAUSE_BG', 'FRIENDLY', 'ENEMY', 'LOCATION', 'PICKUP', 'PAUSE_SINGLEPLAYER', 'FREEMODE_DARK', 'INACTIVE_MISSION', 'DAMAGE', 'PINKLIGHT', 'PM_MITEM_HIGHLIGHT', 'SCRIPT_VARIABLE',  'YOGA', 'TENNIS', 'GOLF', 'SHOOTING_RANGE', 'FLIGHT_SCHOOL', 'NORTH_BLUE', 'SOCIAL_CLUB', 'PLATFORM_BLUE', 'PLATFORM_GREEN', 'PLATFORM_GREY', 'FACEBOOK_BLUE', 'INGAME_BG', 'DARTS', 'WAYPOINT', 'MICHAEL', 'FRANKLIN', 'TREVOR', 'GOLF_P1', 'GOLF_P2', 'GOLF_P3', 'GOLF_P4', 'WAYPOINTLIGHT', 'WAYPOINTDARK', 'PANEL_LIGHT', 'MICHAEL_DARK', 'FRANKLIN_DARK', 'TREVOR_DARK', 'OBJECTIVE_ROUTE', 'PAUSEMAP_TINT', 'PAUSE_DESELECT', 'PM_WEAPONS_PURCHASABLE', 'PM_WEAPONS_LOCKED', 'END_SCREEN_BG', 'CHOP', 'PAUSEMAP_TINT_HALF', 'NORTH_BLUE_OFFICIAL', 'SCRIPT_VARIABLE_2',  'H', 'HDARK', 'T', 'TDARK', 'HSHARD', 'CONTROLLER_MICHAEL', 'CONTROLLER_FRANKLIN', 'CONTROLLER_TREVOR', 'CONTROLLER_CHOP', 'VIDEO_EDITOR_VIDEO', 'VIDEO_EDITOR_AUDIO', 'VIDEO_EDITOR_TEXT', 'HB_BLUE', 'HB_YELLOW', 'VIDEO_EDITOR_SCORE',
    'VIDEO_EDITOR_AUDIO_FADEOUT', 'VIDEO_EDITOR_TEXT_FADEOUT', 'VIDEO_EDITOR_SCORE_FADEOUT',
    'HEIST_BACKGROUND',
    'VIDEO_EDITOR_AMBIENT', 'VIDEO_EDITOR_AMBIENT_FADEOUT', 'GANG_BOSS', 'GOON', 'BOSS', 'LOW_FLOW', 'LOW_FLOW_DARK', 'G1', 'G2', 'G3', 'G4', 'G5', 'G6', 'G7', 'G8', 'G9', 'G10', 'G11', 'G12', 'G13', 'G14', 'G15',
    'ADVERSARY',
    'DEGEN_RED', 'DEGEN_YELLOW', 'DEGEN_GREEN', 'DEGEN_CYAN', 'DEGEN_BLUE', 'DEGEN_MAGENTA',
    'STUNT_1', 'STUNT_2',
    'SPECIAL_RACE_SERIES', 'SPECIAL_RACE_SERIES_DARK',
    'CHALLENGE_SERIES',	'CHALLENGE_SERIES_DARK',
    'TECH_GREEN', 'TECH_GREEN_DARK', 'TECH_RED', 'TECH_GREEN_VERY_DARK',
    'PLACEHOLDER_01', 'PLACEHOLDER_02', 'PLACEHOLDER_03', 'PLACEHOLDER_04', 'PLACEHOLDER_05', 'PLACEHOLDER_06', 'PLACEHOLDER_07', 'PLACEHOLDER_08', 'PLACEHOLDER_09', 'PLACEHOLDER_10',
    'JUNK_ENERGY',
    'MAX_COLOURS'
}

for i = 1, #HUD_COLOUR do
    HUD_COLOUR[HUD_COLOUR[i]] = i
    HUD_COLOUR[i] = nil
end

local function getHudColourRgba(hudColour)
    return { GetHudColour(hudColour) }
end

local function getColourFromToken(pTokenText, pOriginalColour)
    local isHCAbbreviated = strsub(pTokenText, 1, 3) == "HC_"
    if isHCAbbreviated or strsub(pTokenText, 1, 11) == "HUD_COLOUR_" then
        local cFullColourTokenText = ''
        if strlen(pTokenText) >= 3 and isHCAbbreviated then
            local tokenEnd = strsub(pTokenText, 4)
            local tokenEndNumber = tonumber(tokenEnd)
            if tokenEndNumber and mathtype(tokenEndNumber) == 'integer' and tokenEndNumber >= 0 then
                return getHudColourRgba(tokenEndNumber)
            end
            cFullColourTokenText = tokenEnd
        else
            cFullColourTokenText = strsub(pTokenText, 12)
        end

        return getHudColourRgba(HUD_COLOUR[cFullColourTokenText])
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_RED then
        return getHudColourRgba(HUD_COLOUR.RED)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_GREEN then
        return getHudColourRgba(HUD_COLOUR.GREEN)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_BLUE then
        return getHudColourRgba(HUD_COLOUR.BLUE)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_WHITE then
        return getHudColourRgba(HUD_COLOUR.WHITE)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_GREY or pTokenText == FONT_CHAR_TOKEN_COLOUR_FOREIGN_LANGUAGE_SUBTITLE then
        return getHudColourRgba(HUD_COLOUR.MENU_GREY)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_ORANGE then
        return getHudColourRgba(HUD_COLOUR.ORANGE)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_YELLOW then
        return getHudColourRgba(HUD_COLOUR.YELLOW)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_PURPLE then
        return getHudColourRgba(HUD_COLOUR.PURPLE)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_PINK then
        return getHudColourRgba(HUD_COLOUR.PINK)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_MENU then
        return getHudColourRgba(HUD_COLOUR.MID_GREY_MP)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_BLACK then
        return getHudColourRgba(HUD_COLOUR.BLACK)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_BLUEDARK then
        return getHudColourRgba(HUD_COLOUR.BLUEDARK)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_STANDARD then
        return pOriginalColour
    end

    if pTokenText == FONT_CHAR_TOKEN_SCRIPT_VARIABLE then
        return getHudColourRgba(HUD_COLOUR.SCRIPT_VARIABLE)
    end

    if pTokenText == FONT_CHAR_TOKEN_SCRIPT_VARIABLE_2 then
        return getHudColourRgba(HUD_COLOUR.SCRIPT_VARIABLE_2)
    end

    if pTokenText == FONT_CHAR_TOKEN_COLOUR_FRIENDLY then
        return getHudColourRgba(HUD_COLOUR.FRIENDLY)
    end

    return FALLBACK_TOKEN_COLOUR
end

local function getSpecificToken(pTokenText)
    if pTokenText == FONT_CHAR.TOKEN_NEWLINE then
        return FONT_CHAR.TOKEN_ID_NEWLINE
    end

    local loweredTokenText = strlower(pTokenText)

    if loweredTokenText == FONT_CHAR_TOKEN_BOLD or loweredTokenText == FONT_CHAR_TOKEN_HIGHLIGHT then
        return FONT_CHAR.TOKEN_ID_BOLD
    end

    if loweredTokenText == FONT_CHAR_TOKEN_ITALIC then
        return FONT_CHAR.TOKEN_ID_ITALIC
    end

    if loweredTokenText == FONT_CHAR_TOKEN_WANTED_STAR or
            loweredTokenText == FONT_CHAR_TOKEN_WANTED_STAR_ABBRIEVIATED then
        return FONT_CHAR.TOKEN_ID_WANTED_STAR
    end

    if loweredTokenText == FONT_CHAR_TOKEN_ROCKSTAR_LOGO then
        return FONT_CHAR.TOKEN_ID_ROCKSTAR_LOGO
    end

    if loweredTokenText == FONT_CHAR_TOKEN_NON_RENDERABLE_TEXT then
        return FONT_CHAR.TOKEN_ID_NON_RENDERABLE_TEXT
    end

    if pTokenText == FONT_CHAR.TOKEN_DIALOGUE then
        return FONT_CHAR.TOKEN_ID_DIALOGUE
    end

    return FONT_CHAR.TOKEN_INVALID
end

local function getControllerIconsFromToken(pTokenText, Icons, pFullString)
end

local function getIconListFormatString(icons, bufferSize, iconParams)
end

local table_create = table.create or table.new

local MAX_TOKEN_LEN <const> = 64

local fTextIconScaler <const> = 1.277
local fTextIconOffset <const> = -0.32

local SAFE_HTML_TAGS <const> = { b = true, i = true, u = true, strong = true, em = true, br = true }

local function getSafeHtmlTag(str, pos)
    local tag, name = string.match(str, '^(</?(%a+) ?/?>)', pos)

    if tag and SAFE_HTML_TAGS[string.lower(name)] then
        return tag
    end

    return nil
end

local function parseToken(pStringIn, bFindColourTokens, pOriginalColour, fButtonSize, iMaxStringLength, bStripColourTokens)
    local MAX_CHARS_FOR_MINOR_HTML_CODE <const> = 10
    local MAX_CHARS_FOR_DETAILED_HTML_CODE <const> = 300
    local MAX_CHARS_FOR_KEY_NAME <const> = 16

    local pStringOut = ''

    local iScaledButtonSize = mathfloor(fButtonSize * fTextIconScaler)
    local iNewCharactersPos = 1
    local pNewCharacters = strsub(pStringIn, iNewCharactersPos, iNewCharactersPos)

    local iNewTextCount = 0

    local TOKEN_STATE = {
        STANDARD_AREA = 1,
        INSIDE_TOKEN_AREA = 2,
        COMPLETED = 3
    }

    local cTokenName = ''
    local iTokenNameCharCount = 0

    local bInsideBold = false
    local bInsideItalic = false

    local iTokenState = TOKEN_STATE.STANDARD_AREA

    local prevChar = nil
    while pNewCharacters ~= '' and iNewTextCount < iMaxStringLength do
        if pNewCharacters == FONT_CHAR.TOKEN_ESCAPE and (iNewTextCount + 1) <= iMaxStringLength then
            local peekPos = iNewCharactersPos + 1
            local peek <const> = strsub(pStringIn, peekPos, peekPos)
            if peek and peek == FONT_CHAR.TOKEN_DELIMITER then
                prevChar = pNewCharacters
                iNewCharactersPos = peekPos
                pNewCharacters = peek
                goto continue
            end
        end

        if pNewCharacters == FONT_CHAR.TOKEN_DELIMITER and
                (prevChar == nil or prevChar ~= FONT_CHAR.TOKEN_ESCAPE) then
            if iTokenState == TOKEN_STATE.STANDARD_AREA then
                iTokenNameCharCount = 0
                iTokenState = TOKEN_STATE.INSIDE_TOKEN_AREA
                prevChar = pNewCharacters
                iNewCharactersPos = iNewCharactersPos + 1
                pNewCharacters = strsub(pStringIn, iNewCharactersPos, iNewCharactersPos)
                goto continue
            elseif iTokenState == TOKEN_STATE.INSIDE_TOKEN_AREA then
                local bInsertColour = false
                local newColour

                if bFindColourTokens then
                    newColour = getColourFromToken(cTokenName, pOriginalColour)
                    bInsertColour = newColour ~= FALLBACK_TOKEN_COLOUR

                    if bStripColourTokens then
                        bInsertColour = false
                    end
                end

                local Icons = {}
                getControllerIconsFromToken(cTokenName, Icons, pStringIn)

                local pBlipToken = getRadarBlipFromToken(cTokenName)
                local iInsertSpecific = getSpecificToken(cTokenName)

                if iInsertSpecific ~= FONT_CHAR.TOKEN_INVALID then
                    if iInsertSpecific == FONT_CHAR.TOKEN_ID_BOLD then
                        local htmlCode = bInsideBold and "</b>" or "<b>"
                        bInsideBold = not bInsideBold

                        pStringOut = pStringOut .. htmlCode
                        iNewTextCount = iNewTextCount + getTextByteCount(htmlCode)
                    elseif iInsertSpecific == FONT_CHAR.TOKEN_ID_ITALIC then
                        local htmlCode = bInsideItalic and "</i>" or "<i>"
                        bInsideItalic = not bInsideItalic

                        pStringOut = pStringOut .. htmlCode
                    elseif iInsertSpecific == FONT_CHAR.TOKEN_ID_WANTED_STAR then
                        local htmlCode = strformat("<img src='wanted_star' width='%d' height='%d'/>", iScaledButtonSize, iScaledButtonSize)

                        pStringOut = pStringOut .. htmlCode
                        iNewTextCount = iNewTextCount + getTextByteCount(htmlCode)
                    elseif iInsertSpecific == FONT_CHAR.TOKEN_ID_ROCKSTAR_LOGO then
                        local cWantedHtmlCode = "\xE2\x88\x91"

                        pStringOut = pStringOut .. cWantedHtmlCode
                        iNewTextCount = iNewTextCount + getTextByteCount(cWantedHtmlCode)
                    elseif iInsertSpecific == FONT_CHAR.TOKEN_ID_NEWLINE then
                        local htmlCode = "<br/>"

                        pStringOut = pStringOut .. htmlCode
                        iNewTextCount = iNewTextCount + getTextByteCount(htmlCode)
                    end
                elseif bInsertColour then
                    local htmlCode = strformat("<FONT COLOR='#%02X%02X%02X'>", newColour[1], newColour[2], newColour[3])

                    pStringOut = pStringOut .. htmlCode
                    iNewTextCount = iNewTextCount + getTextByteCount(htmlCode)
                else
                    if pBlipToken then
                        local htmlCode = strformat("<img src='img_radar_%s' vspace='%d' width='%d' height='%d'/>", strlower(pBlipToken), mathfloor(iScaledButtonSize * fTextIconOffset), iScaledButtonSize, iScaledButtonSize)

                        pStringOut = pStringOut .. htmlCode
                        iNewTextCount = iNewTextCount + getTextByteCount(htmlCode)
                    elseif #Icons > 0 then
                        local params = DEFAULT_ICON_PARAMS
                        params.m_AllowXOSwap = false

                        local htmlCode = getIconListFormatString(Icons, MAX_CHARS_FOR_DETAILED_HTML_CODE, params)
                        pStringOut = pStringOut .. htmlCode
                        iNewTextCount = iNewTextCount + getTextByteCount(htmlCode)
                    else
                        if cTokenName == '' then
                            local tildeCode = "~"

                            pStringOut = pStringOut .. tildeCode
                            iNewTextCount = iNewTextCount + getTextByteCount(tildeCode)
                        end
                    end
                end

                cTokenName = ''
                iTokenNameCharCount = 0
                iTokenState = TOKEN_STATE.STANDARD_AREA

                if iInsertSpecific == FONT_CHAR.TOKEN_ID_NEWLINE then
                    local tempNewCharacter = nil

                    repeat
                        iNewCharactersPos = iNewCharactersPos + 1
                        tempNewCharacter = strbyte(pStringIn, iNewCharactersPos)

                    until tempNewCharacter ~= SPACE_CHAR_ID

                    prevChar = pNewCharacters
                    pNewCharacters = strsub(pStringIn, iNewCharactersPos, iNewCharactersPos)
                else
                    prevChar = pNewCharacters
                    iNewCharactersPos = iNewCharactersPos + 1
                    pNewCharacters = strsub(pStringIn, iNewCharactersPos, iNewCharactersPos)
                end
            end
        elseif iTokenState == TOKEN_STATE.INSIDE_TOKEN_AREA then
            if iTokenNameCharCount <= MAX_TOKEN_LEN then
                cTokenName = cTokenName .. pNewCharacters
                iTokenNameCharCount = iTokenNameCharCount + 1
            else
                IO.Warn(("Token name has more characters (%d) than max of %d"):format(iTokenNameCharCount, MAX_TOKEN_LEN))
            end

            prevChar = pNewCharacters
            iNewCharactersPos = iNewCharactersPos + 1
            pNewCharacters = strsub(pStringIn, iNewCharactersPos, iNewCharactersPos)
        elseif iTokenState == TOKEN_STATE.STANDARD_AREA then
            local pCopied = pNewCharacters

            if pNewCharacters == '<' then
                local cSafeTag = getSafeHtmlTag(pStringIn, iNewCharactersPos)

                if cSafeTag then
                    pCopied = cSafeTag
                    iNewCharactersPos = iNewCharactersPos + #cSafeTag - 1
                else
                    pCopied = '&lt;'
                end
            elseif pNewCharacters == '>' then
                pCopied = '&gt;'
            end

            pStringOut = pStringOut .. pCopied

            iNewTextCount = iNewTextCount + #pCopied
            prevChar = pNewCharacters
            iNewCharactersPos = iNewCharactersPos + 1
            pNewCharacters = strsub(pStringIn, iNewCharactersPos, iNewCharactersPos)
        end

        ::continue::
    end

    if getTextByteCount(pStringOut) < iMaxStringLength - MAX_CHARS_FOR_MINOR_HTML_CODE then
        if bInsideBold then
            local boldCode = "</b>"

            pStringOut = pStringOut .. boldCode
            iNewTextCount = iNewTextCount + getTextByteCount(boldCode)
        end

        if bInsideItalic then
            local italicCode = "</i>"

            pStringOut = pStringOut .. italicCode
            iNewTextCount = iNewTextCount + getTextByteCount(italicCode)
        end
    end

    local iCharCount = getTextByteCount(pStringOut)
    if iCharCount > iMaxStringLength then
        IO.Debug(("Text string has more final characters (%d) after creating final string than max of %d"):format(iCharCount, iMaxStringLength))
        pStringOut = strsub(pStringOut, 1, iMaxStringLength)
    end

    return pStringOut
end

function m.ParseTextFromTextFormat(text)
    return parseToken(text, true, STANDARD_TEXT_COLOUR, 0.0, MAX_CHARS_FOR_TEXT_STRING, false)
end
