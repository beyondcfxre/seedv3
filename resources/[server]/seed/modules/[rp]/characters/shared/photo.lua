--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('characters')

local PHOTO_SAFE_HOSTS <const> = {
    { 'fivemanage.com', 'r2' },
    { 'fmfile.com', 'i' }
}

local PHOTO_URL_MAX_LENGTH <const> = 256

function m.IsValidPhotoUrl(url)
    if type(url) ~= 'string' or #url > PHOTO_URL_MAX_LENGTH or url:find('[%c "\'<>\\]') then
        return false
    end

    for i = 1, #PHOTO_SAFE_HOSTS do
        local host <const> = PHOTO_SAFE_HOSTS[i]

        if Utils.IsValidUrl(url, 'https', host[1], host[2]) then
            return true
        end
    end

    return false
end
