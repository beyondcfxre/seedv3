local m = Modules.Get('illegal-doctors-gta5')

if not m then
    return
end

local ERR = m.ERRORS

local CURRENCY <const> = 'black_cash'
local DOCTOR_DISTANCE <const> = 6.0
local BODY_DISTANCE <const> = 7.0
local REVIVE_SOURCE_ILLEGAL_DOCTOR <const> = 3
local MEDIC_LIFETIME <const> = 90 * 1000

local busy = {}
local medics = {}

local function vec3Of(c)
    if not c then
        return nil
    end

    local x, y, z = c.x or c[1], c.y or c[2], c.z or c[3]
    if not x or not y or not z then
        return nil
    end

    return vector3(x + 0.0, y + 0.0, z + 0.0)
end

local function getDoctor(doctorId)
    local editor = Modules.Get('world-editor')
    local node = editor and doctorId and editor.GetNode(doctorId)

    if not node or node.nodeType ~= 'illegal-doctors' or node.nodeDisabled then
        return nil
    end

    local npc = node.npc
    if rawtype(npc) ~= 'table' and npc then
        npc = editor.GetNode(npc)
    end

    node.npcCoords = vec3Of(npc and (npc.coords or (npc.values and npc.values.coords)))
    return node
end

local function playerCoords(playerId)
    local ped = GetPlayerPed(playerId)
    if not ped or ped == 0 then
        return nil
    end

    return GetEntityCoords(ped)
end

local function near(playerId, coords, distance)
    local pc = playerCoords(playerId)
    return pc ~= nil and coords ~= nil and #(pc - coords) <= distance
end

local function pay(player, price)
    price = math.floor(tonumber(price) or 0)
    if price <= 0 then
        return true
    end

    if not player:HasEnoughCurrency(CURRENCY, price) then
        return false
    end

    return player:RemoveCurrency(CURRENCY, price, 'illegal_doctor') ~= false
end

m:OnNetCb('heal', function(playerId, reply, doctorId)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return reply(ERR.UNAVAILABLE)
    end

    local doctor = getDoctor(doctorId)
    if not doctor or (doctor.npcCoords and not near(playerId, doctor.npcCoords, DOCTOR_DISTANCE)) then
        return reply(ERR.UNAVAILABLE)
    end

    local ped = GetPlayerPed(playerId)
    local ok, health, maxHealth = pcall(function()
        return GetEntityHealth(ped), GetEntityMaxHealth(ped)
    end)

    if ok and health and maxHealth and maxHealth > 0 and health >= maxHealth then
        return reply(ERR.ALREADY_FULL_HEALTH)
    end

    if not pay(player, doctor.healPrice or 3000) then
        return reply(ERR.NOT_ENOUGH_DIRTY_MONEY)
    end

    local statuses = Modules.Get('statuses-gta5')
    if statuses then
        statuses:EmitClient('healHealth', playerId, nil)
    end

    reply(nil)
end)

local function deleteMedic(patientId)
    local medic = medics[patientId]
    medics[patientId] = nil

    if not medic then
        return
    end

    busy[medic.doctorId] = nil

    if medic.entity and DoesEntityExist(medic.entity) then
        DeleteEntity(medic.entity)
    end
end

m:OnNetCb('revive', function(playerId, reply, doctorId, bodyServerId)
    local player = SEED.GetPlayer(playerId)
    if not player or not player:GetCharacter() then
        return reply(ERR.UNAVAILABLE)
    end

    local doctor = getDoctor(doctorId)
    if not doctor or busy[doctor.nodeId or doctorId] then
        return reply(ERR.UNAVAILABLE)
    end

    if doctor.npcCoords and not near(playerId, doctor.npcCoords, DOCTOR_DISTANCE) then
        return reply(ERR.UNAVAILABLE)
    end

    bodyServerId = tonumber(bodyServerId)
    local patient = bodyServerId and SEED.GetPlayer(bodyServerId)
    if not patient or bodyServerId == playerId then
        return reply(ERR.NO_BODY_NEARBY)
    end

    local bodyCoords = playerCoords(bodyServerId)
    local reference = doctor.npcCoords or playerCoords(playerId)
    if not bodyCoords or not reference or #(bodyCoords - reference) > BODY_DISTANCE then
        return reply(ERR.NO_BODY_NEARBY)
    end

    local bodyPed = GetPlayerPed(bodyServerId)
    if GetEntityAttachedTo(bodyPed) ~= 0 then
        return reply(ERR.BODY_CARRIED)
    end

    if not pay(player, doctor.revivePrice or 25000) then
        return reply(ERR.NOT_ENOUGH_DIRTY_MONEY)
    end

    local key = doctor.nodeId or doctorId
    busy[key] = true
    reply(nil)

    local spawn = vec3Of(doctor.spawnCoords) or (bodyCoords + vector3(1.5, 1.5, 0.0))
    local model = doctor.medicModel or 'S_M_M_Doctor_01'
    local hash = rawtype(model) == 'number' and model or joaat(model)

    local medic = CreatePed(4, hash, spawn.x, spawn.y, spawn.z, 0.0, true, true)
    local timeout = GetGameTimer() + 5000
    while (not medic or medic == 0 or not DoesEntityExist(medic)) and GetGameTimer() < timeout do
        Wait(50)
    end

    pcall(SetEntityRoutingBucket, medic, GetPlayerRoutingBucket(bodyServerId))

    local jobsbuilder = Modules.Get('jobsbuilder')
    if jobsbuilder then
        jobsbuilder:EmitClient('ambulance:revive', bodyServerId, REVIVE_SOURCE_ILLEGAL_DOCTOR, 0, nil)
    end

    if not medic or medic == 0 or not DoesEntityExist(medic) then
        busy[key] = nil
        return
    end

    medics[bodyServerId] = { entity = medic, doctorId = key }

    Entity(medic).state:set('illegalDoctorCpr', {
        patientServerId = bodyServerId,
        cprPumpDuration = tonumber(doctor.cprPumpDuration) or 8000,
    }, true)

    patient:Notify(i18n('illegal_doctor_npc'))

    SEED.SetTimeout(MEDIC_LIFETIME, function()
        if medics[bodyServerId] and medics[bodyServerId].entity == medic then
            deleteMedic(bodyServerId)
        end
    end)
end)

m:OnNet('cprDone', function(playerId)
    local medic = medics[playerId]
    if not medic then
        return
    end

    SEED.SetTimeout(8000, function()
        if medics[playerId] == medic then
            deleteMedic(playerId)
        end
    end)
end)

SEED.On('player:dropped', function(player)
    deleteMedic(player.source)
end)
