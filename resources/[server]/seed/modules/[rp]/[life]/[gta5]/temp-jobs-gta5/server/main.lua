--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local DUTY_REACH <const> = 6.0
local PUT_VEHICLE_REACH <const> = 6.0
local SPAWN_TIMEOUT_MS <const> = 5000
local RECRUITMENTS <const> = 'society_recruitments'

local duty = {}
local vehicles = {}
local jobsById = {}
local dutyHooks = {}

local function indexJobs()
    m.NormalizeLegacySettings()
    table.wipe(jobsById)

    for _, job in ipairs(CFG.Jobs or {}) do
        if job.id then
            jobsById[job.id] = job
        end
    end
end

function m.GetJobConfig(jobId)
    return jobsById[jobId]
end

function m.GetDuty(playerId)
    return duty[playerId]
end

function m.IsOnDuty(playerId, jobId)
    return duty[playerId] ~= nil and duty[playerId] == jobId
end

function m.OnDutyChange(fn)
    dutyHooks[#dutyHooks + 1] = fn
end

function m.PlayerCoords(playerId)
    local ped = GetPlayerPed(playerId)
    return ped ~= 0 and GetEntityCoords(ped) or vector3(0.0, 0.0, -1000.0)
end

function m.IsNear(playerId, coords, distance)
    if not coords then
        return false
    end

    return #(m.PlayerCoords(playerId) - vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)) <= (distance or 5.0)
end

function m.IsNearDutyPed(playerId, jobId, distance)
    local job = jobsById[jobId]
    return job ~= nil and m.IsNear(playerId, job.dutyPedCoords, distance or DUTY_REACH)
end

function m.Pay(player, amount, reason)
    local eco = Modules.Get('economy')

    if eco and eco.SA and eco.AT and eco.AT.LEGAL_EARNINGS then
        amount = eco.SA(amount, eco.AT.LEGAL_EARNINGS)
    end

    amount = math.floor(amount)

    if amount > 0 then
        player:AddCurrency('cash', amount, reason or 'temp_job')
    end

    return amount
end

local CARRY_KEY <const> = 'netAttachedEntity:15'
local CARRY_ID_BASE <const> = 0x5D000000

function m.SetCarryProp(playerId, prop)
    local state = Player(playerId).state

    if not prop then
        state:set(CARRY_KEY, nil, true)
        return
    end

    state:set(CARRY_KEY, SEED.PackNetAttachedEntity({
        id = CARRY_ID_BASE + playerId,
        type = 3,
        group = prop.group or joaat('temp_job_carry'),
        model = prop.model,
        state = 0,
        attach = {
            boneTag = prop.boneTag or 28422,
            offset = prop.offset or vector3(0.0, 0.0, 0.0),
            rotation = prop.rotation or vector3(0.0, 0.0, 0.0),
            rotOrder = 2,
            detachWhenDead = true,
        },
    }), true)
end

function m.GetDutyVehicle(playerId)
    local entity = vehicles[playerId]
    return entity and DoesEntityExist(entity) and entity or nil
end

local function deleteVehicle(playerId)
    local entity = vehicles[playerId]
    vehicles[playerId] = nil

    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function runHooks(playerId, jobId, started)
    for _, fn in ipairs(dutyHooks) do
        local ok, err = pcall(fn, playerId, jobId, started)

        if not ok then
            IO.Warn(('[temp-jobs] duty hook: %s'):format(err))
        end
    end
end

local function stopDuty(playerId, notify)
    local jobId = duty[playerId]

    if not jobId then
        return
    end

    duty[playerId] = nil
    deleteVehicle(playerId)

    if GetPlayerName(playerId) then
        m.SetCarryProp(playerId, nil)
    end

    runHooks(playerId, jobId, false)

    if notify then
        m:EmitClient('dutyStopped', playerId)
    end
end

m:OnNet('toggleDuty', function(playerId, jobId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacterId() or not jobsById[jobId] then
        return
    end

    if not m.IsNearDutyPed(playerId, jobId) then
        return player:Notify(i18n('too_far'))
    end

    if duty[playerId] == jobId then
        stopDuty(playerId, true)
        return
    end

    if duty[playerId] then
        stopDuty(playerId, true)
    end

    duty[playerId] = jobId
    m:EmitClient('dutyStarted', playerId, jobId)
    runHooks(playerId, jobId, true)
end)

local function plateFor(job)
    local prefix = tostring(job.vehiclePlatePrefix or 'TEMP'):upper():sub(1, 4)
    return (prefix .. ('%04d'):format(math.random(0, 9999))):sub(1, 8)
end

m:OnNet('takeVehicleOut', function(playerId, jobId)
    local player = SEED.GetPlayer(playerId)
    local job = jobsById[jobId]
    local character = player and player:GetCharacter()

    if not character or not job or not job.vehicleModel or job.vehicleModel == '' or duty[playerId] ~= jobId then
        return
    end

    if not m.IsNearDutyPed(playerId, jobId, 15.0) then
        return player:Notify(i18n('too_far'))
    end

    deleteVehicle(playerId)

    local out = job.vehicleOutCoords
    local hash = m.ModelHash(job.vehicleModel)
    local entity = CreateVehicle(hash, out.x + 0.0, out.y + 0.0, out.z + 0.0, (out.w or 0.0) + 0.0, true, true)
    local timeout = GetGameTimer() + SPAWN_TIMEOUT_MS

    while not DoesEntityExist(entity) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not DoesEntityExist(entity) then
        return player:Notify(i18n('generic_error'))
    end

    if duty[playerId] ~= jobId or vehicles[playerId] then
        DeleteEntity(entity)
        return
    end

    SetVehicleNumberPlateText(entity, plateFor(job))

    local keys = {}

    if character.id then
        keys[tostring(character.id)] = true
    end

    if character.identifier then
        keys[tostring(character.identifier)] = true
    end

    local state = Entity(entity).state
    state:set('tempKeys', keys, true)
    state:set('locked', false, true)
    state:set('tempJobVehicle', jobId, true)

    if job.vehicleLivery and job.vehicleLivery ~= 0 then
        state:set('livery', job.vehicleLivery, true)
    end

    vehicles[playerId] = entity

    m:EmitClient('takeVehicleOut:result', playerId, NetworkGetNetworkIdFromEntity(entity))
end)

m:OnNet('putVehicle', function(playerId)
    local jobId = duty[playerId]
    local job = jobId and jobsById[jobId]
    local entity = vehicles[playerId]

    if not job or not entity or not DoesEntityExist(entity) then
        return
    end

    if GetVehiclePedIsIn(GetPlayerPed(playerId), false) ~= entity or not m.IsNear(playerId, job.vehiclePutCoords, PUT_VEHICLE_REACH) then
        return
    end

    deleteVehicle(playerId)
end)

local function societyMod()
    return Modules.Get('society')
end

local function phoneNumberOf(playerId)
    local phone = Modules.Get('phone-gta5')
    local ok, number = pcall(function()
        return phone and phone.GetEquippedNumber and phone.GetEquippedNumber(playerId)
    end)

    return ok and number or nil
end

local function jobSocieties()
    local list = {}
    local ok, societies = pcall(function()
        return SEED.GetSocietiesOfType and SEED.GetSocietiesOfType('job') or {}
    end)

    for _, society in pairs(ok and societies or {}) do
        list[#list + 1] = society
    end

    return list
end

local function isInterim(society)
    local jobsbuilder = Modules.Get('jobsbuilder')
    local settings = society.settings or {}

    return settings.isInterim == true and jobsbuilder ~= nil and jobsbuilder.IsInterimSchema
        and jobsbuilder.IsInterimSchema(society.extra and society.extra.SchemaName) or false
end

local function isMember(character, societyId)
    for _, entry in ipairs(character.societies or {}) do
        if entry.id == societyId or entry.societyId == societyId then
            return true
        end
    end

    return false
end

local function hasJob(character)
    local society = societyMod()

    for _, entry in ipairs(character.societies or {}) do
        local id = entry.id or entry.societyId
        local data = society and society.GetSociety and society.GetSociety(id)

        if (data and data.type == 'job') or entry.type == 'job' then
            return true
        end
    end

    return false
end

local function pendingCv(characterId, societyId)
    local found = DB.Find(RECRUITMENTS, { societyId = societyId, characterId = characterId, isCv = true }) or {}
    return next(found) ~= nil
end

m:OnNetCb('getJobsAndPhoneNumber', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character then
        return reply({}, nil)
    end

    local list = {}

    for _, society in ipairs(jobSocieties()) do
        if not society.dormant then
            list[#list + 1] = {
                id = society.id,
                name = society.name,
                settings = society.settings or {},
                awaitingRecruitment = pendingCv(character.id, society.id),
                interim = isInterim(society),
                member = isMember(character, society.id),
            }
        end
    end

    reply(list, phoneNumberOf(playerId), character.firstname, character.lastname)
end)

local function fieldLength(value)
    return type(value) == 'string' and #(value:gsub('^%s+', ''):gsub('%s+$', '')) or 0
end

m:OnNetCb('postCv', function(playerId, reply, societyId, firstName, lastName, phoneNumber, motivationLetter, subject)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local errors = m.CV_ERRORS
    local society = societyMod()
    local data = society and society.GetSociety and society.GetSociety(societyId)

    if not character or not data then
        return reply(errors.GENERIC)
    end

    local invalid = {}
    local limits = {
        { 'firstName', firstName, 2, 32 }, { 'lastName', lastName, 2, 32 }, { 'phoneNumber', phoneNumber, 1, 32 },
        { 'subject', subject, 3, 32 }, { 'motivationLetter', motivationLetter, 50, 1048 },
    }

    for _, limit in ipairs(limits) do
        local length = fieldLength(limit[2])

        if length < limit[3] or length > limit[4] then
            invalid[#invalid + 1] = limit[1]
        end
    end

    if #invalid > 0 then
        return reply(errors.INVALID_FIELDS, invalid)
    end

    local equipped = phoneNumberOf(playerId)

    if not equipped then
        return reply(errors.NO_PHONE)
    end

    local digits = function(s)
        return tostring(s or ''):gsub('%D', '')
    end

    if digits(phoneNumber) ~= digits(equipped) then
        return reply(errors.PHONE_MISMATCH)
    end

    if not (data.settings and data.settings.isRecruiting) then
        return reply(errors.NOT_RECRUITING)
    end

    if pendingCv(character.id, societyId) then
        return reply(errors.ALREADY_APPLIED)
    end

    local id = DB.GenerateId()

    DB.Set(RECRUITMENTS, id, {
        id = id,
        isCv = true,
        societyId = societyId,
        characterId = character.id,
        fullname = ('%s %s'):format(firstName, lastName),
        firstname = firstName,
        lastname = lastName,
        phoneNumber = tostring(equipped),
        subject = subject,
        resume = motivationLetter,
        createdAt = os.time(),
        createAt = os.time() * 1000,
    })

    local online = society.GetOnlineMembers and society.GetOnlineMembers(societyId) or {}

    for _, member in ipairs(online) do
        local memberPlayer = member.source and SEED.GetPlayer(member.source) or member

        if memberPlayer and memberPlayer.Notify then
            memberPlayer:Notify(('Nouvelle candidature pour %s.'):format(data.name or ''))
        end
    end

    reply(nil)
end)

m:OnNet('cancelCv', function(playerId, societyId)
    local player = SEED.GetPlayer(playerId)
    local charId = player and player:GetCharacterId()

    if not charId then
        return
    end

    for id in pairs(DB.Find(RECRUITMENTS, { societyId = societyId, characterId = charId, isCv = true }) or {}) do
        DB.Delete(RECRUITMENTS, id)
    end
end)

m:OnNetCb('joinInterim', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local errors = m.CV_ERRORS
    local society = societyMod()
    local data = society and society.GetSociety and society.GetSociety(societyId)

    if not character or not data or not society.AddMember then
        return reply(errors.GENERIC)
    end

    if not isInterim(data) then
        return reply(errors.NOT_INTERIM)
    end

    if isMember(character, societyId) then
        return reply(errors.ALREADY_MEMBER)
    end

    if hasJob(character) then
        return reply(errors.ALREADY_IN_JOB)
    end

    local added = society.AddMember(character, societyId)

    if not added then
        return reply(errors.GENERIC)
    end

    player:Notify(('~g~Vous avez rejoint %s en intérim.'):format(data.name or ''))
    reply(nil)
end)

m:On('settingsChanged', indexJobs)

m:OnStart(function()
    indexJobs()
end)

AddEventHandler('playerDropped', function()
    local playerId = source
    stopDuty(playerId, false)
end)

m:OnStop(function()
    for playerId in pairs(duty) do
        stopDuty(playerId, true)
    end
end)
