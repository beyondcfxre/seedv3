--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("discord")

m:OnStart(function()

    m:Thread(function()
        local cfxJoin = GetConvar('cfx_join', 'invalid')
        local discordInvite = GetConvar('discord_invite', 'invalid')

        local discordAppId = GetConvar('discord_app_id', '751600098357805188')
        local discordRpcAsset = GetConvar('discord_rpc_asset', 'aincrad')
        local discordRpcAssetText = GetConvar('discord_rpc_asset_text', 'invalid')
        local discordRpcAssetSmall = GetConvar('discord_rpc_asset_small', 'sec')

        while true do
            SetDiscordAppId(discordAppId)
            SetDiscordRichPresenceAsset(discordRpcAsset)

            if discordRpcAssetText ~= 'invalid' then
                SetDiscordRichPresenceAssetText(discordRpcAssetText)
            end

            SetDiscordRichPresenceAssetSmall(discordRpcAssetSmall)
            SetDiscordRichPresenceAssetSmallText(discordRpcAssetSmall == 'sec' and "Developped by SEC" or ("discord.gg/%s"):format(discordInvite))

            local Player = CPlayer()
            SetRichPresence(("%s [%i]"):format(Player.Name, Player.ServerID))

            if SetDiscordRichPresenceAction then
                if IS_GTA5 and not IS_PROJECT_ATTRIBUTE('wl') then
                    SetDiscordRichPresenceAction(0, "Rejoindre 🎮", ("fivem://connect/%s"):format(cfxJoin))
                end

                SetDiscordRichPresenceAction(1, "Discord 🔔", ("https://discord.gg/%s"):format(discordInvite))
            end

            Wait(1000)
        end
    end)

end)