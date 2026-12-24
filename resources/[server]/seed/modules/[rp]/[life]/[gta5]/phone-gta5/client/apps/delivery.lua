--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local CALLBACKS <const> = {
    cancelOrder = 'delivery:cancelOrder',
    acceptOrder = 'delivery:acceptOrder',
    releaseOrder = 'delivery:releaseOrder',
    locateAgent = 'delivery:locateAgent',
    agentContact = 'delivery:agentContact',
    customerContact = 'delivery:customerContact',
}

local THROTTLED <const> = { placeOrder = true, cancelOrder = true, acceptOrder = true, releaseOrder = true }

local lastLocateAt

local function refuseRateLimited(cb)
    local jobsbuilder <const> = Modules.Get('jobsbuilder')

    cb({ success = false, error = jobsbuilder and jobsbuilder.DELIVERY_ERRORS.RATE_LIMITED or 0 })
end

m.UI.On('Delivery', function(data, cb)
    if type(data) ~= 'table' then
        return cb(false)
    end

    local action <const> = data.action

    if THROTTLED[action] and not m.impl.CanInteract() then
        return refuseRateLimited(cb)
    end

    if action == 'locateAgent' then
        local now <const> = GetGameTimer()

        if lastLocateAt and now - lastLocateAt < 30000 then
            return refuseRateLimited(cb)
        end

        lastLocateAt = now
    end

    if action == 'getAll' then
        m.TriggerCallback('delivery:getAll', cb, data.parts)
    elseif action == 'getHistory' then
        m.TriggerCallback('delivery:getHistory', cb, data.page)
    elseif action == 'placeOrder' then
        m.TriggerCallback('delivery:placeOrder', cb, {
            buyerId = data.buyerId,
            carrierId = data.carrierId,
            lines = data.lines,
        })
    elseif CALLBACKS[action] then
        m.TriggerCallback(CALLBACKS[action], cb, data.id)
    else
        cb(false)
    end
end)

m:OnNet('phone:delivery:changed', function(change)
    if type(change) == 'table' then
        m.UI.Send('delivery:changed', { kind = change.kind, id = change.id })
    end
end)
