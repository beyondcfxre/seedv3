--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5'); if not DEV then return end

CreateThread(function()
    local failed = {}

    local function check(label, ok)
        if not ok then
            failed[#failed + 1] = label
        end
    end

    local util <const> = m.util

    local generated <const> = util.GenerateString(200)
    check('GenerateString charset', #generated == 200 and not generated:find('[^a-zA-Z1-9]'))
    check('GenerateString default length', #util.GenerateString() == 15)

    local numbers <const> = { '5551234', '555-9876' }
    local formatted <const> = util.FormatNumber(numbers)
    check('FormatNumber keeps the digits', util.FormatNumber('5551234'):gsub('%D', '') == '5551234')
    check('FormatNumber list', formatted ~= numbers and formatted[1] == util.FormatNumber('5551234')
        and numbers[2] == '555-9876')
    check('FormatNumber non-string', util.FormatNumber(nil) == '')

    local decoded <const> = { a = 1 }
    check('decodeMaybe', util.decodeMaybe('{"a":1}').a == 1 and util.decodeMaybe(decoded) == decoded
        and util.decodeMaybe(nil) == nil and util.decodeMaybe('not json') == nil)

    check('bool', util.bool(true) and util.bool(1) and not util.bool(false) and not util.bool(0)
        and not util.bool(nil))

    local blacklist <const> = m:CFG().WordBlacklist

    if blacklist and blacklist.Enabled and blacklist.Apps.Other then
        local word

        for i = 1, #blacklist.Words do
            if blacklist.Words[i]:find('^%l+$') then
                word = blacklist.Words[i]
                break
            end
        end

        if word then
            local disguised <const> = word:gsub('%l', function(letter)
                return utf8.char(0x1D41A + letter:byte() - 97)
            end)
            local contains <const> = m.impl.ContainsBlacklistedWord

            check('blacklist homoglyph word', contains(0, 'Hey ' .. disguised .. ' you'))
            check('blacklist innerMatch', contains(0, 'xx' .. disguised .. 'yy', true))
            check('blacklist whole words only', not contains(0, 'xx' .. disguised .. 'yy', false))
        end
    end

    local method <const>, name <const> = m.upload.Get('Image')
    check('upload method resolves', name ~= 'Fivemanage' or (method and method.url == 'PRESIGNED_URL'
        and method.method == 'Fivemanage' and m.upload.UploadMethods.Fivemanage.Default.method == nil))


    if #failed == 0 then
        IO.Info('phone selftest ok')
    else
        IO.Warn('phone selftest FAILED: ' .. table.concat(failed, ', '))
    end
end)
