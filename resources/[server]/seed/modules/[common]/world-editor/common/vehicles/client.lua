--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local entityStreamer = Modules.Get('entity-streamer')

local LOCKED_DOORS <const> = 2

local WorldVehicle = m.WorldVehicle

function WorldVehicle.New(baseNode, model, coords, primaryColor, secondaryColor, livery)
    local self = WorldVehicle:Adopt(baseNode)

    self.model = model
    self.coords = coords
    self.primaryColor = primaryColor
    self.secondaryColor = secondaryColor
    self.livery = livery

    return self
end

local function isColorSet(color)
    return type(color) == 'string' and color ~= ''
end

function WorldVehicle:ApplyColors(vehicleHandle)
    if isColorSet(self.primaryColor) then
        SetVehicleCustomPrimaryColour(vehicleHandle, Utils.HexToRGB(self.primaryColor))
    end

    if isColorSet(self.secondaryColor) then
        SetVehicleCustomSecondaryColour(vehicleHandle, Utils.HexToRGB(self.secondaryColor))
    end
end

function WorldVehicle:ApplyLivery(vehicleHandle)
    local livery <const> = self.livery and math.tointeger(self.livery)

    if not livery then
        return
    end

    GAME.SetEntityProperties(vehicleHandle, { modLivery = livery, mods = { ['48'] = livery } })
end

function WorldVehicle:GetEditorEntity()
    return self.vehicleHandle
end

function WorldVehicle:TakeEditorEntity(previous)
    if previous.model ~= self.model or previous.primaryColor ~= self.primaryColor or previous.secondaryColor ~= self.secondaryColor or previous.livery ~= self.livery then
        return
    end

    if self.streamableVehicle:TakeEntity(previous.streamableVehicle) then
        SetEntityCoords(self.vehicleHandle, self.coords.x, self.coords.y, self.coords.z, false, false, false, false)
        SetEntityHeading(self.vehicleHandle, self.coords.w)
    end
end

function WorldVehicle:MoveEditorEntity(clData)
    if clData.model ~= self.model or clData.primaryColor ~= self.primaryColor or clData.secondaryColor ~= self.secondaryColor or clData.livery ~= self.livery then
        return false
    end

    self.coords = vector4(clData.coords.x, clData.coords.y, clData.coords.z, clData.coords.w)
    self.streamableVehicle.coords = self.coords

    if self.vehicleHandle then
        SetEntityCoords(self.vehicleHandle, self.coords.x, self.coords.y, self.coords.z, false, false, false, false)
        SetEntityHeading(self.vehicleHandle, self.coords.w)
    end

    return true
end

function WorldVehicle:CreateStreamableVehicle()
    local streamableVehicle <const> = entityStreamer.StreamableEntity(rageE.EntityType.Vehicle, self.model, self.coords)
    self.streamableVehicle = streamableVehicle

    streamableVehicle:on('streamedIn', function(vehicleHandle)
        self.vehicleHandle = vehicleHandle

        FreezeEntityPosition(vehicleHandle, true)
        SetEntityInvincible(vehicleHandle, true)
        SetVehicleDoorsLocked(vehicleHandle, LOCKED_DOORS)
        SetVehicleEngineOn(vehicleHandle, false, true, true)
        self:ApplyColors(vehicleHandle)
        self:ApplyLivery(vehicleHandle)

        self:emit('streamedIn', vehicleHandle)
    end)

    streamableVehicle:on('streamedOut', function()
        self.vehicleHandle = nil
        self:emit('streamedOut')
    end)
end

function WorldVehicle:Destroy()
    WorldVehicle.Super.Destroy(self)

    if self.streamableVehicle then
        self.streamableVehicle:Delete()
        self.streamableVehicle = nil
    end
end

function WorldVehicle.FromClientData(clData)
    local baseNode = m.WorldNode.FromClientData(clData)
    local self = WorldVehicle.New(baseNode, clData.model, vector4(clData.coords.x, clData.coords.y, clData.coords.z, clData.coords.w), clData.primaryColor, clData.secondaryColor, clData.livery)
    self:CreateStreamableVehicle()
    return self
end
