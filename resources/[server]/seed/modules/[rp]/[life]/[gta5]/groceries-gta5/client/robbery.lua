--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')
local CFG = m:CFG()

local jobsbuilder = Modules.Get('jobsbuilder')

local netEventMod = Modules.Get('net-event')

local ui = Modules.Get('ui')

local isRobbingBusy = false

m.currentRobbingGroceryId = nil

local function endRobbery(failed)
    m.currentRobbingGroceryId = nil
    m.RemoveTillPrompt()
    m.StopTillGame()
    PrepareMusicEvent('JOSH3_COPS_LOST')
    TriggerMusicEvent('JOSH3_COPS_LOST')

    if failed then
        ui.ShowSplash(i18n('robbery_r_failed'), '', 10000)
        m:EmitServer('robberyFailed')
    end
end

local CLERK_AIM_GRACE <const> = 1500

local function launchRobbery(groceryId, hasTill)
    m.currentRobbingGroceryId = groceryId
    PlaySoundFrontend(-1, 'LOOSE_MATCH', 'HUD_MINI_GAME_SOUNDSET')
    PlaySoundFrontend(-1, 'Oneshot_Final', 'MP_MISSION_COUNTDOWN_SOUNDSET')
    PlaySoundFrontend(-1, 'Boss_Message_Orange', 'GTAO_Boss_Goons_FM_Soundset')

    PrepareMusicEvent('JOSH3_COPS')
    TriggerMusicEvent('JOSH3_COPS')

    if not IS_PROJECT_ATTRIBUTE('wl') then
        ui.ShowSplash(i18n('robbery_g_started'), '', 4500)
    end

    if hasTill then
        m.AddTillPrompt(m.GetGroceryById(groceryId))
    end

    SEED.Thread(function()
        local grocery = m.GetGroceryById(m.currentRobbingGroceryId)
        local paidAt <const> = GetGameTimer() + CFG.RobberyDuration
        local steps <const> = {
            i18n("groceries_robbery_step_threaten"),
            i18n("groceries_robbery_step_open_till"),
            i18n("groceries_robbery_step_fill_bag"),
        }
        local aimLostAt
        local isAlarmChecked = false

        while m.currentRobbingGroceryId do
            Wait(0)

            local player = CPlayer()
            local now <const> = GetGameTimer()

            if IsPedDeadOrDying(player.Ped) then
                endRobbery(true)
                return
            end

            local npcCoords = grocery.npc.coords
            if #(player.Coords - npcCoords) > CFG.RobberyDistanceToFail or (player.Coords.z - npcCoords.z) > CFG.RobberyHeightToFail then
                endRobbery(true)
                return
            end

            local clerk <const> = grocery.npc.pedHandle

            if clerk and DoesEntityExist(clerk) and (IsPlayerFreeAimingAtEntity(player.ID, clerk) or IsPlayerTargettingEntity(player.ID, clerk)) then
                aimLostAt = nil
                isAlarmChecked = false
            elseif not m.isOpeningTill and not isAlarmChecked then
                aimLostAt = aimLostAt or now

                if now - aimLostAt > CLERK_AIM_GRACE then
                    isAlarmChecked = true

                    m:EmitServer('clerkUnthreatened', grocery.id)
                end
            end

            if not hasTill then
                local remainingSeconds <const> = math.max(1, math.ceil((paidAt - now) / 1000))

                GAME.MissionText(i18n(remainingSeconds > 1 and 'groceries_robbery_stay_seconds' or 'groceries_robbery_stay_second', remainingSeconds))
            elseif m.isTillOpened then
                GAME.MissionText(i18n('groceries_robbery_fill_bag'), nil, steps, 3)
            else
                GAME.MissionText(i18n('groceries_robbery_open_till'), nil, steps, 2)
            end
        end
    end)
end

function m.StartRob(groceryId)
    if isRobbingBusy or m.currentRobbingGroceryId then
        return
    end

    isRobbingBusy = true

    local hasTill <const> = m.GetGroceryById(groceryId):GetTill() ~= nil

    m:TriggerServerCallback('canRob', function(canRob, message)
        isRobbingBusy = false

        if not canRob then
            if message then
                GAME.Notification(message)
            end

            return
        end

        launchRobbery(groceryId, hasTill)
        m.CloseGroceryUI()
    end, groceryId, hasTill)
end

m:OnNet('robSuccess', function(reward)
    endRobbery()
    PlaySoundFrontend(-1, "ROBBERY_MONEY_TOTAL", "HUD_FRONTEND_CUSTOM_SOUNDSET", true)

    ui.ShowSplash(i18n('robbery'), i18n('groceries_robbery_reward', SEED.LocalizeCurrency(reward, 'cash', true)), 10000)
end)

function m.FailTillRobbery()
    endRobbery()

    ui.ShowSplash(i18n('robbery_r_failed'), i18n('groceries_robbery_till_held'), 10000)
end

m:OnNet('clerkAttack', function()
    endRobbery()
    ui.ShowSplash(i18n('robbery_r_failed'), i18n('groceries_robbery_clerk_armed'), 10000)
end)

m:OnNet('robberyReset', function()
    if m.currentRobbingGroceryId then
        endRobbery()
    end
end)

m:OnNet('startNotifyRobbery', function(groceryId)
    local grocery = m.GetGroceryById(groceryId)
    if not grocery or grocery.notified then
        return
    end

    local policeSchema = jobsbuilder.Schema('police')
    if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.GROCERIES_ROBBERIES) then
        return
    end

    grocery.notified = true

    if grocery.blip and grocery.blip.blip then
        grocery.blip.blip:SetAsShortRange(false)
    end

    local pulseBlip = GAME.RegisterBlip(grocery.npc.coords)
    pulseBlip:SetSprite(161)
    pulseBlip:SetColour(2)
    pulseBlip:Pulse()
    pulseBlip:Init()
    grocery.pulseBlip = pulseBlip

    GAME.ChoiceNotification(
        i18n("robbery_in_progress"),
        i18n("grocery"),
        i18n("groceries_robbery_police_alert"),
        "DIA_SHOP",
        nil,
        function()
            SetNewWaypoint(grocery.npc.coords.x, grocery.npc.coords.y)
            m:EmitServer("acceptRobberyNotify", groceryId)
        end
    )
    PlaySoundFrontend(-1, "Start_Squelch", "CB_RADIO_SFX")
end)

m:OnNet('stopNotifyRobbery', function(groceryId)
    local grocery = m.GetGroceryById(groceryId)
    if not grocery or not grocery.notified then
        return
    end

    grocery.notified = nil

    if grocery.blip and grocery.blip.blip then
        grocery.blip.blip:SetAsShortRange(true)
    end

    grocery.pulseBlip:Remove()
    grocery.pulseBlip = nil
end)

netEventMod:OnNet("groceries:setClerkState", function(groceryId, state, robberSrc, weapon)
    m.GetGroceryById(groceryId):SetClerkState(state, false, robberSrc, weapon)
end)
