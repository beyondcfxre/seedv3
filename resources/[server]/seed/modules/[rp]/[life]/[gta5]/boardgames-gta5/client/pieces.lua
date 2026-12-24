--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local PieceSet = {}
PieceSet.__index = PieceSet

local SURFACE_SEARCH <const> = 0.1
local FOOTPRINT <const> = { vec2(0.0, 0.0), vec2(0.015, 0.0), vec2(-0.015, 0.0), vec2(0.0, 0.015), vec2(0.0, -0.015) }

function PieceSet.New(board, scale, ground, heading, normal)
    return setmetatable({ board = board, scale = scale or 1.0, ground = ground or 0.0, heading = heading, normal = normal, objects = {} }, PieceSet)
end

function m.ScaleEntity(entity, scale)
    local forward, right, up, at = GetEntityMatrix(entity)

    forward, right, up = norm(forward) * scale.y, norm(right) * scale.x, norm(up) * scale.z
    SetEntityMatrix(entity, forward.x, forward.y, forward.z, right.x, right.y, right.z, up.x, up.y, up.z, at.x, at.y, at.z)
end

function m.BoardOffset(board, point)
    local forward, right, up = GetEntityMatrix(board)
    local offset = GetOffsetFromEntityGivenWorldCoords(board, point.x, point.y, point.z)

    return vec3(offset.x / (#right * #right), offset.y / (#forward * #forward), offset.z / (#up * #up))
end

function PieceSet:Place(entity, pos, heading, rotation)
    local world = GetOffsetFromEntityInWorldCoords(self.board, pos.x, pos.y, pos.z)
    local boardHeading = self.heading or GetEntityHeading(self.board)

    SetEntityCoordsNoOffset(entity, world.x, world.y, world.z, false, false, false)

    if rotation then
        SetEntityRotation(entity, rotation.x, rotation.y, boardHeading + rotation.z, 2, false)
    else
        SetEntityHeading(entity, boardHeading + (heading or 0.0))
    end

    if self.normal then
        GAME.AlignEntityToNormal(entity, self.normal)
    end

    if self.scale ~= 1.0 then
        m.ScaleEntity(entity, vec3(self.scale, self.scale, self.scale))
    end
end

function PieceSet:Spawn(key, model, pos, heading, rotation)
    local current = self.objects[key]

    if current and current.model == model then
        current.moving = nil
        current.pos, current.heading = pos, heading
        self:Place(current.entity, pos, heading, rotation)
        return current.entity
    end

    self:Remove(key)

    local freeModel = GAME.RequestModel(model)
    local entity = CreateObjectNoOffset(joaat(model), 0.0, 0.0, 0.0, false, false, false)

    freeModel()
    SetEntityCollision(entity, false, false)
    FreezeEntityPosition(entity, true)
    SetEntityLodDist(entity, 60)
    self:Place(entity, pos, heading, rotation)
    self.objects[key] = { entity = entity, model = model, pos = pos, heading = heading }

    return entity
end

function PieceSet:OnSurface(pos)
    local top = -math.huge

    for _, offset in ipairs(FOOTPRINT) do
        local x, y = pos.x + offset.x, pos.y + offset.y
        local point = m.CastRay(GetOffsetFromEntityInWorldCoords(self.board, x, y, SURFACE_SEARCH), GetOffsetFromEntityInWorldCoords(self.board, x, y, -SURFACE_SEARCH), self.board)

        top = math.max(top, point and m.BoardOffset(self.board, point).z or self.ground)
    end

    return pos + vec3(0.0, 0.0, top)
end

function PieceSet:Get(key)
    return self.objects[key]
end

function PieceSet:Move(key, pos, heading, duration, hop)
    local object = self.objects[key]
    if not object then
        return
    end

    local from, fromHeading = object.pos, object.heading or 0.0
    local token = (object.moving or 0) + 1

    if #(pos - from) < 0.001 then
        hop = 0.0
    end

    object.moving = token
    object.pos, object.heading = pos, heading or fromHeading

    CreateThread(function()
        local start = GetGameTimer()

        while object.moving == token and DoesEntityExist(object.entity) do
            local t = math.min((GetGameTimer() - start) / duration, 1.0)
            local eased = t * t * (3 - 2 * t)
            local current = from + (pos - from) * eased + vec3(0.0, 0.0, math.sin(t * math.pi) * (hop or 0.0))

            self:Place(object.entity, current, fromHeading + ((heading or fromHeading) - fromHeading) * eased)

            if t >= 1.0 then
                object.moving = nil
                break
            end

            Wait(0)
        end
    end)
end

m.DIE_FACES = {
    [1] = vec3(0.0, 0.0, 0.0),
    [2] = vec3(90.0, 0.0, 0.0),
    [3] = vec3(0.0, -90.0, 0.0),
    [4] = vec3(0.0, 90.0, 0.0),
    [5] = vec3(-90.0, 0.0, 0.0),
    [6] = vec3(180.0, 0.0, 0.0),
}

function PieceSet:Roll(key, pos, rotation, duration, from)
    local object = self.objects[key]
    if not object then
        return
    end

    local token = (object.moving or 0) + 1
    local spin = vec3(math.random(540, 900), math.random(360, 720), math.random(180, 540))

    object.moving = token
    object.pos = pos
    self:Place(object.entity, from, nil, rotation + spin)

    CreateThread(function()
        local start = GetGameTimer()

        while object.moving == token and DoesEntityExist(object.entity) do
            local t = math.min((GetGameTimer() - start) / duration, 1.0)
            local bounce = math.abs(math.sin(t * math.pi * 2.5)) * 0.05 * (1.0 - t)

            self:Place(object.entity, from + (pos - from) * t + vec3(0.0, 0.0, bounce), nil, rotation + spin * (1.0 - t))

            if t >= 1.0 then
                object.moving = nil
                break
            end

            Wait(0)
        end
    end)
end

function PieceSet:Hold(key)
    local object = self.objects[key]

    if object then
        object.moving = (object.moving or 0) + 1
    end
end

function PieceSet:IsMoving()
    for _, object in pairs(self.objects) do
        if object.moving then
            return true
        end
    end

    return false
end

function PieceSet:Remove(key)
    local object = self.objects[key]
    if not object then
        return
    end

    object.moving = nil
    GAME.DeleteEntity(object.entity)
    self.objects[key] = nil
end

function PieceSet:Keys()
    local keys = {}

    for key in pairs(self.objects) do
        keys[#keys + 1] = key
    end

    return keys
end

function PieceSet:Clear()
    for key in pairs(self.objects) do
        self:Remove(key)
    end
end

m.PieceSet = PieceSet
