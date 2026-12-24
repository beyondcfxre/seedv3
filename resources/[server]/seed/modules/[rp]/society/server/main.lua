--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('society')

if not m then
    return
end

local ERR = m.MANAGE_ERRORS or {
    UNKNOWN = 0,
    SOCIETY_NOT_FOUND = 1,
    MEMBER_NOT_FOUND = 2,
    GRADE_NOT_FOUND = 3,
    MISSING_PERMISSION = 4,
    ALREADY_MEMBER = 5,
    ALREADY_GRADE = 6,
    NOT_MEMBER = 7,
    INVALID_GRADE_NAME = 8,
    INVALID_GRADE_SALARY = 9,
    INVALID_GRADE_PERMISSIONS = 10,
    INVALID_GRADE_POSITION = 11,
    GRADES_LOCKED = 12,
    GRADE_NOT_DELETABLE = 13,
    GRADE_NOT_MOVABLE = 14,
    GRADE_PERMISSIONS_LOCKED = 15,
    INVALID_GRADE_SERVICEZONE = 16,
}

local SGP = E.SGPermissions
local SGFlags = E.SGFlags

local COLLECTION = 'societies'
local SERVICES_COLLECTION = 'society_services'
local RECRUITMENTS_COLLECTION = 'society_recruitments'

local RECRUITMENT_TIMEOUT <const> = 30 * 1000
local MAX_PREFIX_LENGTH <const> = 12
local MAX_GRADE_LABEL_LENGTH <const> = 32
local MAX_GRADE_SALARY <const> = 10000000
local MAX_SERVICE_ZONE_DISTANCE <const> = 500.0

local pendingRecruitments = {}

local societyCache = {}

local function now()
    return os.time()
end

local function log(society, actor, message, data)
    local logs = Modules.Get('logs')
    if not logs then
        return
    end

    local payload = data or {}
    payload.society = society and society.name or 'unknown'
    payload.actor = actor

    logs.Write('society.' .. message, '${actor} - ${society}', payload)
end

local function validSocietyTypes()
    return { 'job', 'crew', 'company' }
end

local function isValidType(societyType)
    for _, candidate in ipairs(validSocietyTypes()) do
        if candidate == societyType then
            return true
        end
    end

    return false
end

function m.GetSociety(societyId)
    if type(societyId) ~= 'string' then
        return nil
    end

    local cached = societyCache[societyId]
    if cached then
        return cached
    end

    local society = DB.Get(COLLECTION, societyId)
    if society then
        societyCache[societyId] = society
    end

    return society
end

function m.SaveSociety(society)
    if type(society) ~= 'table' or type(society.id) ~= 'string' then
        return
    end

    society.updatedAt = now()
    societyCache[society.id] = society
    DB.Set(COLLECTION, society.id, society)
end

function m.GetAllSocieties()
    return DB.All(COLLECTION)
end

local function newGrade(gradeLabel, permissions, flags, position)
    return {
        id = DB.GenerateId(),
        position = position or 0,
        label = gradeLabel,
        salary = 0,
        permissions = permissions or SGP.NONE or 0,
        permissionsGroups = {},
        flags = flags or (SGFlags.DEFAULT or 3),
    }
end

function m.CreateSociety(name, societyType, options)
    name = Utils.ValidateInputString(name, { minLength = 2, maxLength = 48 })
    if not name then
        return nil, 'invalid_name'
    end

    if not isValidType(societyType) then
        return nil, 'invalid_type'
    end

    options = options or {}

    local societyId = options.id or DB.GenerateId()

    if m.GetSociety(societyId) then
        return nil, 'already_exists'
    end

    local grades = options.grades

    if not grades then
        grades = {
            newGrade('Employé', SGP.DEFAULT, SGFlags.DEFAULT or 3, 0),
            newGrade('Patron', SGP.ALL, 0, 1),
        }
        grades[1].type = 'default'
        grades[2].type = 'boss'
    end

    table.sort(grades, function(a, b)
        return (a.position or 0) < (b.position or 0)
    end)

    local society = {
        id = societyId,
        name = name,
        type = societyType,
        grades = grades,
        treasury = options.treasury or 0,
        isOpened = false,
        settings = options.settings or {
            logoUrl = '',
            billPresets = {},
        },
        permissionsGroups = options.permissionsGroups or {},
        capacity = options.capacity or 0,
        schemaName = options.schemaName,
        extra = options.extra or {},
        createdAt = now(),
    }

    m.SaveSociety(society)
    SEED.Emit('society:created', society)

    return society
end

