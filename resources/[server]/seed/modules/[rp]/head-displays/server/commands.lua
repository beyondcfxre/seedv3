--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('head-displays')

if not m then
    return
end

local MAX_NARRATION_LENGTH <const> = 180
local COMMAND_COOLDOWN <const> = 1500

local lastUse = {}

local function onCooldown(playerId)
    local now = GetGameTimer()
    local at = lastUse[playerId]

    if at and now - at < COMMAND_COOLDOWN then
        return true
    end

    lastUse[playerId] = now
    return false
end

AddEventHandler('playerDropped', function()
    lastUse[source] = nil
end)

local function cleanNarration(text)
    if type(text) ~= 'string' then
        return nil
    end

    text = text:gsub('[%c]', ' '):gsub('[<>]', ''):gsub('%s+', ' ')
    text = Utils.String.Trim(text)

    if text == '' then
        return nil
    end

    return text:sub(1, MAX_NARRATION_LENGTH)
end

local function allPlayerIds()
    local ids = {}

    for playerId in pairs(SEED.GetPlayers()) do
        ids[#ids + 1] = playerId
    end

    return ids
end

SEED.AddCommand('na', function(playerId, args)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    if onCooldown(playerId) then
        return
    end

    local text = cleanNarration(type(args) == 'table' and table.concat(args, ' ') or args)

    if not text then
        player:Notify(i18n('invalid_input'))
        return
    end

    m:EmitClients('narration', allPlayerIds(), text)

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('rp.narration', '${actor} a narré : ${text}', { actor = player, text = text })
    end
end, {
    help = i18n('hud_chat_narration_help'),
    params = { { name = 'texte', help = i18n('hud_chat_narration_param'), optional = true, spaced = true } },
}, { everyone = true, noStaffMode = true })

SEED.AddCommand('roll', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    if onCooldown(playerId) then
        return
    end

    local value = math.random(0, 100)
    local name = player:GetFullName() or player:GetName()

    m:EmitClients('roll', allPlayerIds(), playerId, name, value)
end, {
    help = i18n('hud_chat_roll_help'),
}, { everyone = true, noStaffMode = true })
