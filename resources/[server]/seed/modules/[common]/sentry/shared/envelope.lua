--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sentry')

local Envelope = {}
local __instance = {
    __index = Envelope,
    __type = "Envelope"
}

function Envelope.New(eventId, dsn, sdk, sentAt)
    local self = setmetatable({}, __instance)

    self.headers = {
        eventId = eventId or UUID.V4(),
        dsn = dsn,
        sdk = sdk,
        sentAt = sentAt or os.date("!%Y-%m-%dT%H:%M:%S.000Z")
    }

    self.items = {}

    return self
end

function Envelope:AddEventItem(event)
    local eventType = event:GetType()
    local found = false

    for i = 1, #self.items do
        if self.items[i]:GetType() == eventType then
            found = true
            break
        end
    end

    if found then
        return ('An item of type %s already exists in the envelope.'):format(eventType)
    end

    self.items[#self.items + 1] = event
end

function Envelope:SerializeHeaders()
    local headers = self.headers

    return {
        event_id = headers.eventId,
        sdk = headers.sdk,
        sent_at = headers.sentAt
    }
end

function Envelope:Serialize()
    local parts = json.encode(self:SerializeHeaders())

    for i = 1, #self.items do
        local itemHeaders, payload = self.items[i]:Serialize()

        parts = parts .. (('\n%s\n'):format(json.encode(itemHeaders)))

        if type(payload) == 'string' then
            parts = parts .. payload
        else
            local stringifiedPayload = json.encode(payload)
            parts = parts .. stringifiedPayload
        end
    end

    return parts
end

setmetatable(Envelope, {
    __call = function(self, ...)
        return Envelope.New(...)
    end
})

m.Envelope = Envelope