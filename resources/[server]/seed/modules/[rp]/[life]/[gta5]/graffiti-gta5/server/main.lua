--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('graffiti-gta5')

local CFG = m:CFG() or {}

local TAGS <const> = 'graffiti_tags'
local GRAFFITIS <const> = 'graffitis'
local KIT_ITEM <const> = 'graffiti_kit'
local REMOVER_ITEM <const> = m.REMOVER_ITEM_NAME
local TOOL_SLOT <const> = 16
local TOOL_ID_BASE <const> = 0x5E000000

local graffitiIID = IID.NewFactory(1, 0x7FFFFFFF)

local graffitis = {}
local tags = {}
local lastPublish = {}
local lastPlacement = {}
local pendingTool = {}
local busy = {}

local function isValidUrl(url)
    if type(url) ~= 'string' or url:len() > m.IMAGE_URL_MAX_LENGTH or url:find('[^%w%-%._~/:]') then
        return false
    end

    for _, host in ipairs(m.IMAGE_HOSTS) do
        if Utils.IsValidUrl(url, 'https', host[1], host[2]) then
            return true
        end
    end

    return false
end

local function toVector3(pos)
    if type(pos) == 'vector3' then
        return pos
    end

    if type(pos) ~= 'table' then
        return nil
    end

    local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)

    if not x or not y or not z or x ~= x or y ~= y or z ~= z then
        return nil
    end

    return vector3(x, y, z)
end

local function illegalCore()
    return Modules.Get('illegal-core-gta5')
end

local function playerCrew(player)
    local core = illegalCore()

    if not core or not core.GetPlayerCrew then
        return nil, false
    end

    local crew, entry = core.GetPlayerCrew(player)

    if not crew then
        return nil, false
    end

    local isLeader = false

    for _, grade in ipairs(crew.grades or {}) do
        if grade.type == 'boss' and entry and grade.id == entry.gradeId then
            isLeader = true
        end
    end

    return crew, isLeader
end

local function crewOnlineMembers(crewId)
    local society = Modules.Get('society')
    return society and society.GetOnlineMembers and society.GetOnlineMembers(crewId) or {}
end

local function tagPublicData(tag)
    return {
        id = tostring(tag.id),
        url = tag.url,
        authorCharacterId = tag.characterId,
        authorName = tag.authorName,
        createdAt = tag.createdAt,
    }
end

