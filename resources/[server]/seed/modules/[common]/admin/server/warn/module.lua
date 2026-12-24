--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

local COLLECTION <const> = 'admin_warns'

m.Warns = m.Warns or {}

local nextWarnId = 1

local function isValidStage(stage)
    if type(stage) ~= 'table' then
        return false
    end

    if stage.type ~= 'ban' and stage.type ~= 'kick' and stage.type ~= 'alert' then
        return false
    end

    local duration = tonumber(stage.duration)

    if stage.type ~= 'alert' and (not duration or duration ~= duration or duration < 1 or duration > 876000) then
        return false
    end

    return true
end

function m.SanitizeWarnDefinition(definition)
    if type(definition) ~= 'table' then
        return nil
    end

    local label = Utils.ValidateInputString(definition.label, {
        minLength = 1,
        maxLength = 32,
        allowAllCharacters = true,
        collapseWhitespace = true,
    })

    if not label then
        return nil
    end

    local expirationTime = math.floor(tonumber(definition.expirationTime) or 0)

    if expirationTime ~= expirationTime or expirationTime < 1 or expirationTime > 876000 then
        return nil
    end

    local stages = {}

    for i = 1, #(definition.stages or {}) do
        local stage = definition.stages[i]

        if not isValidStage(stage) then
            return nil
        end

        stages[#stages + 1] = {
            type = stage.type,
            duration = math.floor(tonumber(stage.duration) or 0),
        }
    end

    if #stages == 0 then
        return nil
    end

    return {
        id = math.floor(tonumber(definition.id) or 0),
        label = label,
        expirationTime = expirationTime,
        stages = stages,
    }
end

function m.GetWarnDefinitions()
    local definitions = {}

    for _, definition in pairs(m.Warns) do
        definitions[#definitions + 1] = definition
    end

    table.sort(definitions, function(a, b)
        return a.id < b.id
    end)

    return definitions
end

function m.SendWarns(playerId)
    m:EmitClient('setWarns', playerId, m.GetWarnDefinitions())
end

function m.BroadcastWarns()
    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'manage_warns') then
            m:EmitClient('setWarns', player.source, m.GetWarnDefinitions())
        end
    end
end

function m.SaveWarnDefinition(definition)
    m.Warns[definition.id] = definition
    DB.Set(COLLECTION, tostring(definition.id), definition)
end

function m.RemoveWarnDefinition(warnId)
    m.Warns[warnId] = nil
    DB.Delete(COLLECTION, tostring(warnId))

    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'manage_warns') then
            m:EmitClient('warnRemoved', player.source, warnId)
        end
    end
end

function m.BroadcastWarnAdded(definition)
    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'manage_warns') then
            m:EmitClient('warnAdded', player.source, definition)
        end
    end
end

function m.BroadcastWarnUpdated(definition)
    for _, player in pairs(SEED.GetPlayers()) do
        if m.HasPermission(player, 'manage_warns') then
            m:EmitClient('warnUpdated', player.source, definition)
        end
    end
end

function m.LoadWarns()
    table.wipe(m.Warns)

    nextWarnId = 1

    for id, document in pairs(DB.All(COLLECTION)) do
        local numericId = tonumber(document.id) or tonumber(id) or 0

        if numericId > 0 then
            m.Warns[numericId] = {
                id = numericId,
                label = document.label or 'Sanction',
                expirationTime = tonumber(document.expirationTime) or 24,
                stages = document.stages or {},
            }

            if numericId >= nextWarnId then
                nextWarnId = numericId + 1
            end
        end
    end

    IO.Debug(('admin: %d sanctions loaded'):format(#m.GetWarnDefinitions()))
end

function m.NextWarnId()
    local id = nextWarnId
    nextWarnId = nextWarnId + 1
    return id
end
