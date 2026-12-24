local m = Modules.Get('illegal-events-gta5')

if not m then
    return
end

local CFG <const> = m:CFG()

local FOLDER_LABEL <const> = 'Événements illégaux'
local FLAG_COLLECTION <const> = 'illegal_events'
local FLAG_ID <const> = 'defaultMissionsSeeded'
local BUYER_MODEL <const> = 'a_m_m_business_01'

local function xyz(v)
    return v and { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 } or nil
end

local function xyzw(v)
    return v and { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = (v.w or 0.0) + 0.0 } or nil
end

local function pedHash(name)
    return type(name) == 'string' and (GetHashKey(name) & 0xFFFFFFFF) or name
end

local function pedHashes(list)
    local out = {}

    for i, name in ipairs(list or {}) do
        out[i] = pedHash(name)
    end

    return out
end

local T <const> = m.AutoEventType

local VALUES <const> = {
    [T.THREATS] = function(mission)
        return {
            criminal = { models = pedHashes(mission.criminal.models), position = xyzw(mission.criminal.position) },
            victim = { models = pedHashes(mission.victim.models), position = xyzw(mission.victim.position) },
            participatingDistance = mission.participatingDistance,
            reward = mission.reward,
        }, ('Menaces - %s$'):format(mission.reward or 0)
    end,
    [T.GO_FAST] = function(mission)
        return {
            from = xyzw(mission.from),
            to = xyzw(mission.to),
            criminalNpcModel = pedHash(mission.criminalNpcModel),
            model = mission.model,
            participatingDistance = mission.participatingDistance,
            reward = mission.reward,
            giveBackDistance = mission.giveBackDistance,
        }, ('Go Fast - %s'):format(mission.model or '?')
    end,
    [T.KOTH] = function(mission)
        return {
            label = mission.label,
            center = xyz(mission.center),
            radius = mission.radius,
            participatingDistance = mission.participatingDistance,
            rewards = mission.rewards,
        }, ('KOTH - %s'):format(mission.label or '?')
    end,
    [T.PACKAGE] = function(mission, index)
        return {
            coords = xyzw(mission.coords),
            distanceToParticipateFromSpawnLocation = mission.distanceToParticipateFromSpawnLocation,
            itemsInVehicleInventory = mission.itemsInVehicleInventory,
        }, ('Colis - point %d'):format(index)
    end,
    [T.STEAL_VEHICLE] = function(mission)
        return {
            vehicleModel = mission.vehicleModel,
            coords = xyzw(mission.coords),
            searchRadius = mission.searchRadius,
        }, ('Vol de véhicule - %s'):format(mission.vehicleModel or '?')
    end,
}

local function ensureFolder(store)
    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    local record = {
        id = DB.GenerateId(),
        name = FOLDER_LABEL,
        parentId = nil,
        permissions = {},
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
    }

    store.SaveFolderRecord(record)
    return record.id
end

local function save(store, folderId, nodeType, label, values)
    local record = {
        id = DB.GenerateId(),
        nodeType = nodeType,
        folderId = folderId,
        label = label,
        disabled = false,
        version = 1,
        values = values,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
        lastActor = 'system',
    }

    store.SaveNode(record)
    return record
end

local function seed()
    local editor = Modules.Get('world-editor')
    local store = editor and editor.Store

    if not store or not store.ready or not DB or not DB.IsReady() then
        return false
    end

    if DB.Get(FLAG_COLLECTION, FLAG_ID) then
        return true
    end

    local folderId = nil
    local added, touched = 0, {}

    for _, eventCfg in ipairs(CFG.Events or {}) do
        local nodeType = m.MissionNodeTypes[eventCfg.type]
        local build = VALUES[eventCfg.type]

        if nodeType and build and #(store.GetNodesOfType(nodeType) or {}) == 0 then
            for index, mission in ipairs(eventCfg.extra and eventCfg.extra.missions or {}) do
                local ok, values, label = pcall(build, mission, index)

                if ok and values then
                    folderId = folderId or ensureFolder(store)
                    save(store, folderId, nodeType, label, values)
                    touched[nodeType] = true
                    added = added + 1
                end

                if eventCfg.type == T.STEAL_VEHICLE and mission.buyerCoords then
                    local dropType = m.StealVehicleDeliveryNodeTypes.DROP

                    if #(store.GetNodesOfType(dropType) or {}) == 0 then
                        folderId = folderId or ensureFolder(store)
                        save(store, folderId, dropType, 'Acheteur de véhicules volés', {
                            buyer = { model = pedHash(BUYER_MODEL), coords = xyzw(mission.buyerCoords), name = 'Acheteur' },
                        })
                        touched[dropType] = true
                        added = added + 1
                    end
                end
            end
        end
    end

    DB.Set(FLAG_COLLECTION, FLAG_ID, { id = FLAG_ID, at = os.time(), added = added })

    if added > 0 then
        for nodeType in pairs(touched) do
            if editor.Init and editor.Init.Invalidate then
                editor.Init.Invalidate(nodeType)
            end
        end

        IO.Info(('illegal-events-gta5: %d default mission(s) added to the world editor'):format(added))
    end

    return true
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000

    while GetGameTimer() < deadline do
        local ok, done = pcall(seed)

        if not ok then
            IO.Warn(('illegal-events-gta5: default missions not added: %s'):format(tostring(done)))
            return
        end

        if done then
            return
        end

        Wait(500)
    end
end)
