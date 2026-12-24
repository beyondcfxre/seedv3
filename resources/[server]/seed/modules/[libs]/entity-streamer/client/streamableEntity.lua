--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('entity-streamer')

local MODEL_LOAD_TIMEOUT <const> = 10000
local RETRY_DELAY_MAX <const> = 60000
local RETRY_DELAY_MIN <const> = 5000

local VALID_ENTITIES_TYPES = {
    [rageE.EntityType.Ped] = true,
    [rageE.EntityType.Vehicle] = true,
    [rageE.EntityType.Object] = true
}

local StreamableEntity = {}
local __instance = {
    __index = StreamableEntity,
    __type = 'StreamableEntity'
}

function StreamableEntity.New(type, model, coords, extras)
    if not VALID_ENTITIES_TYPES[type] or not model or not coords then
        IO.Debug('Invalid StreamableEntity data', type, model, coords)
        return
    end

    local self = setmetatable(EventBase(), __instance)
    local id = #m.streamableEntities + 1

    if id > m.streamableMaxId then
        m.streamableMaxId = id
    end

    self.type = type
    self.model = math.type(model) == 'float' and math.tointeger(model) or model
    self.coords = coords
    self.noOffset = false
    self.handle = -1
    self.id = id
    self.extras = extras or {}

    m.streamableEntities[id] = self

    return self
end

local function callHook(self, hook, handle)
    if not hook then
        return
    end

    local ok, err = pcall(hook, self, handle)
    if not ok then
        IO.Warn(('StreamableEntity %s hook failed: %s'):format(tostring(self.id), tostring(err)))
    end
end

function StreamableEntity:SetExtra(key, value)
    self.extras[key] = value
end

function StreamableEntity:GetExtra(key)
    return self.extras[key]
end

function StreamableEntity:SetStreamingDistance(distance)
    self.streamingDistance = distance
end

local function loadModel(model)
    local hash <const> = type(model) == 'number' and model or joaat(model)

    if HasModelLoaded(hash) then
        return true
    end

    if not IsModelInCdimage(hash) then
        return false, 'model not in the game files'
    end

    RequestModel(hash)

    local timeout <const> = GetGameTimer() + MODEL_LOAD_TIMEOUT
    while not HasModelLoaded(hash) do
        if GetGameTimer() > timeout then
            SetModelAsNoLongerNeeded(hash)
            return false, ('model not loaded after %d ms'):format(MODEL_LOAD_TIMEOUT)
        end

        Wait(0)
    end

    return true
end

local function spawnEntity(self)
    local loaded <const>, reason <const> = loadModel(self.model)
    if not loaded then
        return reason
    end

    if self.type == rageE.EntityType.Ped then
        self.handle = GAME.SpawnPed(self.model, self.coords.xyz, self.coords.w, false, true)
    elseif self.type == rageE.EntityType.Vehicle then
        self.handle = GAME.SpawnVehicle(self.model, self.coords.xyz, self.coords.w, false, true)
    elseif self.type == rageE.EntityType.Object then
        self.handle = GAME.SpawnObject(self.model, self.coords.xyz, false, true, self.noOffset, true)

        if self.scale and SEED.IsScaleModified(self.scale) then
            local rot = vector3(
                self.tilt and self.tilt.x or 0.0,
                self.tilt and self.tilt.y or 0.0,
                self.coords.w or 0.0
            )
            SEED.ApplyEntityScaleMatrix(self.handle, self.coords.xyz, rot, self.scale, rageE.EulerRotOrder.YXZ)
        elseif self.tilt then
            SetEntityRotation(self.handle, self.tilt.x, self.tilt.y, self.coords.w or 0.0, rageE.EulerRotOrder.YXZ, false)
        elseif self.coords.w ~= nil then
            SetEntityHeading(self.handle, self.coords.w)
        end
    end
end

local function spawnFailed(self, reason)
    self.failures = (self.failures or 0) + 1
    self.retryAt = GetGameTimer() + math.min(RETRY_DELAY_MIN * 2 ^ (self.failures - 1), RETRY_DELAY_MAX) // 1

    if self.failures == 1 then
        IO.Warn(('StreamableEntity %s (model %s) not spawned: %s'):format(tostring(self.id), tostring(self.model), tostring(reason)))
    end
end

function StreamableEntity:Spawn()
    if self.handle ~= -1 or self.deleted then
        return false
    end

    local ok <const>, result <const> = pcall(spawnEntity, self)
    local handle <const> = self.handle

    if not ok or not handle or handle <= 0 or not DoesEntityExist(handle) then
        if handle and handle > 0 then
            GAME.DeleteEntity(handle)
        end

        self.handle = -1

        if not self.deleted then
            spawnFailed(self, ok and (result or 'no entity created') or result)
        end

        return false
    end

    self.failures = nil
    self.retryAt = nil

    if self.deleted then
        GAME.DeleteEntity(handle)
        self.handle = -1

        return false
    end

    self:emit('streamedIn', handle)
    callHook(self, self.onStreamedIn, handle)
    return true
end

function StreamableEntity:TakeEntity(previous)
    local handle = previous.handle

    if handle == -1 or self.handle ~= -1 then
        return false
    end

    previous.handle = -1
    previous:emit('streamedOut', handle)
    callHook(previous, previous.onStreamedOut, handle)

    self.handle = handle
    self:emit('streamedIn', handle)
    callHook(self, self.onStreamedIn, handle)

    return true
end

function StreamableEntity:DeleteEntity()
    if self.handle == -1 then
        return false
    end

    local previousHandle = self.handle
    GAME.DeleteEntity(previousHandle)

    self.handle = -1
    self:emit('streamedOut', previousHandle)
    callHook(self, self.onStreamedOut, previousHandle)
    return true
end

function StreamableEntity:Delete()
    self.deleted = true
    self:DeleteEntity()
    m.streamableEntities[self.id] = nil
end

function StreamableEntity:GetHandle()
    return self.handle
end

setmetatable(StreamableEntity, {
    __index = EventBase,
    __call = function(self, ...)
        return StreamableEntity.New(...)
    end
})

m.StreamableEntity = StreamableEntity