--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-events-gta5')

local worldEditorMod = Modules.Get('world-editor')

local function getMissionsManager(nodeType)
    return IS_SERVER and worldEditorMod.WorldRoot:GetNodeManager(nodeType) or worldEditorMod.GetNodeManager(nodeType)
end

local function toPlainMission(node)
    local plain = {}
    for _, fieldDef in ipairs(node.GetEditorFields()) do
        plain[fieldDef.name] = node[fieldDef.name]
    end
    return plain
end

m.MissionNodeTypes = {}

m.STEAL_VEHICLE_CONTAINER_MODEL = 'prop_container_ld'

m.StealVehicleDeliveryNodeTypes = {
    CONTAINER = 'steal-vehicle-container-deliveries',
    DROP = 'steal-vehicle-drop-deliveries',
}

m.StealVehicleDeliveryKinds = {}

m.STEAL_VEHICLE_DELIVERY_ZONE_PREFIX = 'steal_vehicle_delivery:'
m.STEAL_VEHICLE_DELIVERY_ZONE_DISTANCE = 150.0

m.StealVehicleDeliveryStates = {
    IDLE = 0,
    WAITING = 1,
    HANDING_OVER = 2,
}

m.THREATS_STORIES = {
    { tier = 1, victimScenario = "WORLD_HUMAN_STAND_MOBILE" },
    { tier = 1, victimScenario = "WORLD_HUMAN_SMOKING" },
    { tier = 2, victimScenario = "WORLD_HUMAN_HANG_OUT_STREET" },
    { tier = 2, victimScenario = "WORLD_HUMAN_CLIPBOARD" },
    { tier = 3, victimScenario = "WORLD_HUMAN_STAND_IMPATIENT" },
    { tier = 3, victimScenario = "WORLD_HUMAN_STAND_MOBILE" },
}

