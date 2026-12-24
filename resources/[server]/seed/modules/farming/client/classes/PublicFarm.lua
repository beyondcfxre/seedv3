--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('farming')
local CFG = m:CFG()

local DRAW_DISTANCE <const> = 50.0

local PED_ACTION_MARGIN <const> = 2.5

local actionBusyUntil = 0

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local target = Modules.Get('target')

local PublicFarm = m.PublicFarm

function PublicFarm.New(baseNode, farmType, zoneLabel, helpLabel, marker, radius, schema, actionCoords, ped, blip)
    local self = PublicFarm:Adopt(baseNode)
    self.type = farmType
    self.zoneLabel = zoneLabel
    self.helpLabel = helpLabel
    self.marker = marker
    self.radius = radius
    self.schema = schema
    self.actionCoords = actionCoords
    self.ped = ped
    self.blip = blip
    self.limitReached = false

    self:Spawn()

    return self
end

function PublicFarm:GetRadius()
    if rawtype(self.radius) ~= 'number' or self.radius <= 0 then
        return CFG.MarkerSize.x
    end

    return self.radius
end

function PublicFarm:GetZoneRadius()
    return self:GetRadius() / 2.0
end

function PublicFarm:Spawn()
    self:BindInteraction()
end

function PublicFarm:TriggerAction()
    if GetGameTimer() < actionBusyUntil then
        return
    end

    if self.limitReached then
        SEED.Notification('Vous avez ~r~atteint la limite~s~ de gains journaliers.')
        return
    end

    local schemaName = m.Schemas[self.schema]
    actionBusyUntil = GetGameTimer() + m.GetSchemaDelay(schemaName)

    m:EmitServer('startAction', self.id)

    m.SchemasCB[schemaName](self.id)
end

function PublicFarm:IsActionOnPed()
    local ped = self.ped
    if not ped or not ped.coords then
        return false
    end

    local pedCoords = vec3(ped.coords.x, ped.coords.y, ped.coords.z)
    local radius = self:GetZoneRadius() + PED_ACTION_MARGIN

    for i = 1, #self.actionCoords do
        if #(self.actionCoords[i] - pedCoords) <= radius then
            return true
        end
    end

    return false
end

function PublicFarm:ClearInteraction()
    if self.zones then
        for i = 1, #self.zones do
            self.zones[i]:Destroy()
        end

        self.zones = nil
    end

    if self.interactionOnPed then
        self.ped:SetInteractions(nil)
        self.interactionOnPed = false
    end
end

function PublicFarm:BindInteraction()
    self:ClearInteraction()

    if not self:IsActionOnPed() then
        self:SpawnActionZones()
        return
    end

    self.ped:SetInteractions({
        {
            label = self.helpLabel,
            icon = 'hand',
            onSelect = function()
                self:TriggerAction()
            end,
        },
    })

    self.interactionOnPed = true
end

function PublicFarm:SpawnActionZones()
    self.zones = {}

    for i = 1, #self.actionCoords do
        self.zones[i] = self:SpawnActionZone(self.actionCoords[i])
    end
end

function PublicFarm:SpawnActionZone(coords)
    local radius = self:GetRadius()

    local zone = target.Circle({ coords = coords - vec3(0.0, 0.0, 1.05), radius = self:GetZoneRadius() }, {
        marker = self.marker and {
            type = CFG.MarkerType,
            colour = { r = CFG.MarkerColor.r, g = CFG.MarkerColor.g, b = CFG.MarkerColor.b, a = 255 },
            scale = vector3(radius, radius, CFG.MarkerSize.z),
            minDistance = DRAW_DISTANCE,
        } or nil,
        mode = 'prompt',
    })

    zone:AddOption(self.helpLabel):on('select', function()
        self:TriggerAction()
    end)

    zone:on('exited', function()
        m:EmitServer('stopAction', self.id)
    end)

    return zone
end

function PublicFarm:SetActionCoords(newCoords)
    local wasSinglePoint = #self.actionCoords == 1
    self.actionCoords = { newCoords }

    if not wasSinglePoint or self:IsActionOnPed() ~= (self.interactionOnPed == true) then
        self:BindInteraction()
        return
    end

    local zone = self.zones and self.zones[1]
    if not zone then
        return
    end

    zone:Destroy()
    self.zones[1] = self:SpawnActionZone(newCoords)
end

function PublicFarm:Destroy()
    PublicFarm.Super.Destroy(self)
    self:ClearInteraction()
end

local function resolveActionCoords(clData)
    local raw = rawtype(clData.coords) == 'table' and clData.coords or nil
    if not raw or #raw == 0 then
        return nil
    end

    if not clData.staticCoords then
        raw = { raw[m.GetFarmActionIndex(clData.nodeId)] or raw[1] }
    end

    local coords = {}
    for i = 1, #raw do
        coords[i] = vector3(raw[i].x, raw[i].y, raw[i].z)
    end

    return coords
end

function PublicFarm.ShouldDisplay(clData)
    return not clData.whitelistedJob or CPlayer.IsCharacterInSociety(clData.whitelistedJob)
end

function PublicFarm.FromClientData(clData)
    local actionCoords = resolveActionCoords(clData)
    if not actionCoords then
        IO.Warn(('Farm %s has no usable action coords'):format(clData.nodeId))
        return nil
    end

    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local ped = clData.ped and npcsMod.WorldNpc.FromClientData(clData.ped) or nil
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicFarm.New(baseNode, clData.type, clData.zoneLabel, clData.helpLabel, clData.marker, clData.radius, clData.schema, actionCoords, ped, blip)
end

m.PublicFarm = PublicFarm