local function crewTags(crewId)
    local list = {}

    for _, tag in pairs(tags) do
        if tag.crewId == crewId then
            list[#list + 1] = tagPublicData(tag)
        end
    end

    return list
end

local function setTool(player, kind)
    local state = Player(player.source).state
    local key = ('netAttachedEntity:%d'):format(TOOL_SLOT)

    if not kind then
        state:set(key, nil, true)
        return
    end

    local cfg = m.ANIMATION[kind] and m.ANIMATION[kind].prop

    if not cfg then
        return
    end

    state:set(key, SEED.PackNetAttachedEntity({
        id = TOOL_ID_BASE + player.source,
        type = 3,
        group = kind == 'tag' and `graffiti_tag_tool` or `graffiti_clean_tool`,
        model = cfg.model,
        state = 0,
        attach = {
            boneTag = cfg.bone,
            offset = cfg.offset,
            rotation = cfg.rotation,
            rotOrder = 2,
            detachWhenDead = true,
        },
    }), true)
end

local function publish(graffiti)
    m.GraffitiSync:Upsert(graffiti.id, {
        pos = toVector3(graffiti.pos),
        normal = toVector3(graffiti.normal),
        size = graffiti.size,
        url = graffiti.url,
    })
end

local function removeGraffiti(id)
    graffitis[id] = nil
    DB.Delete(GRAFFITIS, tostring(id))
    m.GraffitiSync:Remove(id)
end

local function nextGraffitiId()
    for _ = 1, 1000 do
        local id = graffitiIID:NextId()

        if not graffitis[id] then
            return id
        end
    end

    return math.random(1, 0x7FFFFFFF)
end

local function footprintRadius(size)
    return (m.CANVAS.width * size) / 2
end

local function openEditor(player, record)
    local crew, isLeader = playerCrew(player)

    m:EmitClient('openEditor', player.source, record and (record.uid or record.id) or '', crew and crewTags(crew.id) or {}, crew ~= nil, isLeader)
end

local function registerItems()
    local kit = SEED.GetItem(KIT_ITEM) or SEED.RegisterItem(KIT_ITEM, 'Kit de graffiti', {
        category = 'misc',
        icon = KIT_ITEM,
        weight = 0.5,
        description = 'Bombes de peinture pour taguer un mur.',
    })

    if kit and kit.Action then
        kit:Action('use', 'Taguer', nil, function(player, record)
            if player and player.source then
                openEditor(player, record)
            end
        end)
    end

    if not SEED.GetItem(REMOVER_ITEM) then
        SEED.RegisterItem(REMOVER_ITEM, 'Dissolvant à graffiti', {
            category = 'misc',
            icon = REMOVER_ITEM,
            weight = 0.5,
            description = 'Efface un graffiti : visez-le de près.',
        })
    end
end

m:OnNetCb('publishGraffiti', function(playerId, reply, itemUid, imageUrl)
    local player = SEED.GetPlayer(playerId)

    if not player or not isValidUrl(imageUrl) then
        return reply({ ok = false, error = i18n('graffiti_error_publish_failed') })
    end

    local crew = playerCrew(player)

    if not crew then
        return reply({ ok = false, error = i18n('crews_not_in_crew') })
    end

    if player:GetItemCount(KIT_ITEM) < 1 then
        return reply({ ok = false, error = i18n('items_not_in_inventory') })
    end

    local nowMs = GetGameTimer()

    if lastPublish[playerId] and nowMs - lastPublish[playerId] < CFG.PublishCooldown then
        return reply({ ok = false, error = i18n('graffiti_error_publish_failed') })
    end

    local count = #crewTags(crew.id)

    if count >= (CFG.MaxCrewTags or 80) then
        return reply({ ok = false, error = i18n('graffiti_error_publish_failed') })
    end

    for _, tag in pairs(tags) do
        if tag.crewId == crew.id and tag.url == imageUrl then
            return reply({ ok = true, tag = tagPublicData(tag) })
        end
    end

    lastPublish[playerId] = nowMs

    local character = player:GetCharacter()
    local tag = {
        id = tostring(DB.GenerateId()),
        crewId = crew.id,
        url = imageUrl,
        characterId = character.id,
        accountId = player:GetAccountId(),
        authorName = ('%s %s'):format(character.firstname or '', character.lastname or ''),
        createdAt = os.time(),
    }

    tags[tag.id] = tag
    DB.Set(TAGS, tag.id, tag)

    local data = tagPublicData(tag)

    for _, member in ipairs(crewOnlineMembers(crew.id)) do
        m:EmitClient('addCrewTag', member.source, data)
    end

    reply({ ok = true, tag = data })
end)

m:OnNetCb('deleteGraffitiTag', function(playerId, reply, tagId)
    local player = SEED.GetPlayer(playerId)
    local tag = tags[tostring(tagId)]

    if not player or not tag then
        return reply({ ok = false })
    end

    local crew, isLeader = playerCrew(player)
    local character = player:GetCharacter()

    if not crew or crew.id ~= tag.crewId or (not isLeader and tag.characterId ~= character.id) then
        return reply({ ok = false })
    end

    tags[tag.id] = nil
    DB.Delete(TAGS, tag.id)

    for _, member in ipairs(crewOnlineMembers(crew.id)) do
        m:EmitClient('removeCrewTag', member.source, tag.id)
    end

    reply({ ok = true })
end)

m:OnNet('startTagPlacement', function(playerId, tagId)
    local player = SEED.GetPlayer(playerId)
    local tag = tags[tostring(tagId)]

    if not player or not tag then
        return
    end

    local crew = playerCrew(player)

    if not crew or crew.id ~= tag.crewId then
        return
    end

    m:EmitClient('placeGraffiti', playerId, tag.url, tag.id)
end)

m:OnNet('createGraffiti', function(playerId, payload)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() or type(payload) ~= 'table' or busy[playerId] then
        return
    end

    local pos = toVector3(payload.pos)
    local normal = toVector3(payload.normal)
    local size = tonumber(payload.size)

    if not pos or not normal or not size or size ~= size then
        return
    end

    size = math.min(m.DUI_SIZE.max, math.max(m.DUI_SIZE.min, size))

    local length = #normal

    if not (length >= 0.1 and length < math.huge) then
        return
    end

    normal = normal / length

    local tag = payload.tagId and tags[tostring(payload.tagId)] or nil
    local url = tag and tag.url or payload.url
    local crew = playerCrew(player)

    if not isValidUrl(url) or (tag and (not crew or crew.id ~= tag.crewId)) then
        return
    end

    local at = player:GetCoords()

    if not at or not (#(pos - at) <= CFG.MaxDistancePlacement + 2.0) then
        player:Notify(i18n('you_are_too_far_away'))
        return
    end

    local nowMs = GetGameTimer()

    if lastPlacement[playerId] and nowMs - lastPlacement[playerId] < CFG.GraffitiPlacementDelay then
        player:Notify(('~r~Patientez~s~ %d s avant un nouveau graffiti.'):format(math.ceil((CFG.GraffitiPlacementDelay - (nowMs - lastPlacement[playerId])) / 1000)))
        return
    end

    local zone = CFG.ZoneLimit
    local radius = footprintRadius(size)
    local inZone, crewLive = 0, 0

    for _, graffiti in pairs(graffitis) do
        local other = toVector3(graffiti.pos)

        if other then
            local distance = #(other - pos)

            if zone and zone.enabled and distance <= zone.radius then
                inZone = inZone + 1
            end

            if CFG.Overlap and CFG.Overlap.enabled and distance < radius + footprintRadius(graffiti.size) + (CFG.Overlap.margin or 0) then
                player:Notify('~r~Action impossible~s~ : Un graffiti est deja present a cet emplacement.')
                return
            end
        end

        if crew and graffiti.crewId == crew.id then
            crewLive = crewLive + 1
        end
    end

    if zone and zone.enabled and inZone >= zone.maxGraffitis then
        player:Notify('~r~Action impossible~s~ : trop de graffitis dans cette zone.')
        return
    end

    if crew and crewLive >= (CFG.MaxLiveGraffitisPerCrew or 30) then
        player:Notify('~r~Action impossible~s~ : votre crew a deja trop de graffitis sur les murs.')
        return
    end

    if not player:RemoveItem(KIT_ITEM, 1) then
        player:Notify(i18n('items_not_in_inventory'))
        return
    end

    lastPlacement[playerId] = nowMs
    busy[playerId] = true
    pendingTool[playerId] = 'tag'

    local character = player:GetCharacter()
    local graffiti = {
        id = nextGraffitiId(),
        characterId = character.id,
        accountId = player:GetAccountId(),
        crewId = crew and crew.id or nil,
        tagId = tag and tag.id or nil,
        pos = { x = pos.x, y = pos.y, z = pos.z },
        normal = { x = normal.x, y = normal.y, z = normal.z },
        size = size,
        url = url,
        createdAt = os.time(),
    }

    m:EmitClient('graffitiAnimation', playerId, pos, normal)

    local anim = m.ANIMATION.tag
    SetTimeout((anim.duration - anim.showBeforeEnd) + 1500, function()
        busy[playerId] = nil

        graffitis[graffiti.id] = graffiti
        DB.Set(GRAFFITIS, tostring(graffiti.id), graffiti)
        publish(graffiti)

        if not crew then
            return
        end

        local core = illegalCore()
        local territories = Modules.Get('illegal-territories-gta5')
        local orgId = core and core.GetPlayerOrgId and core.GetPlayerOrgId(player)
        local territory = territories and territories.GetTerritoryAtCoords and territories.GetTerritoryAtCoords(pos)
        local territoryId = territory and territory.id

        if not orgId or not territoryId then
            return
        end

        local influencing = 0

        for _, other in pairs(graffitis) do
            if other.influence and other.territoryId == territoryId and other.crewId == crew.id then
                influencing = influencing + 1
            end
        end

        if influencing < (CFG.MaxInfluencingGraffitisPerTerritory or 10) then
            graffiti.influence = true
            graffiti.territoryId = territoryId
            DB.Set(GRAFFITIS, tostring(graffiti.id), graffiti)

            if territories.AddActivityInfluence then
                territories.AddActivityInfluence(territoryId, orgId, CFG.TagInfluencePoints or 10)
            end

            if territories.SpreadRumor then
                territories.SpreadRumor(orgId, pos, 'graffiti')
            end
        end
    end)
end)

m:OnNet('wallAnimationStarted', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local kind = pendingTool[playerId]

    if player and kind then
        setTool(player, kind)
    end
end)

m:OnNet('wallAnimationEnded', function(playerId)
    local player = SEED.GetPlayer(playerId)

    pendingTool[playerId] = nil

    if player then
        setTool(player, nil)
    end
end)

m:OnNet('removeGraffiti', function(playerId, graffitiId)
    local player = SEED.GetPlayer(playerId)
    local id = math.tointeger(tonumber(graffitiId) or -1)
    local graffiti = id and graffitis[id]

    if not player or not graffiti or busy[playerId] then
        return
    end

    local pos = toVector3(graffiti.pos)

    if #(pos - player:GetCoords()) > CFG.MaxDistanceRemoval + 2.0 then
        player:Notify(i18n('you_are_too_far_away'))
        return
    end

    if not player:RemoveItem(REMOVER_ITEM, 1) then
        player:Notify('Dissolvant requis')
        return
    end

    busy[playerId] = true
    pendingTool[playerId] = 'clean'

    m:EmitClient('graffitiCleanAnimation', playerId, pos, toVector3(graffiti.normal))

    SetTimeout(m.ANIMATION.clean.duration + 1500, function()
        busy[playerId] = nil

        if graffitis[id] then
            removeGraffiti(id)
        end
    end)
end)

m:OnNet('purgeGraffitiTag', function(playerId, graffitiId)
    local player = SEED.GetPlayer(playerId)
    local id = math.tointeger(tonumber(graffitiId) or -1)
    local graffiti = id and graffitis[id]

    if not player or not graffiti or not player:HasPermission(m.STAFF_REMOVE_PERMISSION) then
        return
    end

    local url = graffiti.url
    local removed = 0

    for otherId, other in pairs(graffitis) do
        if other.url == url then
            removeGraffiti(otherId)
            removed = removed + 1
        end
    end

    for tagId, tag in pairs(tags) do
        if tag.url == url then
            tags[tagId] = nil
            DB.Delete(TAGS, tagId)

            for _, member in ipairs(crewOnlineMembers(tag.crewId)) do
                m:EmitClient('removeCrewTag', member.source, tagId)
            end
        end
    end

    local author = SEED.GetCharacter and SEED.GetCharacter(graffiti.characterId)

    m:EmitClient('receivedGraffitiAuthorInfo', playerId, graffiti.accountId or (author and author.accountId) or '', author and author.firstname or '?', author and author.lastname or '?', removed)
end)

local function expire()
    local ttl = CFG.GraffitiTTL or 0
    local now = os.time()

    if ttl <= 0 then
        return
    end

    for id, graffiti in pairs(graffitis) do
        if now - (graffiti.createdAt or now) >= ttl then
            removeGraffiti(id)
        end
    end
end

m:OnStart(function()
    registerItems()

    for id, tag in pairs(DB.All(TAGS) or {}) do
        tag.id = tag.id or id
        tags[tag.id] = tag
    end

    for key, graffiti in pairs(DB.All(GRAFFITIS) or {}) do
        local id = math.tointeger(tonumber(graffiti.id) or tonumber(key) or -1)

        if id and id > 0 and isValidUrl(graffiti.url) and toVector3(graffiti.pos) then
            graffiti.id = id
            graffitis[id] = graffiti
            publish(graffiti)
        end
    end

    expire()

    m:Thread(function()
        while true do
            Wait(10 * 60 * 1000)
            expire()
        end
    end)
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    busy[playerId] = nil
    pendingTool[playerId] = nil
    lastPublish[playerId] = nil
end)