function m.GetRandomMission(autoEventType, getWeight)
    local nodeType = m.MissionNodeTypes[autoEventType]
    local manager = nodeType and getMissionsManager(nodeType)
    if not manager then
        return nil
    end

    local pool = {}
    local totalWeight = 0

    for _, node in pairs(manager:GetAllNodes()) do
        local weight = getWeight and getWeight(node) or 1

        if weight > 0 then
            totalWeight = totalWeight + weight
            pool[#pool + 1] = { node = node, weight = weight }
        end
    end

    if #pool == 0 then
        return nil
    end

    local roll = math.random() * totalWeight

    for _, entry in ipairs(pool) do
        roll = roll - entry.weight

        if roll <= 0 then
            return toPlainMission(entry.node)
        end
    end

    return toPlainMission(pool[#pool].node)
end

function m.GetRandomNode(nodeTypes, canPick)
    local pool = {}

    for _, nodeType in ipairs(nodeTypes) do
        local manager = getMissionsManager(nodeType)

        for _, node in pairs(manager and manager:GetAllNodes() or {}) do
            if not canPick or canPick(node) then
                pool[#pool + 1] = { node = node, nodeType = nodeType }
            end
        end
    end

    if #pool == 0 then
        return nil
    end

    local entry = pool[math.random(#pool)]

    return toPlainMission(entry.node), entry.nodeType, entry.node
end

function m.RegisterMissionNodeType(autoEventType, nodeType, fields, editorProperties)
    m.MissionNodeTypes[autoEventType] = nodeType

    return m.RegisterNodeType(nodeType, fields, editorProperties)
end

function m.RegisterNodeType(nodeType, fields, editorProperties, clientVisible)
    local nodeClass = Class.Define('MissionNode:' .. nodeType, {
        extends = worldEditorMod.WorldNode,
        manual = true
    })

    function nodeClass.GetEditorFields()
        return fields
    end

    function nodeClass.GetEditorProperties()
        return {
            label = i18n(editorProperties.labelKey),
            icon = editorProperties.icon,
            description = i18n(editorProperties.descriptionKey),
        }
    end

    function nodeClass.New(baseNode, fieldValues)
        local self = nodeClass:Adopt(baseNode)
        worldEditorMod.ApplyNodeFields(self, fieldValues or {})
        return self
    end

    function nodeClass.DbFrom(doc)
        local baseNode = worldEditorMod.WorldNode.DbFrom(doc.baseNode)
        return nodeClass.New(baseNode, doc)
    end

    worldEditorMod.RegisterNodeType(nodeType, nodeClass, { serverOnly = not clientVisible })

    return nodeClass
end

local ThreatsMission = m.RegisterMissionNodeType(m.AutoEventType.THREATS, 'threats-missions', {
    {
        name = 'criminal',
        label = 'editor_label_criminal',
        type = 'group',
        fields = {
            { name = 'models', label = 'editor_label_models', help = 'editor_help_one_model_drawn_per_contract', type = 'pedModel', isArray = true },
            { name = 'position', label = 'editor_label_position', type = 'vector4' },
        },
    },
    {
        name = 'victim',
        label = 'victim',
        type = 'group',
        fields = {
            { name = 'models', label = 'editor_label_models', help = 'editor_help_one_model_drawn_per_contract', type = 'pedModel', isArray = true },
            { name = 'position', label = 'editor_label_position', type = 'vector4' },
        },
    },
    { name = 'participatingDistance', label = 'editor_label_participation_distance', type = 'number', min = 0 },
    { name = 'reward', label = 'editor_label_reward', help = 'editor_help_threats_reward_rarity', type = 'number', min = 0 },
}, {
    labelKey = 'node_type_threats_missions_label',
    icon = 'report',
    descriptionKey = 'node_type_threats_missions_description'
})

function ThreatsMission.GetEditorPosition(values)
    local positions = {}

    for _, name in ipairs({ 'criminal', 'victim' }) do
        local role = values[name]
        if role and role.position ~= nil then
            positions[#positions + 1] = role.position
        end
    end

    return worldEditorMod.GetPositionsCenter(positions)
end

m.RegisterMissionNodeType(m.AutoEventType.GO_FAST, 'go-fast-missions', {
    { name = 'from', label = 'layouts.words.starting_point', type = 'vector4' },
    { name = 'to', label = 'editor_label_arrival_point', type = 'vector4' },
    { name = 'criminalNpcModel', label = 'editor_label_criminal_npc_model', type = 'pedModel' },
    { name = 'model', label = 'vehicle', type = 'vehicleModel' },
    { name = 'participatingDistance', label = 'editor_label_participation_distance', type = 'number', min = 0 },
    { name = 'reward', label = 'editor_label_reward', type = 'number', min = 0 },
    { name = 'giveBackDistance', label = 'editor_label_return_distance', type = 'number', min = 0 },
}, {
    labelKey = 'node_type_go_fast_missions_label',
    icon = 'directions_car',
    descriptionKey = 'node_type_go_fast_missions_description'
})

local KothMission = m.RegisterMissionNodeType(m.AutoEventType.KOTH, 'koth-missions', {
    { name = 'label', label = 'editor_label_place_name', type = 'string' },
    { name = 'center', label = 'editor_label_zone_center', type = 'vector3' },
    { name = 'radius', label = 'radius', type = 'number', min = 0 },
    { name = 'participatingDistance', label = 'editor_label_participation_distance', type = 'number', min = 0 },
    {
        name = 'rewards',
        label = 'rewards',
        type = 'group',
        fields = {
            { name = 'influenceForWinner', label = 'editor_label_influence_winner', type = 'number', min = 0 },
            { name = 'crewXpForParticipant', label = 'editor_label_crew_xp_participant', type = 'number', min = 0 },
            { name = 'crewXpForWinner', label = 'editor_label_crew_xp_winner_additional', type = 'number', min = 0 },
        },
    },
}, {
    labelKey = 'node_type_koth_missions_label',
    icon = 'flag',
    descriptionKey = 'node_type_koth_missions_description'
})

function KothMission.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.center, radius = values.radius },
    }
end

m.RegisterMissionNodeType(m.AutoEventType.PACKAGE, 'package-missions', {
    { name = 'coords', label = 'editor_label_position', type = 'vector4' },
    { name = 'distanceToParticipateFromSpawnLocation', label = 'editor_label_participation_distance', type = 'number', min = 0 },
    {
        name = 'itemsInVehicleInventory',
        label = 'editor_label_items_in_the_vehicle',
        type = 'group',
        isArray = true,
        optional = true,
        fields = {
            { name = 'name', label = 'editor_label_item', type = 'item' },
            { name = 'amount', label = 'layouts.words.quantity', type = 'number', min = 1 },
        },
    },
}, {
    labelKey = 'node_type_package_missions_label',
    icon = 'local_shipping',
    descriptionKey = 'node_type_package_missions_description'
})

local StealVehicleMission = m.RegisterMissionNodeType(m.AutoEventType.STEAL_VEHICLE, 'steal-vehicle-missions', {
    { name = 'vehicleModel', label = 'vehicle', type = 'vehicleModel' },
    { name = 'coords', label = 'editor_label_position', type = 'vector4' },
    { name = 'searchRadius', label = 'editor_label_search_radius', type = 'number', min = 0 },
}, {
    labelKey = 'node_type_steal_vehicle_missions_label',
    icon = 'directions_car',
    descriptionKey = 'node_type_steal_vehicle_missions_description'
})

function StealVehicleMission.GetEditorMarkers(values)
    return {
        { type = 'sphere', coords = values.coords, radius = values.searchRadius },
    }
end

local ContainerDelivery = m.RegisterNodeType(m.StealVehicleDeliveryNodeTypes.CONTAINER, {
    { name = 'buyer', label = 'buyer', type = 'node', nodeType = 'npcs' },
    { name = 'container', label = 'editor_label_container_position', type = 'vector4', previewModel = m.STEAL_VEHICLE_CONTAINER_MODEL },
}, {
    labelKey = 'node_type_steal_vehicle_container_deliveries_label',
    icon = 'inventory_2',
    descriptionKey = 'node_type_steal_vehicle_container_deliveries_description'
}, true)

local DropDelivery = m.RegisterNodeType(m.StealVehicleDeliveryNodeTypes.DROP, {
    { name = 'buyer', label = 'buyer', type = 'node', nodeType = 'npcs' },
}, {
    labelKey = 'node_type_steal_vehicle_drop_deliveries_label',
    icon = 'local_parking',
    descriptionKey = 'node_type_steal_vehicle_drop_deliveries_description'
}, true)

local netEventMod = Modules.Get('net-event')

local npcs = Modules.Get('npcs')

local function createDeliveryZone(node, buyerCoords)
    return netEventMod.NetEvent(m.STEAL_VEHICLE_DELIVERY_ZONE_PREFIX .. node.id, buyerCoords.xyz, m.StealVehicleDeliveryStates.IDLE, {}, m.STEAL_VEHICLE_DELIVERY_ZONE_DISTANCE)
end

for _, delivery in ipairs({ ContainerDelivery, DropDelivery }) do
    function delivery:Destroy()
        delivery.Super.Destroy(self)

        if self.zone and netEventMod.NetEvent.List[self.zone:GetId()] == self.zone then
            netEventMod.NetEvent.List[self.zone:GetId()] = nil
        end
    end

    if IS_SERVER then
        local deliveryDbFrom = delivery.DbFrom

        function delivery.DbFrom(doc)
            local self = deliveryDbFrom(doc)

            self.buyer = doc.buyer and npcs.WorldNpc.DbFrom(doc.buyer)
            self.zone = self.buyer and createDeliveryZone(self, self.buyer.coords)

            return self
        end

        function delivery:OnUpdated()
            if self.zone then
                self.zone.coords = self.buyer.coords.xyz
            end
        end

        function delivery:GetClientData()
            return {
                nodeId = self.id,
                buyerCoords = self.buyer and self.buyer.coords,
            }
        end
    else
        function delivery.FromClientData(clData)
            local self = delivery:Adopt(worldEditorMod.WorldNode.FromClientData(clData))

            local buyerCoords = clData.buyerCoords or (type(clData.buyer) == 'table' and clData.buyer.coords)

            if buyerCoords and tonumber(buyerCoords.x) then
                buyerCoords = vector3(buyerCoords.x + 0.0, buyerCoords.y + 0.0, (tonumber(buyerCoords.z) or 0.0) + 0.0)
            else
                buyerCoords = nil
            end

            self.zone = buyerCoords and createDeliveryZone(self, buyerCoords)

            return self
        end
    end
end

if not IS_SERVER then
    local editorPreviews = {}

    local function showEditorPreview(nodeId, spawn)
        local token <const> = {}

        editorPreviews[nodeId] = token

        m:Thread(function()
            local entity <const> = spawn()

            if editorPreviews[nodeId] ~= token then
                DeleteEntity(entity)

                return
            end

            SetEntityCollision(entity, false, false)
            FreezeEntityPosition(entity, true)
            SetEntityAlpha(entity, 200, false)

            editorPreviews[nodeId] = entity
        end)
    end

    local function hideEditorPreview(nodeId)
        local entity <const> = editorPreviews[nodeId]

        editorPreviews[nodeId] = nil

        if math.type(entity) == 'integer' and DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end

    function StealVehicleMission.OnEditorSelected(nodeId, fieldValues)
        local coords <const>, model <const> = fieldValues.coords, fieldValues.vehicleModel

        if not coords or not tonumber(coords.x) or type(model) ~= 'string' or not IsModelInCdimage(joaat(model)) then
            return
        end

        showEditorPreview(nodeId, function()
            local vehicle <const> = GAME.SpawnVehicle(model, vector3(coords.x, coords.y, coords.z), (coords.w or 0) + 0.0, false, true)

            SetVehicleOnGroundProperly(vehicle)
            SetVehicleDoorsLocked(vehicle, rageE.VehicleLockState.LOCKED)

            return vehicle
        end)
    end

    StealVehicleMission.OnEditorDeselected = hideEditorPreview
end