function m.DeleteSociety(societyId)
    local society = m.GetSociety(societyId)
    if not society then
        return false
    end

    for _, character in pairs(DB.All('characters')) do
        local changed = false

        for i = #(character.societies or {}), 1, -1 do
            if character.societies[i].id == societyId then
                table.remove(character.societies, i)
                changed = true
            end
        end

        if changed then
            SEED.SaveCharacter(character)
        end
    end

    societyCache[societyId] = nil
    DB.Delete(COLLECTION, societyId)

    SEED.Emit('society:deleted', societyId)
    return true
end

local function findGrade(society, gradeId)
    for index, grade in ipairs(society.grades or {}) do
        if grade.id == gradeId then
            return index, grade
        end
    end

    return -1, nil
end

local function gradeAtPosition(society, position)
    for _, grade in ipairs(society.grades or {}) do
        if grade.position == position then
            return grade
        end
    end

    return nil
end

function m.GetCharacterEntry(character, societyId)
    if not character or not character.societies then
        return nil
    end

    for _, entry in ipairs(character.societies) do
        if entry.id == societyId then
            return entry
        end
    end

    return nil
end

function m.GetMemberGrade(character, societyId)
    local society = m.GetSociety(societyId)
    local entry = m.GetCharacterEntry(character, societyId)

    if not society or not entry then
        return nil
    end

    return select(2, findGrade(society, entry.gradeId))
end

function m.HasGradePermission(character, societyId, permission)
    local grade = m.GetMemberGrade(character, societyId)

    if not grade then
        return false
    end

    return (grade.permissions or 0) & permission == permission
end

function m.Can(player, societyId, permission)
    if not player then
        return false
    end

    if player:IsOwner() or player:HasPermission('societies.manage') then
        return true
    end

    local character = player:GetCharacter()
    return character ~= nil and m.HasGradePermission(character, societyId, permission)
end

local function canGrant(player, societyId, permissions)
    if player:IsOwner() or player:HasPermission('societies.manage') then
        return true
    end

    local character = player:GetCharacter()
    local grade = character and m.GetMemberGrade(character, societyId)

    if not grade then
        return false
    end

    if grade.type == 'boss' then
        return true
    end

    return math.type(permissions) == 'integer' and (permissions & ~(grade.permissions or 0)) == 0
end

local function finiteNumber(value)
    value = tonumber(value)
    return value and value == value and value ~= math.huge and value ~= -math.huge and value or nil
end

local function normalizeGradeTypes(society)
    local grades = society.grades
    if type(grades) ~= 'table' or #grades == 0 then
        return false
    end

    local hasBoss, hasDefault = false, false
    for _, grade in ipairs(grades) do
        hasBoss = hasBoss or grade.type == 'boss'
        hasDefault = hasDefault or grade.type == 'default'
    end

    if hasBoss and hasDefault then
        return false
    end

    local lowest, highest, allPerms = nil, nil, nil
    for _, grade in ipairs(grades) do
        if not lowest or (grade.position or 0) < (lowest.position or 0) then
            lowest = grade
        end
        if not highest or (grade.position or 0) > (highest.position or 0) then
            highest = grade
        end
        if grade.permissions == SGP.ALL and (not allPerms or (grade.position or 0) > (allPerms.position or 0)) then
            allPerms = grade
        end
    end

    local changed = false
    local boss = allPerms or highest

    if not hasBoss and boss and not boss.type then
        boss.type = 'boss'
        changed = true
    end

    if not hasDefault and lowest and lowest ~= boss and not lowest.type then
        lowest.type = 'default'
        changed = true
    end

    return changed
end

function m.BuildMembership(society, gradeId, inService)
    if normalizeGradeTypes(society) and society.id then
        m.SaveSociety(society)
    end

    if society.schemaName then
        society.extra = type(society.extra) == 'table' and society.extra or {}
        society.extra.SchemaName = society.extra.SchemaName or society.schemaName
    end

    local membership = {
        id = society.id,
        name = society.name,
        type = society.type,
        gradeId = gradeId,
        inService = inService == true,
        isOpened = society.isOpened == true,
        settings = society.settings,
        grades = society.grades,
        permissionsGroups = society.permissionsGroups,
        capacity = society.capacity,
        extra = society.extra or {},
        isPolice = society.schemaName == 'police',
        level = society.level,
        xp = society.xp,
        createdAt = society.createdAt,
    }

    for i = 1, #m.MembershipDecorators do
        local ok, err = pcall(m.MembershipDecorators[i], society, membership)
        if not ok then
            IO.Warn(('society: membership decorator failed: %s'):format(tostring(err)))
        end
    end

    return membership
end

m.MembershipDecorators = m.MembershipDecorators or {}

