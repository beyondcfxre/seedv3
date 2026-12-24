--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local target = Modules.Get('target')
local entityStreamer = Modules.Get('entity-streamer')

local WorldObject = m.WorldObject

local function tiltOf(coords)
    local pitch, roll = tonumber(coords.pitch) or 0.0, tonumber(coords.roll) or 0.0
    if pitch == 0.0 and roll == 0.0 then
        return nil
    end

    return vector2(pitch, roll)
end

local function scaleOf(coords)
    if type(coords) ~= 'table' then
        return nil
    end
    local sx = tonumber(coords.sx) or 1.0
    local sy = tonumber(coords.sy) or 1.0
    local sz = tonumber(coords.sz) or 1.0
    local vec = vector3(sx, sy, sz)
    if not SEED.IsScaleModified(vec) then
        return nil
    end
    return vec
end

local function applyObjectTransform(handle, coords, tilt, scale)
    if scale and SEED.IsScaleModified(scale) then
        local rot = vector3(tilt and tilt.x or 0.0, tilt and tilt.y or 0.0, coords.w or 0.0)
        SEED.ApplyEntityScaleMatrix(handle, coords.xyz, rot, scale, rageE.EulerRotOrder.YXZ)
        return
    end

    SetEntityCoordsNoOffset(handle, coords.x, coords.y, coords.z, false, false, false)
    if tilt then
        SetEntityRotation(handle, tilt.x, tilt.y, coords.w or 0.0, rageE.EulerRotOrder.YXZ, false)
    else
        SetEntityHeading(handle, coords.w or 0.0)
    end
end

function WorldObject.New(baseNode, model, coords, interactions, interactionDistance, frozen, tilt, scale)
    local self = WorldObject:Adopt(baseNode)

    self.model = model
    self.coords = coords
    self.tilt = tilt
    self.scale = scale
    self.interactions = interactions
    self.interactionDistance = interactionDistance or 2.0
    self.frozen = frozen

    return self
end

function WorldObject:GetEditorEntity()
    return self.objectHandle
end

function WorldObject:TakeEditorEntity(previous)
    if previous.model ~= self.model or previous.frozen ~= self.frozen then
        return
    end

    if self.streamableObject:TakeEntity(previous.streamableObject) then
        applyObjectTransform(self.objectHandle, self.coords, self.tilt, self.scale)
    end
end

function WorldObject:MoveEditorEntity(clData)
    if clData.model ~= self.model or clData.frozen ~= self.frozen then
        return false
    end

    self.coords = vector4(clData.coords.x, clData.coords.y, clData.coords.z, clData.coords.w)
    self.tilt = tiltOf(clData.coords)
    self.scale = scaleOf(clData.coords)
    self.streamableObject.coords = self.coords
    self.streamableObject.tilt = self.tilt
    self.streamableObject.scale = self.scale

    if self.objectHandle then
        applyObjectTransform(self.objectHandle, self.coords, self.tilt, self.scale)
    end

    return true
end

function WorldObject:CreateStreamableObject()
    local streamableObject <const> = entityStreamer.StreamableEntity(rageE.EntityType.Object, self.model, self.coords)
    streamableObject.noOffset = true
    streamableObject.tilt = self.tilt
    streamableObject.scale = self.scale
    self.streamableObject = streamableObject

    streamableObject:on('streamedIn', function(objectHandle)
        self.objectHandle = objectHandle

        FreezeEntityPosition(objectHandle, self.frozen ~= false)
        SetEntityInvincible(objectHandle, true)

        if self.interactions then
            local interactionTarget <const> = target.Entity(objectHandle, {
                distance = self.interactionDistance,
                mode = #self.interactions == 1 and 'prompt' or 'both'
            })

            interactionTarget:AddOptions(self.interactions)

            self.interactionTarget = interactionTarget
        end

        self:emit('streamedIn', objectHandle)
    end)

    streamableObject:on('streamedOut', function()
        if self.interactionTarget then
            self.interactionTarget:Destroy()
            self.interactionTarget = nil
        end

        self.objectHandle = nil
        self:emit('streamedOut')
    end)
end

function WorldObject:Destroy()
    WorldObject.Super.Destroy(self)

    if self.streamableObject then
        self.streamableObject:Delete()
        self.streamableObject = nil
    end
end

function WorldObject.FromClientData(clData)
    local baseNode = m.WorldNode.FromClientData(clData)
    local self = WorldObject.New(baseNode, clData.model, vector4(clData.coords.x, clData.coords.y, clData.coords.z, clData.coords.w), nil, nil, clData.frozen, tiltOf(clData.coords), scaleOf(clData.coords))
    self:CreateStreamableObject()
    return self
end
