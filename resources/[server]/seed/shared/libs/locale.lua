--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local i18nResource <const> = exports['i18n']

if IS_SERVER then
    local LANGUAGE_FILE <const> = i18nResource:getLocaleFile()

    function getCurrentLocale()
        return LANGUAGE_FILE
    end

    function getLocaleKey(str)
        return LANGUAGE_FILE[str]
    end
else
    local MISSING <const> = {}
    local localeCache <const> = {}

    function getCurrentLocale()
        return i18nResource:getLocaleFile()
    end

    function getLocaleKey(str)
        if type(str) ~= 'string' then
            return nil
        end

        local cached = localeCache[str]
        if cached ~= nil then
            if cached == MISSING then
                return nil
            end

            return cached
        end

        local val = i18nResource:getKey(str)
        if val == nil then
            localeCache[str] = MISSING
            return nil
        end

        localeCache[str] = val
        return val
    end
end

function i18n(str, ...)
    local languageStr = getLocaleKey(str)
    if not languageStr then
        return ("Translation [%s] does not exist"):format(str)
    end

    return string.format(languageStr, ...)
end

function i18nU(str, ...)
    return (i18n(str, ...):gsub('^%l', string.upper))
end