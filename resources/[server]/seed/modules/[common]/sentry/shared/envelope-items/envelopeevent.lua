--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('sentry')

local EnvelopeEvent = {}
local __instance = {
    __index = EnvelopeEvent,
    __type = "EnvelopeEvent"
}

function EnvelopeEvent.New(eventId, timestamp, platform, options)
    local self = setmetatable({}, __instance)

    self.eventId = eventId or UUID.V4()
    self.timestamp = timestamp or os.date("!%Y-%m-%dT%H:%M:%S.000Z")
    self.platform = platform or "other"

    self.level = options.level
    self.logger = options.logger
    self.transaction = options.transaction
    self.serverName = options.serverName
    self.release = options.release
    self.dist = options.dist
    self.tags = options.tags
    self.environment = options.environment
    self.modules = options.modules
    self.fingerprint = options.fingerprint
    self.extra = options.extra

    return self
end

function EnvelopeEvent:GetType()
    return "event"
end

function EnvelopeEvent:SetUser(user)
    self.user = user
end

function EnvelopeEvent:AddException(exception)
    if not self.exception then
        self.exception = {
            values = {}
        }
    end

    self.exception.values[#self.exception.values + 1] = exception
end

function EnvelopeEvent:Serialize()
    return { type = 'event' }, {
        event_id = self.eventId,
        timestamp = self.timestamp,
        platform = self.platform,

        level = self.level,
        logger = self.logger,
        transaction = self.transaction,
        server_name = self.serverName,
        release = self.release,
        dist = self.dist,
        tags = self.tags,
        environment = self.environment,
        modules = self.modules,
        fingerprint = self.fingerprint,
        extra = self.extra,

        exception = self.exception,
        user = self.user
    }
end

setmetatable(EnvelopeEvent, {
    __call = function(self, ...)
        return EnvelopeEvent.New(...)
    end
})

m.EnvelopeEvent = EnvelopeEvent