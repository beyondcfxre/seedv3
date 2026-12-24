--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('ui')

if not m then
    return
end

local MAX_SUGGESTIONS <const> = 250
local CHAT_INIT_LIMIT <const> = 10
local CHAT_INIT_WINDOW <const> = 60 * 1000

local initLimiter = RateLimiter.New({ limit = CHAT_INIT_LIMIT, window = CHAT_INIT_WINDOW })

local function translateHelp(help)
    if type(help) ~= 'string' or help == '' then
        return ''
    end

    if help:sub(1, 5) == 'i18n:' then
        return i18n(help:sub(6))
    end

    return help
end

local EXTRA_SUGGESTIONS <const> = {
    bagweight = { help = '[Staff] Définir le poids bonus du sac à dos équipé', params = { { name = 'weight', help = 'Capacité en kg (0-1000)' }, { name = 'player-id', help = 'ID du joueur (vous par défaut)', optional = true } } },
    achievement = { help = '[Staff] Faire progresser un succès', params = { { name = 'id', help = 'ID du joueur' }, { name = 'cat:id', help = 'Succès (ex : soc:partyGoer)' }, { name = 'value', help = 'Valeur', optional = true } } },
    airdrop = { help = '[Staff] Lancer un largage aérien (stop pour l\'arrêter)', params = { { name = 'stop', help = 'Arrêter le largage en cours', optional = true } } },
    xmasevent = { help = '[Staff] Événement de Noël', params = { { name = 'start|stop|elf|snowman', help = 'Action' }, { name = 'objectif', help = 'Objectif (elf / snowman)', optional = true } } },
    feu = { help = '[Staff] Déclencher un incendie (stop pour tout éteindre)', params = { { name = 'voiture|exterieur|stop', help = 'Type de feu', optional = true }, { name = 'ici', help = 'À votre position', optional = true } } },
    setlester = { help = '[Staff] Placer Lester (groupes indépendants) à votre position' },
    jail = { help = '[Staff] Envoyer un joueur en prison', params = { { name = 'id', help = 'ID du joueur' }, { name = 'years', help = 'Années (1 an = 48 min)', optional = true } } },
    unjail = { help = '[Staff] Faire sortir de prison le joueur', params = { { name = 'id', help = 'ID du joueur' } } },
    radiolist = { help = '[Staff] Lister les joueurs sur une fréquence radio', params = { { name = 'frequency', help = 'Fréquence (toutes par défaut)', optional = true } } },
}
local function buildSuggestions(player)
    local suggestions = {}
    local seen = {}

    for i = 1, #SEED.CommandsSuggestions do
        if #suggestions >= MAX_SUGGESTIONS then
            break
        end

        local suggestion = SEED.CommandsSuggestions[i]
        local commandName = suggestion.name:gsub('^/', '')
        local command = SEED.Commands[commandName]

        if seen[suggestion.name] then
            goto continue
        end

        seen[suggestion.name] = true

        local params = nil

        if type(suggestion.params) == 'table' and #suggestion.params > 0 then
            params = {}

            for j = 1, #suggestion.params do
                local param = suggestion.params[j]

                params[j] = {
                    name = param.name,
                    help = translateHelp(param.help),
                    optional = param.optional == true,
                }
            end
        end

        local help = translateHelp(suggestion.help)

        if command and not command.permissions.everyone then
            help = ('[Staff] %s'):format(help)
        end

        suggestions[#suggestions + 1] = {
            name = suggestion.name,
            help = help,
            params = params,
        }

        ::continue::
    end

    local registered = GetRegisteredCommands()

    for i = 1, #registered do
        local command = registered[i]
        local name = '/' .. command.name

        if #suggestions >= MAX_SUGGESTIONS then
            break
        end

        local extra = EXTRA_SUGGESTIONS[command.name]

        if not seen[name] and (extra or IsAceAllowed(('command.%s'):format(command.name))) then
            seen[name] = true
            suggestions[#suggestions + 1] = extra and { name = name, help = extra.help, params = extra.params } or { name = name }
        end
    end

    table.sort(suggestions, function(a, b)
        return a.name < b.name
    end)

    return suggestions
end

local BASE62 <const> = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'

local function toBase62(n)
    local value = n

    if value < 0 then
        value = 4294967296 + value
    end

    if value == 0 then
        return '0'
    end

    local digits = {}

    while value > 0 do
        local index = value % 62
        digits[#digits + 1] = BASE62:sub(index + 1, index + 1)
        value = value // 62
    end

    local chars = {}

    for i = #digits, 1, -1 do
        chars[#chars + 1] = digits[i]
    end

    return table.concat(chars)
end

local BASE_ROUTER <const> = 'baseEvent'
local MSG_ID_SUFFIX <const> = '@' .. toBase62((GlobalState.WorldSeed or 0) + 5827)
local CHAT_INIT_HASH <const> = GetHashKey(BASE_ROUTER .. '@chat:init')

RegisterNetEvent(tostring(GetHashKey(BASE_ROUTER .. MSG_ID_SUFFIX)), function(eventHash)
    if eventHash ~= CHAT_INIT_HASH then
        return
    end

    local src = source
    local player = SEED.GetPlayer(src)

    if not player or not initLimiter:IsAllowed(src) then
        return
    end

    TriggerClientEvent('chat:addSuggestions', src, buildSuggestions(player))
end)

function m.Broadcast(message, author, color)
    if type(message) ~= 'string' or message == '' then
        return
    end

    for _, player in pairs(SEED.GetPlayers()) do
        TriggerClientEvent('chat:addMessage', player.source, {
            color = color or { 255, 255, 255 },
            args = { author or '', message },
        })
    end
end
