--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('driving-school-gta5')
local CFG = m:CFG()

local SCHOOL_REACH <const> = 60.0
local SPAWN_TIMEOUT_MS <const> = 5000
local SESSION_MAX_SECONDS <const> = 20 * 60
local CLEANUP_DELAY_MS <const> = 45000

local sessions = {}

local function storeRecords(nodeType)
    local editor = Modules.Get('world-editor')
    local list = {}

    for id, record in pairs(editor and editor.Store and editor.Store.nodes or {}) do
        if record.nodeType == nodeType and not record.disabled and type(record.values) == 'table' then
            list[tostring(record.id or id)] = record.values
        end
    end

    return list
end

local function vec4(v)
    if type(v) ~= 'table' and type(v) ~= 'vector4' and type(v) ~= 'vector3' then
        return nil
    end

    return vector4(v.x + 0.0, v.y + 0.0, v.z + 0.0, (v.w or 0.0) + 0.0)
end

local function schoolLicense(player, licenseType)
    local at = player:GetCoords()
    local licenses = storeRecords('driving-school-licenses')

    if not at then
        return nil
    end

    for _, school in pairs(storeRecords('driving-schools')) do
        local spawn = vec4(school.vehicleSpawn)

        if spawn and #(at - spawn.xyz) <= SCHOOL_REACH then
            for _, ref in ipairs(type(school.licenses) == 'table' and school.licenses or {}) do
                local license = type(ref) == 'table' and (ref.licenseType and ref or licenses[tostring(ref.id or ref.nodeId)]) or licenses[tostring(ref)]

                if license and license.licenseType == licenseType then
                    return school, license
                end
            end
        end
    end

    return nil
end

local function licensesOf(character)
    character.extra = character.extra or {}
    character.extra.licenses = character.extra.licenses or {}
    return character.extra.licenses
end

function m.HasDrivingLicense(character, licenseType)
    local driving = character and character.extra and character.extra.licenses and character.extra.licenses.driving

    if not driving then
        return false
    end

    return licenseType == nil or (driving.types or {})[licenseType] == true
end

local function waitFor(entity)
    local timeout = GetGameTimer() + SPAWN_TIMEOUT_MS

    while not DoesEntityExist(entity) and GetGameTimer() < timeout do
        Wait(0)
    end

    return DoesEntityExist(entity)
end

local function deleteEntity(entity)
    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function endSession(playerId, leave)
    local session = sessions[playerId]

    if not session then
        return
    end

    sessions[playerId] = nil

    if leave and session.instructor and DoesEntityExist(session.instructor) then
        Entity(session.instructor).state:set('leave', true, true)

        SetTimeout(CLEANUP_DELAY_MS, function()
            deleteEntity(session.instructor)
            deleteEntity(session.vehicle)
        end)

        return
    end

    deleteEntity(session.instructor)
    deleteEntity(session.vehicle)
end

