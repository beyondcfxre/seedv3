--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sentry')

local strsub = string.sub
local strfind = string.find

local SCRIPT_ERROR = "^1SCRIPT ERROR: "
local SCRIPT_ERROR_LEN = #SCRIPT_ERROR

local SCRIPT_ERROR_END_PATTERN = "%^7\n"

function m.HandleScriptError(scriptError)
    if strsub(scriptError, 1, SCRIPT_ERROR_LEN) ~= SCRIPT_ERROR then
        return nil, nil
    end

    local success, response = pcall(function()
        local errStartPos, errEndPos = strfind(scriptError, SCRIPT_ERROR_END_PATTERN)
        local err = strsub(scriptError, SCRIPT_ERROR_LEN + 1, errStartPos - 1)

        local stackTraceStr = strsub(scriptError, errEndPos + 1)
        local stackTrace = m.StackTrace(stackTraceStr)

        return { err, stackTrace }
    end)

    if not success then
        print("^1[ERREUR] Erreur lors du traitement de l'erreur de script:", response, "^7")
        return nil, nil
    end

    return response[1], response[2]
end

if DEV then
    function TEST_SENTRY_ERROR(msg)
        local success, err = pcall(function()
            error(msg or "Test d'erreur Sentry")
        end)

        if not success then
            m.CaptureException(err, nil, {
                details = "Ceci est un test d'erreur"
            })
        end
    end

    function TEST_SENTRY_SCRIPT_ERROR(msg)
        error(msg or "Test d'erreur Sentry")
    end

    function TEST_SENTRY_COMPLEX_ERROR()
        local data, dataLen = m.TEST_SENTRY_COMPLEX_ERROR_MAKE_DATA()
        m.TEST_SENTRY_COMPLEX_ERROR_PARSE_DATA(data, dataLen)
    end
end