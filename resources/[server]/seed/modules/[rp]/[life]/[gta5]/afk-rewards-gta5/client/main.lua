local m = iAm("afk-rewards-gta5")

local ui = Modules.Get('ui')

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        if data.action == "afkrewards_toggleUi" then
            ui.vueUi:SendMessage({
                action = "afkRewards_setInterfaceData",
                interfaceId = 'afkRewards',
                data = { visible = false }
            })
            ui.vueUi:Unfocus()
            ui.SetHudHiddenBy("afk-rewards", false)
            m:EmitServer("exitAfkRewardsZone")
        end
    end)

    m:OnNet("openAfkRewardsMenu", function(playerTier, tiers)
        ui.vueUi:Focus()
        ui.SetHudHiddenBy("afk-rewards", true)
        ui.vueUi:SendMessage({
            action = "afkRewards_setInterfaceData",
            interfaceId = 'afkRewards',
            name = 'AFK Rewards',
            data = {
                visible = true,
                playerRole = playerTier,
                tiers = tiers
            },
        })
    end)
end)