m:OnNetCb('payDrivingTest', function(playerId, reply, paymentMethod, licenseType)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or type(licenseType) ~= 'string' then
        return reply('generic_error')
    end

    if sessions[playerId] then
        return reply('generic_error')
    end

    local school, license = schoolLicense(player, licenseType)
    local vehicleSpawn = school and vec4(school.vehicleSpawn)

    if not license or not vehicleSpawn or not license.vehicleModel then
        return reply('generic_error')
    end

    if m.HasDrivingLicense(character, licenseType) then
        player:Notify('Vous avez déjà ce permis.')
        return reply(nil)
    end

    local eco = Modules.Get('economy')
    local price = math.floor((eco and eco.SA and eco.SA(tonumber(license.price) or 0, eco.AT.LIFE_COSTS) or tonumber(license.price) or 0) + 0.5)
    local payment = Modules.Get('payment-gateway-gta5')

    sessions[playerId] = { licenseType = licenseType, label = license.label or licenseType, failed = false, startedAt = os.time(), spawn = vehicleSpawn.xyz }

    if price > 0 and not (payment and payment.Charge(player, price, tonumber(paymentMethod) or 1, { reason = 'driving_test' })) then
        sessions[playerId] = nil
        return reply('not_enough_money_for_operation')
    end

    local vehicle = CreateVehicle(GetHashKey(license.vehicleModel), vehicleSpawn.x, vehicleSpawn.y, vehicleSpawn.z, vehicleSpawn.w, true, true)

    if not waitFor(vehicle) then
        sessions[playerId] = nil

        if price > 0 then
            player:AddCurrency('cash', price, 'driving_test_refund')
        end

        return reply('generic_error')
    end

    sessions[playerId].vehicle = vehicle

    SetVehicleNumberPlateText(vehicle, 'AUTOECOL')

    local tempKeys = {}

    if character.id then
        tempKeys[tostring(character.id)] = true
    end

    if character.identifier then
        tempKeys[tostring(character.identifier)] = true
    end

    Entity(vehicle).state:set('tempKeys', tempKeys, true)
    Entity(vehicle).state:set('drivingSchool', playerId, true)

    local instructorSpawn = vec4(school.instructorSpawn) or vehicleSpawn
    local instructor = CreatePed(4, GetHashKey(license.instructorModel or 'a_m_y_business_01'), instructorSpawn.x, instructorSpawn.y, instructorSpawn.z, instructorSpawn.w, true, true)

    if waitFor(instructor) then
        sessions[playerId].instructor = instructor
        SetPedIntoVehicle(instructor, vehicle, 0)
    end

    m:EmitClient('startDrivingSession', playerId, licenseType, NetworkGetNetworkIdFromEntity(vehicle), instructor and DoesEntityExist(instructor) and NetworkGetNetworkIdFromEntity(instructor) or 0)

    reply(nil)
end)

m:OnNet('setTestAsFailed', function(playerId)
    local session = sessions[playerId]

    if session and not session.failed then
        session.failed = true

        local player = SEED.GetPlayer(playerId)

        if player then
            player:Notify(('Trop d\'erreurs : vous avez échoué à l\'examen (%d fautes max). Ramenez le véhicule à l\'auto-école.'):format(CFG.MaxErrors or 6))
        end
    end
end)

m:OnNet('testDone', function(playerId)
    local session = sessions[playerId]
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not session or not character then
        return
    end

    if os.time() - session.startedAt < 20 then
        session.failed = true
    end

    if not session.failed then
        local ped = GetPlayerPed(playerId)

        if ped == 0 or not session.vehicle or not DoesEntityExist(session.vehicle)
            or not (#(GetEntityCoords(ped) - session.spawn) <= SCHOOL_REACH)
            or not (#(GetEntityCoords(session.vehicle) - session.spawn) <= SCHOOL_REACH) then
            return
        end
    end

    if session.failed then
        player:Notify(('Examen du permis %s échoué. Vous pourrez le repasser.'):format(session.label))
    else
        local licenses = licensesOf(character)
        local driving = licenses.driving or {}

        driving.firstName = character.firstName or driving.firstName
        driving.lastName = character.lastName or driving.lastName
        driving.issuedAt = os.time()
        driving.types = driving.types or {}
        driving.types[session.licenseType] = true
        licenses.driving = driving

        SEED.SaveCharacter(character)
        player:Notify(('Félicitations ! Vous avez obtenu le permis %s.'):format(session.label))
    end

    endSession(playerId, true)
end)

m:OnNet('cancelDrivingTest', function(playerId)
    endSession(playerId, false)
end)

m:OnNet('deleteInstructor', function(playerId)
    local session = sessions[playerId]

    if session and session.instructor then
        deleteEntity(session.instructor)
        session.instructor = nil
    end
end)

AddEventHandler('playerDropped', function()
    endSession(source, false)
end)

m:OnStart(function()
    m:Thread(function()
        while true do
            Wait(30000)

            local now = os.time()

            for playerId, session in pairs(sessions) do
                if now - session.startedAt > SESSION_MAX_SECONDS then
                    endSession(playerId, false)
                end
            end
        end
    end)
end)

m:OnStop(function()
    for playerId in pairs(sessions) do
        endSession(playerId, false)
    end
end)
