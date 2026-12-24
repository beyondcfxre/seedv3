--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local target = Modules.Get('target')

m:OnStart(function()
    local function takeBackBmx(bmxEntity)
        local bmxNetId = NetworkGetNetworkIdFromEntity(bmxEntity)

        m:EmitServerCb('bmx:takeBack', function(success)
            if not success then
                return
            end

            local dict <const> = 'random@domestic'
            local freeAnimDict = GAME.RequestAnimDict(dict)

            GAME.StartPedSequenceTask(CPlayer().Ped, function(sequenceId)
                TaskTurnPedToFaceEntity(sequenceId, bmxEntity, 0)
                TaskPlayAnim(sequenceId, dict, 'pickup_low', 8.0, -8.0, -1, rageE.AF.UPPERBODY)
            end, 1)

            freeAnimDict()
            GAME.Notification(i18n('items_bmx_stored'))
        end, bmxNetId)
    end

    target.Model(`bmx`, { distance = 2.0 })
        :AddOption(i18n('store'), 'bike')
        :ShowWhen(function(ctx)
            return NetworkGetEntityIsNetworked(ctx.entity)
        end)
        :on('select', function(ctx)
            takeBackBmx(ctx.entity)
        end)
end)