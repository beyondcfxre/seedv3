--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.upload = {
    UploadMethods = {
        Fivemanage = {
            Default = {
                url = 'PRESIGNED_URL',
                field = 'file',
                success = { path = 'data.url' },
                sendPlayer = 'metadata',
            },
        },
    },
}

function m.upload.Get(uploadType)
    local name <const> = (m:CFG().UploadMethod or {})[uploadType]
    local methods <const> = m.upload.UploadMethods[name]
    local method <const> = methods and (methods[uploadType] or methods.Default)

    if not method then
        return nil, name
    end

    local copy <const> = m.util.deep_clone(method)
    copy.method = name

    return copy, name
end
