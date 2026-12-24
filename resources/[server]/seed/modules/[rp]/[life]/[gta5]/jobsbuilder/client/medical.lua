--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

function m.MakeHealTargetPlayer(schema, eventName)
    local CFG = schema:Get('cfg')
    local schemaName = schema.name

    return function(targetPlayer, jobId, serviceType)
        local targetPed = GetPlayerPed(targetPlayer)

        if GetEntityMaxHealth(targetPed) == GetEntityHealth(targetPed) then
            GAME.AdvancedNotification(i18nU(schemaName), i18nU('message'), i18nU('player_not_injured'), 'CHAR_CALL911', 1)
            return
        end

        local targetPlayerServerId = GetPlayerServerId(targetPlayer)

        local p = promise.new()
        m:EmitServerCb(eventName, function(err)
            p:resolve(err)
        end, jobId, targetPlayerServerId, serviceType)
        local err = Citizen.Await(p)

        if err then
            local errorLabel = schema.Errors[err]

            if errorLabel then
                GAME.AdvancedNotification(i18nU(schemaName), i18nU('message'), i18nU(errorLabel), 'CHAR_CALL911', 1)
            end

            return
        end

        local playerPed = CPlayer().Ped
        TaskStartScenarioInPlace(playerPed, 'CODE_HUMAN_MEDIC_TEND_TO_DEAD', CFG.TimeOfAnimation, true)

        local endTime = GetGameTimer() + CFG.TimeOfAnimation
        while GetGameTimer() < endTime do
            if #(GetEntityCoords(playerPed) - GetEntityCoords(targetPed)) > 3.0 then
                ClearPedTasks(playerPed)
                return
            end

            Wait(0)
        end

        ClearPedTasks(playerPed)

        print(("Vous avez soigné l'id %s"):format(targetPlayerServerId))
    end
end
