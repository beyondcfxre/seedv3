--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('discord')

if not m then
    return
end

local CFG = m:CFG() or {}

local function replicateIfSet(target, value)
    if type(value) ~= 'string' or value == '' then
        return
    end

    if GetConvar(target, '') ~= '' then
        return
    end

    pcall(SetConvarReplicated, target, value)
end

m:OnStart(function()
    replicateIfSet('discord_app_id', GetConvar('sv_discordAppId', ''))
    replicateIfSet('discord_rpc_asset', GetConvar('sv_discordRpcAsset', ''))
    replicateIfSet('discord_rpc_asset_text', GetConvar('sv_discordRpcAssetText', ''))
    replicateIfSet('discord_rpc_asset_small', GetConvar('sv_discordRpcAssetSmall', ''))
    replicateIfSet('discord_invite', GetConvar('sv_discordInvite', ''))
end)

function m.GetInvite()
    return GetConvar('discord_invite', '')
end

function m.GetAppId()
    return GetConvar('discord_app_id', '')
end

local function sendStatus()
    local webhook = GetConvar('discord_statusWebhook', '')

    if webhook == '' then
        return
    end

    local uptime = os.time() - (SEED.BootAt or os.time())
    local days = uptime // 86400
    local hours = (uptime % 86400) // 3600
    local minutes = (uptime % 3600) // 60

    local payload = json.encode({
        username = 'SEED · status',
        embeds = {
            {
                title = GetConvar('sv_hostname', 'SEED'),
                color = 0x2F80ED,
                fields = {
                    { name = 'Joueurs', value = ('%d / %d'):format(SEED.GetPlayerCount(), SEED.GetMaxPlayers()), inline = true },
                    { name = 'Uptime', value = ('%dj %dh %dm'):format(days, hours, minutes), inline = true },
                    { name = 'Base', value = DB.GetDriver(), inline = true },
                },
                timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
            },
        },
    })

    PerformHttpRequest(webhook, function(status)
        if status ~= 200 and status ~= 204 then
            IO.Warn(('discord: status webhook answered %s'):format(tostring(status)))
        end
    end, 'POST', payload, { ['Content-Type'] = 'application/json' })
end

CreateThread(function()
    local interval = math.max(60, GetConvarInt('discord_statusInterval', 300))

    while true do
        Wait(interval * 1000)

        if GetConvar('discord_statusWebhook', '') ~= '' then
            sendStatus()
        end
    end
end)

exports('getInvite', m.GetInvite)
exports('getAppId', m.GetAppId)
