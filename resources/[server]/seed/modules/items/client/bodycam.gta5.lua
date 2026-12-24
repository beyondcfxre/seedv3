--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local ui = Modules.Get('ui')

local function waitForVueUi()
    while not ui.IsReady() or not ui.vueUi do
        Wait(0)
    end
end

m:OnNet('bodycam:start', function(url, secret)
    waitForVueUi()
    ui.vueUi:SendMessage({ action = 'gameView_startIntake', url = url, secret = secret })
end)

m:OnNet('bodycam:stop', function()
    waitForVueUi()
    ui.vueUi:SendMessage({ action = 'gameView_stopIntake' })
end)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `bodycam_prop` or netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then
        return
    end

    local prop = netAttachedEntity.handle
    local ped = netAttachedEntity.toEntity

    m:Thread(function()
        while DoesEntityExist(prop) do
            local firstPerson = GetCamViewModeForContext(GetCamActiveViewModeContext()) == rageE.CamViewMode.FIRST_PERSON
            SetEntityVisible(prop, not firstPerson and IsEntityVisible(ped), false)
            SetEntityAlpha(prop, GetEntityAlpha(ped), false)

            Wait(0)
        end
    end)
end)

m:OnStart(function()
    CreateThread(function()
        waitForVueUi()

        ui.vueUi:on('message', function(data, cb)
            if data?.action ~= 'gameView_intakeState' then
                return
            end

            if not data.active then
                m:EmitServer('bodycam:ended', data.ok == true, data.error)
            end

            cb({})
        end)
    end)
end)
