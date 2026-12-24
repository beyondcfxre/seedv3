--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("properties-gta5")

local CFG = m:CFG()

m.furnitureObjs = {}

local math_cos = math.cos

function m.GetFurnitureRotation(entity)
    local forward, right, up = GetEntityMatrix(entity)
    right = right / #right
    forward = forward / #forward
    up = up / #up

    local roll = math.asin(math.max(-1.0, math.min(1.0, -right.z)))
    local pitch, yaw

    if math.abs(math_cos(roll)) > 1e-6 then
        yaw = math.atan(right.y, right.x)
        pitch = math.atan(forward.z, up.z)
    else
        yaw = 0.0
        pitch = math.atan(-up.y, forward.y)
    end

    return vector3(math.deg(pitch), math.deg(roll), math.deg(yaw))
end

function m.ScaleEntity(entity, coords, rot, scale)
    SEED.ApplyEntityScaleMatrix(entity, coords, rot, scale, 0)
end

local function isNearSearchSpot(coords)
    if not m.isBurgling then
        return false
    end

    local searchSpots <const> = m.currentProperty.interiorCfg.extra?.searchSpots
    if not searchSpots then
        return false
    end

    local clearance <const> = CFG.BurglaryFurnitureClearance or 1.5

    for i = 1, #searchSpots do
        if #(searchSpots[i].xyz - coords) < clearance then
            return true
        end
    end

    return false
end

function m.LoadFurniture(furniture, shellCoords)
    local interiorCfg = m.currentProperty.interiorCfg
    shellCoords = shellCoords or m.GetInteriorCenterCoords(interiorCfg)

    local pos = furniture.position
    local coords = vec3(
        pos.x + shellCoords.x,
        pos.y + shellCoords.y,
        pos.z + shellCoords.z
    )

    if isNearSearchSpot(coords) then
        return
    end

    local entity = GAME.SpawnObject(furniture.object, coords, false, true, true, true)
    local rot = furniture.rotation
    furniture.scale = furniture.scale or vec3(1.0, 1.0, 1.0)

    m.ScaleEntity(entity, coords, rot, furniture.scale)
    m.furnitureObjs[#m.furnitureObjs + 1] = {
        entity = entity,
        id = furniture.id,
        object = furniture.object,
        position = pos,
        worldPosition = coords,
        rotation = rot,
        scale = furniture.scale
    }

    FreezeEntityPosition(entity, true)
    SetEntityCollision(entity, true, false)
end

function m.LoadFurnitures()
    if not m.currentProperty then
        return
    end

    local furnitures = m.currentProperty.data.furnitures
    if not furnitures then
        return
    end

    local interiorCfg = m.currentProperty.interiorCfg
    local shellCoords = m.GetInteriorCenterCoords(interiorCfg)
    for i = 1, #furnitures do
        m.LoadFurniture(furnitures[i], shellCoords)
    end
end

function m.UnloadFurniture(furniture, furnitureIdx)
    if furnitureIdx then
        local furnitureObj = m.furnitureObjs[furnitureIdx]
        if furnitureObj then
            if furnitureObj.entity then
                GAME.DeleteEntity(furnitureObj.entity)
            end

            table.remove(m.furnitureObjs, furnitureIdx)
        end

        return
    end

    for i = 1, #m.furnitureObjs do
        local furnitureObj = m.furnitureObjs[i]

        if furnitureObj.id == furniture.id then
            if furnitureObj.entity then
                GAME.DeleteEntity(furnitureObj.entity)
            end

            table.remove(m.furnitureObjs, i)
            return
        end
    end
end

function m.UnloadFurnitures()
    for i = 1, #m.furnitureObjs do
        local furnitureObj = m.furnitureObjs[i]
        if furnitureObj.entity then
            GAME.DeleteEntity(furnitureObj.entity)
        end
    end

    table.wipe(m.furnitureObjs)
end

function m.AddFurnitures(furnitures)
    local currentFurnitures = m.currentProperty.data.furnitures

    for i = 1, #furnitures do
        local furniture = furnitures[i]
        m.LoadFurniture(furniture)

        currentFurnitures[#currentFurnitures + 1] = {
            id = furniture.id,
            object = furniture.object,
            position = furniture.position,
            rotation = furniture.rotation,
            scale = furniture.scale
        }
    end

    m.Modeler:UpdateFurnitures()
end

function m.RemoveFurnitures(furnitures)
    local furnituresToRemove = {}
    for i = #furnitures, 1, -1 do
        local furniture = furnitures[i]
        furnituresToRemove[furniture.id] = true
        m.UnloadFurniture(furniture)
    end

    local currentFurnitures = m.currentProperty.data.furnitures
    if not currentFurnitures then
        return
    end

    for i = #currentFurnitures, 1, -1 do
        local furniture = currentFurnitures[i]

        if furnituresToRemove[furniture.id] then
            table.remove(currentFurnitures, i)
        end
    end

    m.Modeler:UpdateFurnitures()
end

function m.UpdateFurnitures(furnitures)
    local furnituresToUpdate = {}

    for i = 1, #furnitures do
        local furniture = furnitures[i]
        furnituresToUpdate[furniture.id] = furniture
    end

    local currentFurnitures = m.currentProperty.data.furnitures
    if currentFurnitures then
        for i = 1, #currentFurnitures do
            local furniture = currentFurnitures[i]
            local furnitureToUpdate = furnituresToUpdate[furniture.id]

            if furnitureToUpdate then
                furniture.position = furnitureToUpdate.position
                furniture.rotation = furnitureToUpdate.rotation
                furniture.scale = furnitureToUpdate.scale
                m.UnloadFurniture(furniture)
                m.LoadFurniture(furniture)
            end
        end
    end

    m.Modeler:UpdateFurnitures()
end

m:OnNet("addFurnitures", function(furnitures)
    m.AddFurnitures(furnitures)
end)

m:OnNet("removeFurnitures", function(furnitures)
    m.RemoveFurnitures(furnitures)
end)

m:OnNet("updateFurnitures", function(furnitures)
    m.UpdateFurnitures(furnitures)
end)
