--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pausemenu')

local BUG_REPORTS <const> = 'bug_reports'
local BUG_REPORT_COOLDOWN <const> = 5 * 60
local DRAWING_RANGE <const> = 15.0
local DRAWING_MAX_BYTES <const> = 64 * 1024
local DRAWING_COOLDOWN_MS <const> = 5000

local TABLET_SLOT <const> = 'netAttachedEntity:1'
local TABLET_ID_BASE <const> = 0x54000000
local TABLET_GROUP <const> = GetHashKey('pauseMenuTablet')

local lastBugReport = {}
local lastDrawing = {}

m:OnNetCb('getStats', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not character then
        return reply(nil)
    end

    local organizations, jobs = 0, 0

    for _, entry in ipairs(character.societies or {}) do
        if entry.type == 'job' then
            jobs = jobs + 1
        else
            organizations = organizations + 1
        end
    end

    reply({ organizations = organizations, jobs = jobs })
end)

m:OnNetCb('getPlayerCount', function(_, reply)
    reply(#GetPlayers())
end)

m:OnNetCb('shareMapDrawing', function(playerId, reply, strokes)
    local player = SEED.GetPlayer(playerId)

    if not player or type(strokes) ~= 'table' then
        return reply(false)
    end

    local now = GetGameTimer()

    if lastDrawing[playerId] and now - lastDrawing[playerId] < DRAWING_COOLDOWN_MS then
        return reply(false)
    end

    local ok, encoded = pcall(json.encode, strokes)

    if not ok or not encoded or #encoded > DRAWING_MAX_BYTES then
        return reply(false)
    end

    lastDrawing[playerId] = now

    local from = player:GetCoords()
    local character = player:GetCharacter()
    local authorName = character and ('%s %s'):format(character.firstname or '', character.lastname or '') or player:GetName()
    local shared = false

    for id, other in pairs(SEED.GetPlayers()) do
        if id ~= playerId then
            local at = other:GetCoords()

            if at and from and #(at - from) <= DRAWING_RANGE then
                m:EmitClient('mapDrawingShared', id, authorName, strokes)
                shared = true
            end
        end
    end

    reply(shared)
end)

m:OnNet('setPauseMenuMapVisible', function(playerId, visible)
    if not GetPlayerName(playerId) then
        return
    end

    local state = Player(playerId).state

    if not visible then
        local current = state[TABLET_SLOT]

        if current ~= nil and state.pauseMenuTablet then
            state:set(TABLET_SLOT, nil, true)
        end

        state:set('pauseMenuTablet', nil, true)
        return
    end

    state:set('pauseMenuTablet', true, true)
    state:set(TABLET_SLOT, SEED.PackNetAttachedEntity({
        id = TABLET_ID_BASE + playerId,
        type = 3,
        group = TABLET_GROUP,
        model = GetHashKey('prop_cs_tablet'),
        state = 0,
        attach = {
            boneTag = 28422,
            offset = vec3(0.0, -0.03, 0.0),
            rotation = vec3(20.0, -90.0, 0.0),
            rotOrder = 2,
            detachWhenDead = true
        }
    }), true)
end)

local function clip(value, max)
    if type(value) ~= 'string' then
        return ''
    end

    return value:sub(1, max)
end

m:OnNetCb('reportBug', function(playerId, reply, category, subject, description)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(m.BugReportState.ERROR)
    end

    subject, description = clip(subject, 120), clip(description, 4000)

    if subject == '' and description == '' then
        return reply(m.BugReportState.ERROR)
    end

    local accountId = tostring(player.GetAccountId and player:GetAccountId() or playerId)
    local now = os.time()

    if lastBugReport[accountId] and now - lastBugReport[accountId] < BUG_REPORT_COOLDOWN then
        return reply(m.BugReportState.RATE_LIMITED)
    end

    lastBugReport[accountId] = now

    local character = player:GetCharacter()
    local coords = player:GetCoords()
    local id = DB.GenerateId and DB.GenerateId() or ('%d-%d'):format(now, playerId)

    DB.Set(BUG_REPORTS, id, {
        id = id,
        at = now,
        accountId = accountId,
        name = player:GetName(),
        characterId = character and character.id or nil,
        category = clip(tostring(category or ''), 40),
        subject = subject,
        description = description,
        coords = coords and { x = coords.x, y = coords.y, z = coords.z } or nil
    })

    IO.Info(('pausemenu: bug report from %s: %s'):format(player:GetName(), subject))

    reply(m.BugReportState.SUCCESS)
end)

AddEventHandler('playerDropped', function()
    lastDrawing[source] = nil
end)