function m.AddMembershipDecorator(fn)
    if type(fn) == 'function' then
        m.MembershipDecorators[#m.MembershipDecorators + 1] = fn
    end
end

function m.GetOnlineMembers(societyId)
    local members = {}

    for _, player in pairs(SEED.GetPlayers()) do
        local character = player:GetCharacter()

        if character and m.GetCharacterEntry(character, societyId) then
            members[#members + 1] = player
        end
    end

    return members
end

function m.GetMembers(societyId)
    local members = {}

    for _, character in pairs(DB.All('characters')) do
        local entry = m.GetCharacterEntry(character, societyId)

        if entry then
            members[#members + 1] = {
                characterId = character.id,
                firstname = character.firstname,
                lastname = character.lastname,
                fullName = ('%s %s'):format(character.firstname or '', character.lastname or ''),
                gradeId = entry.gradeId,
                inService = entry.inService == true,
                prefix = entry.prefix or '',
                phoneNumber = character.phoneNumber,
                weeklySalesAmount = 0,
            }
        end
    end

    table.sort(members, function(a, b)
        return a.fullName < b.fullName
    end)

    return members
end

local function broadcastGmData(societyId, target, data)
    for _, member in ipairs(m.GetOnlineMembers(societyId)) do
        SEED.EmitClient('gm:data', member.source, target, data)
    end
end

local function broadcastModuleEvent(societyId, eventName, ...)
    for _, member in ipairs(m.GetOnlineMembers(societyId)) do
        m:EmitClient(eventName, member.source, ...)
    end
end

function m.AddMember(character, societyId, gradeId)
    local society = m.GetSociety(societyId)
    if not society then
        return false, ERR.SOCIETY_NOT_FOUND
    end

    if m.GetCharacterEntry(character, societyId) then
        return false, ERR.ALREADY_MEMBER
    end

    if not gradeId then
        local lowest = nil

        for _, grade in ipairs(society.grades or {}) do
            if not lowest or grade.position < lowest.position then
                lowest = grade
            end
        end

        gradeId = lowest and lowest.id
    end

    local gradeIndex = gradeId and findGrade(society, gradeId) or -1
    if gradeIndex == -1 then
        return false, ERR.GRADE_NOT_FOUND
    end

    character.societies = character.societies or {}
    character.societies[#character.societies + 1] = m.BuildMembership(society, gradeId, false)

    SEED.SaveCharacter(character)

    local player = SEED.GetPlayerByCharacterId(character.id)
    if player then
        SEED.EmitClient('gm:data', player.source, 'society:added', character.societies[#character.societies])
    end

    for _, member in ipairs(m.GetOnlineMembers(societyId)) do
        m:EmitClient('cacheSocietyMember', member.source, societyId, character.id, character.firstname, character.lastname, gradeId)
    end

    SEED.Emit('society:memberAdded', society, character, gradeId)

    return true
end

function m.RemoveMember(character, societyId)
    local society = m.GetSociety(societyId)
    if not society then
        return false
    end

    local entry = m.GetCharacterEntry(character, societyId)
    if not entry then
        return false
    end

    for i = #(character.societies or {}), 1, -1 do
        if character.societies[i].id == societyId then
            table.remove(character.societies, i)
            break
        end
    end

    SEED.SaveCharacter(character)

    local player = SEED.GetPlayerByCharacterId(character.id)
    if player then
        SEED.EmitClient('gm:data', player.source, 'society:removed', societyId)
    end

    for _, member in ipairs(m.GetOnlineMembers(societyId)) do
        m:EmitClient('memberRemoved', member.source, societyId, character.id)
    end

    SEED.Emit('society:memberRemoved', society, character)

    return true
end

function m.SetMemberGrade(character, societyId, gradeId)
    local society = m.GetSociety(societyId)
    if not society then
        return false
    end

    if findGrade(society, gradeId) == -1 then
        return false
    end

    local entry = m.GetCharacterEntry(character, societyId)
    if not entry then
        return false
    end

    entry.gradeId = gradeId
    SEED.SaveCharacter(character)

    broadcastGmData(societyId, 'society:member:gradeUpdated', {
        societyId = societyId,
        characterId = character.id,
        gradeId = gradeId,
    })

    SEED.Emit('society:memberGradeChanged', society, character, gradeId)
    return true
end

function m.AddTreasury(societyId, amount, reason)
    local society = m.GetSociety(societyId)
    if not society or not finiteNumber(amount) then
        return nil
    end

    society.treasury = math.max(0, math.floor((society.treasury or 0) + (amount or 0)))
    m.SaveSociety(society)

    broadcastGmData(societyId, 'society:treasuryUpdated', society.treasury)
    SEED.Emit('society:treasuryUpdated', society, society.treasury, reason)

    return society.treasury
end

function m.RemoveTreasury(societyId, amount, reason)
    local society = m.GetSociety(societyId)
    if not society then
        return false
    end

    if not finiteNumber(amount) then
        return false
    end

    amount = math.max(0, math.floor(amount))

    if (society.treasury or 0) < amount then
        return false
    end

    society.treasury = society.treasury - amount
    m.SaveSociety(society)

    broadcastGmData(societyId, 'society:treasuryUpdated', society.treasury)
    SEED.Emit('society:treasuryUpdated', society, society.treasury, reason)

    return true
end

function m.GetTreasury(societyId)
    local society = m.GetSociety(societyId)
    return society and society.treasury or nil
end

local function getServices(societyId)
    local services = {}

    for id, service in pairs(DB.Find(SERVICES_COLLECTION, { societyId = societyId })) do
        service.id = service.id or id
        services[#services + 1] = service
    end

    table.sort(services, function(a, b)
        return (a.startTime or 0) > (b.startTime or 0)
    end)

    return services
end

local function getOpenService(societyId, characterId)
    for _, service in ipairs(getServices(societyId)) do
        if service.characterId == characterId and not service.endTime then
            return service
        end
    end

    return nil
end

m:OnNet('createAndAttachTablet', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if player then
        player:SetSession('societyTablet', true)
    end
end)

m:OnNet('destroyTablet', function(playerId)
    local player = SEED.GetPlayer(playerId)
    if player then
        player:ClearSession('societyTablet')
    end
end)

m:OnNetCb('getPickableSocieties', function(playerId, reply, restrictedType)
    local societies = {}

    for _, society in pairs(DB.All(COLLECTION)) do
        if not restrictedType or society.type == restrictedType then
            societies[#societies + 1] = {
                id = society.id,
                name = society.name,
                type = society.type,
            }
        end
    end

    table.sort(societies, function(a, b)
        return a.name < b.name
    end)

    reply(societies)
end)

m:OnNetCb('getSocietyBankAccountBalance', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or not m.GetCharacterEntry(character, societyId) then
        return reply(-1)
    end

    local society = m.GetSociety(societyId)
    reply(society and society.treasury or -1)
end)

m:OnNetCb('getSocietyMembers', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply({})
    end

    reply(m.GetMembers(societyId))
end)

m:OnNetCb('getSocietyMembersServicesTime', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply({})
    end

    local names = {}
    for _, member in ipairs(m.GetMembers(societyId)) do
        names[member.characterId] = member.fullName
    end

    local services = {}

    for _, service in ipairs(getServices(societyId)) do
        local duration = nil
        if service.startTime and service.endTime then
            duration = math.max(0, service.endTime - service.startTime)
        end

        services[#services + 1] = {
            id = service.id,
            characterId = service.characterId,
            fullName = names[service.characterId] or '',
            startTime = service.startTime,
            endTime = service.endTime,
            duration = duration,
        }
    end

    reply(services)
end)

m:OnNetCb('getSocietySalesPeriods', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(nil)
    end

    reply({})
end)

m:OnNetCb('getSocietyRecruitments', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply({})
    end

    local recruitments = {}

    for id, recruitment in pairs(DB.Find(RECRUITMENTS_COLLECTION, { societyId = societyId })) do
        recruitment.id = recruitment.id or id
        recruitments[#recruitments + 1] = recruitment
    end

    table.sort(recruitments, function(a, b)
        return (a.createdAt or 0) > (b.createdAt or 0)
    end)

    reply(recruitments)
end)

m:OnNetCb('deleteRecruitment', function(playerId, reply, societyId, recruitmentId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local recruitment = DB.Get(RECRUITMENTS_COLLECTION, recruitmentId)
    if not recruitment or recruitment.societyId ~= societyId then
        return reply(ERR.SOCIETY_NOT_FOUND)
    end

    DB.Delete(RECRUITMENTS_COLLECTION, recruitmentId)
    reply(nil)
end)

m:OnNetCb('tryToRecruitPlayer', function(playerId, reply, targetServerId, societyId)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetServerId) or 0)

    if not player or not target then
        return reply(false, 'no_players_nearby')
    end

    local character = player:GetCharacter()
    local targetCharacter = target:GetCharacter()

    if not character or not targetCharacter then
        return reply(false, 'generic_error')
    end

    if not m.GetSociety(societyId) or target == player then
        return reply(false, 'generic_error')
    end

    if not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(false, 'society_error_missing_permission')
    end

    if m.GetCharacterEntry(targetCharacter, societyId) then
        return reply(false, 'society_error_already_member')
    end

    if #(player:GetCoords() - target:GetCoords()) > 3.0 then
        return reply(false, 'no_players_nearby')
    end

    pendingRecruitments[target.source] = {
        societyId = societyId,
        inviterCharacterId = character.id,
        expiresAt = GetGameTimer() + RECRUITMENT_TIMEOUT,
    }

    m:EmitClient('askForRecruitment', target.source, m.GetSociety(societyId).name)
    reply(true)
end)

m:OnNet('acceptRecruitment', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character then
        return
    end

    local pending = pendingRecruitments[playerId]
    if not pending or pending.expiresAt < GetGameTimer() then
        pendingRecruitments[playerId] = nil
        return
    end

    pendingRecruitments[playerId] = nil

    local society = m.GetSociety(pending.societyId)
    if not society then
        return
    end

    local added, err = m.AddMember(character, pending.societyId)
    if not added then
        if err then
            player:Notify(m.Errors and m.Errors[err] or 'generic_error')
        end
        return
    end

    local inviter = SEED.GetPlayerByCharacterId(pending.inviterCharacterId)
    if inviter then
        inviter:Notify(('~g~%s a rejoint la société.'):format(character.firstname or ''))
    end

    player:Notify(('~g~Vous avez rejoint %s.'):format(society.name))

    local recruitment = {
        id = DB.GenerateId(),
        societyId = society.id,
        characterId = character.id,
        firstname = character.firstname,
        lastname = character.lastname,
        phoneNumber = character.phoneNumber,
        createdAt = now(),
    }

    DB.Set(RECRUITMENTS_COLLECTION, recruitment.id, recruitment)
end)

m:OnNet('denyRecruitment', function(playerId)
    pendingRecruitments[playerId] = nil
end)

m:OnNetCb('fireMember', function(playerId, reply, societyId, characterId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local character = SEED.GetCharacter(characterId)
    if not character then
        return reply(ERR.MEMBER_NOT_FOUND)
    end

    local targetGrade = m.GetMemberGrade(character, societyId)

    if targetGrade and not canGrant(player, societyId, targetGrade.permissions or 0) then
        return reply(ERR.MISSING_PERMISSION)
    end

    if not m.RemoveMember(character, societyId) then
        return reply(ERR.NOT_MEMBER)
    end

    log(m.GetSociety(societyId), player, 'memberFired', { target = characterId })
    reply(nil, 'society_member_fired')
end)

m:OnNetCb('changeMemberGrade', function(playerId, reply, societyId, characterId, gradeId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local character = SEED.GetCharacter(characterId)
    if not character then
        return reply(ERR.MEMBER_NOT_FOUND)
    end

    local society = m.GetSociety(societyId)
    local _, newGrade = findGrade(society or {}, gradeId)
    local currentGrade = m.GetMemberGrade(character, societyId)

    if newGrade and not canGrant(player, societyId, newGrade.permissions or 0) or currentGrade and not canGrant(player, societyId, currentGrade.permissions or 0) then
        return reply(ERR.MISSING_PERMISSION)
    end

    if not m.SetMemberGrade(character, societyId, gradeId) then
        return reply(ERR.GRADE_NOT_FOUND)
    end

    log(m.GetSociety(societyId), player, 'memberGradeChanged', { target = characterId, gradeId = gradeId })
    reply(nil, 'grade_successfully_edited')
end)

m:OnNetCb('setMemberPrefix', function(playerId, reply, societyId, characterId, prefix)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local character = SEED.GetCharacter(characterId)
    if not character then
        return reply(ERR.MEMBER_NOT_FOUND)
    end

    local entry = m.GetCharacterEntry(character, societyId)
    if not entry then
        return reply(ERR.NOT_MEMBER)
    end

    prefix = type(prefix) == 'string' and prefix:gsub('%s+', ' '):sub(1, MAX_PREFIX_LENGTH) or ''
    entry.prefix = prefix
    SEED.SaveCharacter(character)

    broadcastGmData(societyId, 'society:member:prefixUpdated', {
        societyId = societyId,
        characterId = characterId,
        prefix = prefix,
    })

    reply(nil, prefix)
end)

local function validateGradePayload(grade)
    if type(grade) ~= 'table' then
        return false, ERR.INVALID_GRADE_NAME
    end

    if type(grade.label) ~= 'string' or grade.label:len() < 1 or grade.label:len() > MAX_GRADE_LABEL_LENGTH then
        return false, ERR.INVALID_GRADE_NAME
    end

    if type(grade.salary) ~= 'number' or not (grade.salary >= 0 and grade.salary <= MAX_GRADE_SALARY) then
        return false, ERR.INVALID_GRADE_SALARY
    end

    if type(grade.permissions) ~= 'number' or not (grade.permissions >= 0 and grade.permissions < 2 ^ 53) then
        return false, ERR.INVALID_GRADE_PERMISSIONS
    end

    if grade.serviceZone and type(grade.serviceZone) == 'table' then
        if type(grade.serviceZone.distance) ~= 'number' or not (grade.serviceZone.distance >= 0 and grade.serviceZone.distance <= MAX_SERVICE_ZONE_DISTANCE) then
            return false, ERR.INVALID_GRADE_SERVICEZONE
        end
    end

    return true
end

m:OnNetCb('addGrade', function(playerId, reply, societyId, grade)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_GRADES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local society = m.GetSociety(societyId)
    if not society then
        return reply(ERR.SOCIETY_NOT_FOUND)
    end

    local valid, validationError = validateGradePayload(grade)
    if not valid then
        return reply(validationError)
    end

    if not canGrant(player, societyId, math.floor(grade.permissions)) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local position = math.floor(tonumber(grade.position) or 0)
    position = math.max(0, math.min(#society.grades + 1, position))

    for _, existing in ipairs(society.grades) do
        if existing.position >= position then
            existing.position = existing.position + 1
        end
    end

    local newGradeData = {
        id = DB.GenerateId(),
        position = position,
        label = Utils.ValidateInputString(grade.label, { maxLength = MAX_GRADE_LABEL_LENGTH }) or 'Grade',
        salary = math.floor(grade.salary),
        permissions = math.floor(grade.permissions),
        permissionsGroups = type(grade.permissionsGroups) == 'table' and grade.permissionsGroups or {},
        flags = type(grade.flags) == 'number' and grade.flags or (SGFlags.DEFAULT or 3),
        serviceZone = grade.serviceZone,
    }

    table.insert(society.grades, newGradeData)

    table.sort(society.grades, function(a, b)
        return a.position < b.position
    end)

    m.SaveSociety(society)

    broadcastGmData(societyId, 'society:grade:inserted', { societyId = societyId, grade = newGradeData })
    reply(nil)
end)

m:OnNetCb('editGrade', function(playerId, reply, societyId, gradeId, label, salary, permissions, permissionsGroups, serviceZone)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_GRADES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local society = m.GetSociety(societyId)
    if not society then
        return reply(ERR.SOCIETY_NOT_FOUND)
    end

    local _, grade = findGrade(society, gradeId)
    if not grade then
        return reply(ERR.GRADE_NOT_FOUND)
    end

    local payload = {
        label = label,
        salary = salary,
        permissions = permissions,
        permissionsGroups = permissionsGroups,
        serviceZone = serviceZone,
    }

    local valid, validationError = validateGradePayload(payload)
    if not valid then
        return reply(validationError)
    end

    if not canGrant(player, societyId, math.floor(permissions)) or not canGrant(player, societyId, grade.permissions or 0) then
        return reply(ERR.MISSING_PERMISSION)
    end

    grade.label = Utils.ValidateInputString(label, { maxLength = MAX_GRADE_LABEL_LENGTH }) or grade.label
    grade.salary = math.floor(salary)
    grade.permissions = math.floor(permissions)
    grade.permissionsGroups = type(permissionsGroups) == 'table' and permissionsGroups or {}

    if type(serviceZone) == 'table' and type(serviceZone.distance) == 'number' and serviceZone.distance > 0 and type(serviceZone.coords) == 'table' then
        grade.serviceZone = {
            coords = {
                x = tonumber(serviceZone.coords.x) or 0.0,
                y = tonumber(serviceZone.coords.y) or 0.0,
                z = tonumber(serviceZone.coords.z) or 0.0,
            },
            distance = serviceZone.distance,
        }
    else
        grade.serviceZone = nil
    end

    m.SaveSociety(society)

    broadcastGmData(societyId, 'society:grade:renamed', { societyId = societyId, gradeId = gradeId, label = grade.label })
    broadcastGmData(societyId, 'society:grade:salaryUpdated', { societyId = societyId, gradeId = gradeId, salary = grade.salary })
    broadcastGmData(societyId, 'society:grade:permissionsUpdated', { societyId = societyId, gradeId = gradeId, permissions = grade.permissions })
    broadcastGmData(societyId, 'society:grade:serviceZoneUpdated', { societyId = societyId, gradeId = gradeId, serviceZone = grade.serviceZone })

    reply(nil)
end)

m:OnNetCb('deleteGrade', function(playerId, reply, societyId, gradeId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_GRADES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local society = m.GetSociety(societyId)
    if not society then
        return reply(ERR.SOCIETY_NOT_FOUND)
    end

    local index, grade = findGrade(society, gradeId)
    if not grade then
        return reply(ERR.GRADE_NOT_FOUND)
    end

    if (grade.flags or 0) & SGFlags.DELETABLE == 0 then
        return reply(ERR.GRADE_NOT_DELETABLE)
    end

    table.remove(society.grades, index)

    local fallback = society.grades[1]
    if not fallback then
        return reply(ERR.GRADE_NOT_DELETABLE)
    end

    for _, character in pairs(DB.All('characters')) do
        local entry = m.GetCharacterEntry(character, societyId)

        if entry and entry.gradeId == gradeId then
            entry.gradeId = fallback.id
            SEED.SaveCharacter(character)

            local member = SEED.GetPlayerByCharacterId(character.id)
            if member then
                SEED.EmitClient('gm:data', member.source, 'society:member:gradeUpdated', {
                    societyId = societyId,
                    characterId = character.id,
                    gradeId = fallback.id,
                })
            end
        end
    end

    m.SaveSociety(society)
    broadcastGmData(societyId, 'society:grade:deleted', { societyId = societyId, gradeId = gradeId })

    reply(nil)
end)

m:OnNetCb('editGradePosition', function(playerId, reply, societyId, gradeId, position)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.MANAGE_GRADES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local society = m.GetSociety(societyId)
    if not society then
        return reply(ERR.SOCIETY_NOT_FOUND)
    end

    local _, grade = findGrade(society, gradeId)
    if not grade then
        return reply(ERR.GRADE_NOT_FOUND)
    end

    if (grade.flags or 0) & SGFlags.MOVABLE == 0 then
        return reply(ERR.GRADE_NOT_MOVABLE)
    end

    position = math.floor(tonumber(position) or grade.position)
    position = math.max(0, math.min(#society.grades - 1, position))

    if position == grade.position then
        return reply(nil)
    end

    grade.position = position

    table.sort(society.grades, function(a, b)
        if a.position == b.position then
            return a.id < b.id
        end
        return a.position < b.position
    end)

    for index, entry in ipairs(society.grades) do
        entry.position = index - 1
    end

    m.SaveSociety(society)

    local updates = {}
    for _, entry in ipairs(society.grades) do
        updates[#updates + 1] = { gradeId = entry.id, position = entry.position }
    end

    broadcastGmData(societyId, 'society:gradesPositionUpdated', { societyId = societyId, updates = updates })
    reply(nil)
end)

m:OnNetCb('addServiceTime', function(playerId, reply, societyId, characterId, startTime, endTime)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.RESET_SERVICES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local character = SEED.GetCharacter(characterId)
    if not character or not m.GetCharacterEntry(character, societyId) then
        return reply(ERR.MEMBER_NOT_FOUND)
    end

    local service = {
        id = DB.GenerateId(),
        societyId = societyId,
        characterId = characterId,
        startTime = finiteNumber(startTime),
        endTime = finiteNumber(endTime),
        createdAt = now(),
    }

    DB.Set(SERVICES_COLLECTION, service.id, service)
    broadcastModuleEvent(societyId, 'servicesTimesUpdated', societyId)

    reply(nil, service.id)
end)

m:OnNetCb('editServiceTime', function(playerId, reply, societyId, service)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.RESET_SERVICES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    if type(service) ~= 'table' or type(service.id) ~= 'string' then
        return reply(ERR.UNKNOWN)
    end

    local existing = DB.Get(SERVICES_COLLECTION, service.id)
    if not existing or existing.societyId ~= societyId then
        return reply(ERR.MEMBER_NOT_FOUND)
    end

    existing.startTime = finiteNumber(service.startTime)
    existing.endTime = finiteNumber(service.endTime)
    DB.Set(SERVICES_COLLECTION, existing.id, existing)
    broadcastModuleEvent(societyId, 'servicesTimesUpdated', societyId)

    reply(nil)
end)

m:OnNetCb('editServicesTimes', function(playerId, reply, societyId, services)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.RESET_SERVICES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    if type(services) ~= 'table' then
        return reply(ERR.UNKNOWN)
    end

    for _, service in ipairs(services) do
        local existing = type(service) == 'table' and type(service.id) == 'string' and DB.Get(SERVICES_COLLECTION, service.id)

        if existing and existing.societyId == societyId then
            existing.startTime = finiteNumber(service.startTime)
            existing.endTime = finiteNumber(service.endTime)
            DB.Set(SERVICES_COLLECTION, existing.id, existing)
        end
    end

    broadcastModuleEvent(societyId, 'servicesTimesUpdated', societyId)
    reply(nil)
end)

m:OnNetCb('deleteServiceTime', function(playerId, reply, societyId, serviceId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.RESET_SERVICES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local service = DB.Get(SERVICES_COLLECTION, serviceId)
    if not service or service.societyId ~= societyId then
        return reply(ERR.UNKNOWN)
    end

    DB.Delete(SERVICES_COLLECTION, serviceId)
    broadcastModuleEvent(societyId, 'servicesTimesUpdated', societyId)
    reply(nil)
end)

m:OnNetCb('resetSocietyServicesTimes', function(playerId, reply, societyId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.Can(player, societyId, SGP.RESET_SERVICES) then
        return reply(ERR.MISSING_PERMISSION)
    end

    for id in pairs(DB.Find(SERVICES_COLLECTION, { societyId = societyId })) do
        DB.Delete(SERVICES_COLLECTION, id)
    end

    broadcastModuleEvent(societyId, 'servicesTimesUpdated', societyId)
    reply(nil)
end)

m:OnNetCb('stopPlayerService', function(playerId, reply, societyId, characterId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not player or not character then
        return reply(ERR.UNKNOWN)
    end

    if character.id ~= characterId and not m.Can(player, societyId, SGP.MANAGE_MEMBERS) then
        return reply(ERR.MISSING_PERMISSION)
    end

    local targetCharacter = SEED.GetCharacter(characterId)
    local entry = targetCharacter and m.GetCharacterEntry(targetCharacter, societyId)

    if not targetCharacter or not entry then
        return reply(ERR.MEMBER_NOT_FOUND)
    end

    entry.inService = false
    SEED.SaveCharacter(targetCharacter)

    local service = getOpenService(societyId, characterId)
    if service then
        service.endTime = now()
        DB.Set(SERVICES_COLLECTION, service.id, service)
    end

    broadcastGmData(societyId, 'society:member:inServiceUpdated', {
        societyId = societyId,
        characterId = characterId,
        inService = false,
    })
    broadcastModuleEvent(societyId, 'servicesTimesUpdated', societyId)

    reply(nil)
end)

SEED.On('player:characterSelected', function(player, character)
    for _, entry in ipairs(character.societies or {}) do
        local society = m.GetSociety(entry.id)

        if society then
            entry.name = society.name
            entry.type = society.type
            entry.grades = society.grades
            entry.settings = society.settings
            entry.isOpened = society.isOpened == true
            entry.extra = society.extra or {}
            entry.permissionsGroups = society.permissionsGroups
        end
    end
end)

CreateThread(function()
    while true do
        Wait(5000)

        local timeNow = GetGameTimer()
        for playerId, pending in pairs(pendingRecruitments) do
            if pending.expiresAt < timeNow then
                pendingRecruitments[playerId] = nil
            end
        end
    end
end)

m.Server = m.Server or {}

m.Server.Get = m.GetSociety
m.Server.Save = m.SaveSociety
m.Server.Create = m.CreateSociety
m.Server.Delete = m.DeleteSociety
m.Server.GetMembers = m.GetMembers
m.Server.GetOnlineMembers = m.GetOnlineMembers
m.Server.AddMember = m.AddMember
m.Server.RemoveMember = m.RemoveMember
m.Server.SetMemberGrade = m.SetMemberGrade
m.Server.HasGradePermission = m.HasGradePermission
m.Server.Can = m.Can
m.Server.AddTreasury = m.AddTreasury
m.Server.RemoveTreasury = m.RemoveTreasury
m.Server.GetTreasury = m.GetTreasury
m.Server.GetCharacterEntry = m.GetCharacterEntry

local gradeMethods = {
    DbGetId = function(self) return self.id end
}

local societyMethods = {
    DbGetId = function(self) return self.id end,
    GetDisplayedName = function(self) return self.label or self.name or self.id end,
    GetGrades = function(self)
        local list = {}

        for _, grade in ipairs(rawget(self, '__doc').grades or {}) do
            list[#list + 1] = setmetatable({}, { __index = function(_, key) return gradeMethods[key] or grade[key] end })
        end

        return list
    end
}

local function facade(doc)
    if type(doc) ~= 'table' then
        return nil
    end

    return setmetatable({ __doc = doc }, { __index = function(_, key) return societyMethods[key] or doc[key] end })
end

function SEED.FindSociety(societyId)
    return facade(m.GetSociety(societyId))
end

function SEED.GetSocieties()
    local list = {}

    for id, doc in pairs(m.GetAllSocieties() or {}) do
        if type(doc) == 'table' then
            doc.id = doc.id or id
            list[#list + 1] = facade(societyCache[doc.id] or doc)
        end
    end

    return list
end

function SEED.GetSocietiesOfType(societyType)
    local list = {}

    for _, society in ipairs(SEED.GetSocieties()) do
        if society.type == societyType or society.schemaName == societyType then
            list[#list + 1] = society
        end
    end

    return list
end

function SEED.GetDormantSocieties()
    return {}
end

exports('getSociety', m.GetSociety)
exports('addSocietyTreasury', m.AddTreasury)
exports('removeSocietyTreasury', m.RemoveTreasury)

IO.Debug('society: server ready')
