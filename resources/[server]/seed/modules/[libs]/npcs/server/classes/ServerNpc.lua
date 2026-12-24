--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local ServerNpc = {}
local __instance = { __index = ServerNpc, __type = 'ServerNpc' }

local function unsignedModel(model)
    local value = math.floor(tonumber(model) or 0)

    if value < 0 then
        return value + 0x100000000
    end

    return value
end

local function packComponents(value)
    if type(value) ~= 'table' then
        return ''
    end

    local ok, packed = pcall(msgpack.pack, value)
    return ok and packed or ''
end

function ServerNpc.New(uid, data)
    assert(type(uid) == 'number' or type(uid) == 'string', 'ServerNpc expects a number or string uid')

    local self = setmetatable({}, __instance)

    self.uid = uid
    self.data = data
    self.model = unsignedModel(data.model)
    self.coords = data.coords or vector3(0.0, 0.0, 0.0)
    self.heading = tonumber(data.heading) or 0.0
    self.name = data.name
    self.animation = data.animation
    self.hasInteraction = data.hasInteraction == true
    self.components = data.components

    return self
end

setmetatable(ServerNpc, {
    __call = function(_, ...)
        return ServerNpc.New(...)
    end,
})

function ServerNpc:ToSyncRecord()
    local animation = self.animation
    local animDict, animName, animFlag = '', '', 0

    if type(animation) == 'table' then
        animDict = animation.dict or ''
        animName = animation.name or ''
        animFlag = tonumber(animation.flag) or 0
    elseif type(animation) == 'string' then
        animName = animation
    end

    local model = math.floor(tonumber(self.model) or 0)
    local modelSigned = model >= 0x80000000

    return {
        model = model & 0xFFFFFFFF,
        coords = self.coords,
        heading = self.heading,
        name = self.name or '',
        animDict = animDict,
        animName = animName,
        animFlag = animFlag,
        hasInteraction = self.hasInteraction,
        hasAnim = animName ~= '',
        isNumericId = type(self.uid) == 'number',
        modelSigned = modelSigned,
        componentsBlob = packComponents(self.components),
    }
end

function ServerNpc:Update(data)
    self.data = data
    self.model = unsignedModel(data.model)
    self.coords = data.coords or self.coords
    self.heading = tonumber(data.heading) or self.heading
    self.name = data.name
    self.animation = data.animation
    self.hasInteraction = data.hasInteraction == true
    self.components = data.components

    return self
end

SEED.Classes = SEED.Classes or {}
SEED.Classes.ServerNpc = ServerNpc
