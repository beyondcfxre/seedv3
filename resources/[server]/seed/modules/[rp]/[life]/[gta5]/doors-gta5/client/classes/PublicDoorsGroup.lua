--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('doors-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicDoorsGroup = m.PublicDoorsGroup

local EDITOR_HIGHLIGHT_REFRESH_MS <const> = 500
local EDITOR_DOOR_PROPS <const> = { 'object', 'secondaryObject' }

local editorHighlights = {}

function PublicDoorsGroup.New(baseNode, coords, societies, doors)
    local self = PublicDoorsGroup:Adopt(baseNode)
    self.coords = coords
    self.societies = societies or {}
    self.doors = doors or {}

    self:Spawn()

    return self
end

function PublicDoorsGroup:Spawn()
    local runtimeDoors = {}

    for i = 1, #self.doors do
        local d = self.doors[i]

        local objCoords = d.object.coords
        local door = {
            type = d.type,
            locked = d.locked or false,
            autoLock = d.autoLock or false,
            object = { d.object.model, vector3(objCoords.x, objCoords.y, objCoords.z) },
        }

        if d.secondaryObject and d.secondaryObject.model then
            local secCoords = d.secondaryObject.coords
            door.secondaryObject = { d.secondaryObject.model, vector3(secCoords.x, secCoords.y, secCoords.z) }
        end

        if d.keypad then
            door.keypad = true
        end

        if d.unbreakable then
            door.unbreakable = true
        end

        if d.broken then
            door.broken = d.broken
        end

        if d.keypadPosition then
            local kp = d.keypadPosition
            local kpCoords = vector3(kp.x, kp.y, kp.z)

            if kpCoords ~= vector3(0.0, 0.0, 0.0) then
                door.keypadPosition = { coords = kpCoords, heading = kp.w or 0.0 }
            end
        end

        runtimeDoors[i] = door
    end

    self.doors = runtimeDoors

    m.RegisterDoorsGroup(self)
end

function PublicDoorsGroup:Destroy()
    PublicDoorsGroup.Super.Destroy(self)
    m.UnregisterDoorsGroup(self)
end

local function setEditorDoorsOutlined(entities, state)
    for entity in pairs(entities) do
        if DoesEntityExist(entity) then
            SetEntityDrawOutline(entity, state)
        end
    end
end

local function collectEditorDoorEntities(doors, entities)
    for i = 1, #doors do
        for j = 1, #EDITOR_DOOR_PROPS do
            local prop = rawtype(doors[i]) == 'table' and doors[i][EDITOR_DOOR_PROPS[j]]
            local coords = rawtype(prop) == 'table' and prop.model and prop.coords

            if coords then
                local model = rawtype(prop.model) == 'string' and GetHashKey(prop.model) or prop.model
                local entity = GetClosestObjectOfType(coords.x, coords.y, coords.z, 1.0, model, false, false, false)

                if entity ~= 0 then
                    entities[entity] = true
                end
            end
        end
    end
end

function PublicDoorsGroup.OnEditorSelected(nodeId, fieldValues)
    local doors = rawtype(fieldValues.doors) == 'table' and fieldValues.doors or {}
    local outlined = {}

    editorHighlights[nodeId] = outlined

    SEED.Thread(function()
        while editorHighlights[nodeId] == outlined do
            setEditorDoorsOutlined(outlined, false)
            table.wipe(outlined)
            
            collectEditorDoorEntities(doors, outlined)

            local r, g, b = worldEditorMod.GetPrimaryColor()
            SetEntityDrawOutlineColor(r, g, b, 255)
            setEditorDoorsOutlined(outlined, true)

            Wait(EDITOR_HIGHLIGHT_REFRESH_MS)
        end
    end)
end

function PublicDoorsGroup.OnEditorDeselected(nodeId)
    local outlined = editorHighlights[nodeId]
    editorHighlights[nodeId] = nil

    if outlined then
        setEditorDoorsOutlined(outlined, false)
    end
end

function PublicDoorsGroup.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicDoorsGroup.New(
        baseNode,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil,
        clData.societies or {},
        clData.doors or {}
    )
end
