local m = Modules.Get('doors-gta5')

if not m then
    return
end

local NODE_TYPE <const> = 'doors-groups'
local REFRESH_MS <const> = 5000
local USE_DISTANCE <const> = 25.0

m.DoorStates = {}
local nextSyncId = 1
local keypadFails = {}

local function editor()
    return Modules.Get('world-editor')
end

local function keyOf(groupId, doorIdx)
    return ('%s:%d'):format(groupId, doorIdx)
end

function m.GetStoredDoor(groupId, doorIdx)
    local we = editor()
    local record = we and we.Store and type(groupId) == 'string' and we.Store.nodes[groupId]

    if not record or record.nodeType ~= NODE_TYPE or record.disabled then
        return nil
    end

    local doors = record.values and record.values.doors
    return record, type(doors) == 'table' and doors[tonumber(doorIdx) or -1] or nil
end

function m.GetDoorState(groupId, doorIdx)
    return m.DoorStates[keyOf(groupId, math.tointeger(tonumber(doorIdx)) or 0)]
end

local function publish(state)
    m.DoorsSync:Upsert(state.syncId, { groupId = state.groupId, doorIdx = state.doorIdx, locked = state.locked == true })
end

function m.SetDoorLocked(groupId, doorIdx, locked)
    local state = m.GetDoorState(groupId, doorIdx)

    if not state or state.broken then
        return false
    end

    state.locked = locked == true
    publish(state)

    return true
end

function m.RepublishGroup(groupId)
    SetTimeout(1500, function()
        for _, state in pairs(m.DoorStates) do
            if state.groupId == groupId then
                publish(state)
            end
        end
    end)
end

local groupVersions = {}

function m.RefreshDoorStates()
    local we = editor()
    local store = we and we.Store

    if not store or not store.nodes then
        return
    end

    local seen = {}

    for groupId, record in pairs(store.nodes) do
        if record.nodeType == NODE_TYPE and not record.disabled then
            local doors = record.values and record.values.doors or {}

            if groupVersions[groupId] ~= nil and groupVersions[groupId] ~= record.version then
                m.RepublishGroup(groupId)
            end

            groupVersions[groupId] = record.version

            for doorIdx = 1, #doors do
                local key = keyOf(groupId, doorIdx)
                seen[key] = true

                if not m.DoorStates[key] then
                    local state = {
                        syncId = nextSyncId,
                        groupId = groupId,
                        doorIdx = doorIdx,
                        locked = doors[doorIdx].defaultLocked == true,
                    }

                    nextSyncId = nextSyncId + 1
                    m.DoorStates[key] = state
                    publish(state)
                end
            end
        end
    end

    for key, state in pairs(m.DoorStates) do
        if not seen[key] then
            m.DoorStates[key] = nil
            m.DoorsSync:Remove(state.syncId)
        end
    end
end

function m.ResetDoorState(groupId, doorIdx)
    local state = m.GetDoorState(groupId, doorIdx)
    local _, door = m.GetStoredDoor(groupId, doorIdx)

    if state and door and not state.broken then
        state.locked = door.defaultLocked == true
        publish(state)
    end
end

function m.ForgetGroupStates(groupId)
    for key, state in pairs(m.DoorStates) do
        if state.groupId == groupId then
            m.DoorStates[key] = nil
            m.DoorsSync:Remove(state.syncId)
        end
    end

    m.RefreshDoorStates()
end

local function isStaff(player)
    return player:IsOwner() or player:HasPermission('access_admin_menu')
end

local function isInSociety(player, societyId)
    local character = player:GetCharacter()
    local societies = character and character.societies

    if type(societies) ~= 'table' then
        return false
    end

    for i = 1, #societies do
        local entry = societies[i]
        local id = type(entry) == 'table' and entry.id or entry

        if id == societyId then
            return true
        end
    end

    return false
end

function m.CanUseDoorsGroup(player, record)
    if isStaff(player) then
        return true
    end

    local societies = record.values and record.values.societies

    if type(societies) ~= 'table' or #societies == 0 then
        return true
    end

    for i = 1, #societies do
        if isInSociety(player, societies[i]) then
            return true
        end
    end

    return false
end

local function isNearDoor(player, door)
    local coords = door and door.object and door.object.coords
    local ped = GetPlayerPed(player.source)

    if not coords or ped == 0 then
        return false
    end

    return #(GetEntityCoords(ped) - vector3(coords.x, coords.y, coords.z)) < USE_DISTANCE
end

local function gestureOf(door)
    if door.type == m.DoorTypes.GARAGE_DOOR or door.type == m.DoorTypes.LARGE_SLIDING_DOOR then
        return 'remote'
    end

    return 'key'
end

m:OnNet('updateDoorState', function(playerId, groupId, doorIdx, locked, code)
    local player = SEED.GetPlayer(playerId)
    local record, door = m.GetStoredDoor(groupId, doorIdx)
    local state = m.GetDoorState(groupId, doorIdx)

    if not player or not record or not door or not state or state.broken or not isNearDoor(player, door) then
        return
    end

    if type(door.keypad) == 'string' and door.keypad ~= '' then
        local fails = keypadFails[playerId] or { count = 0, until_ = 0 }
        keypadFails[playerId] = fails

        if GetGameTimer() < fails.until_ then
            return
        end

        if tostring(code or '') ~= door.keypad then
            fails.count = fails.count + 1

            if fails.count >= 5 then
                fails.count = 0
                fails.until_ = GetGameTimer() + 30000
            end

            m:EmitClient('doorKeypadCodeInvalid', playerId, groupId, doorIdx)
            return
        end

        fails.count = 0
        m.SetDoorLocked(groupId, doorIdx, locked == true)
        m:EmitClient('doorKeypadCodeValid', playerId, groupId, doorIdx, locked == true)
        return
    end

    if not m.CanUseDoorsGroup(player, record) then
        player:Notify("Vous n'avez pas les clés de cette porte.")
        return
    end

    m.SetDoorLocked(groupId, doorIdx, locked == true)
    m:EmitClient('playDoorGesture', playerId, gestureOf(door))
end)

m:OnNet('autoLockDoor', function(playerId, groupId, doorIdx)
    local player = SEED.GetPlayer(playerId)
    local record, door = m.GetStoredDoor(groupId, doorIdx)
    local state = m.GetDoorState(groupId, doorIdx)

    if not player or not record or not door or not door.autoLock or not state or state.locked or state.broken then
        return
    end

    if isNearDoor(player, door) and (m.CanUseDoorsGroup(player, record) or (type(door.keypad) == 'string' and door.keypad ~= '')) then
        m.SetDoorLocked(groupId, doorIdx, true)
    end
end)

AddEventHandler('playerDropped', function()
    keypadFails[source] = nil
end)

m:OnStart(function()
    while not DB or not DB.IsReady() do
        Wait(250)
    end

    local deadline = GetGameTimer() + 60000

    while GetGameTimer() < deadline do
        local we = editor()

        if we and we.Store and we.Store.ready then
            break
        end

        Wait(500)
    end

    m:Thread(function()
        while true do
            local ok, err = pcall(m.RefreshDoorStates)

            if not ok then
                IO.Warn(('doors: refresh failed: %s'):format(tostring(err)))
            end

            Wait(REFRESH_MS)
        end
    end)

    IO.Info('doors: server ready')
end)
