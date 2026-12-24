--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('Marketplace', function(data, cb)
    if type(data) ~= 'table' then
        return
    end

    local action = data.action

    if action == 'getPosts' then
        m.TriggerCallback('marketplace:getPosts', cb, { filter = data.filter, lastId = data.lastId })
    elseif action == 'sendPost' then
        m.TriggerCallback('marketplace:createPost', cb, data.data)
    elseif action == 'deletePost' then
        m.TriggerCallback('marketplace:deletePost', cb, data.id)
    end
end)

m:OnNet('phone:marketplace:newPost', function(post)
    m.UI.Send('marketPlace:newPost', post)
end)
