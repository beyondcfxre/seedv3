--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

if not IS_GTA5 then
    return
end

local audio = Modules.Get('audio')

local inventory = Modules.Get('inventory')

local function paint(vehicle, uniqueId)
    local vehicleNetId = NetworkGetNetworkIdFromEntity(vehicle)
    local done = promise.new()

    m:TriggerServerCallback('chameleonSprayUsing', function(errCode)
        if errCode then
            if errCode == 0x1 then
                GAME.Notification(i18nU('chameleon_spray_not_owner'))
            elseif errCode == 0x2 then
                GAME.Notification(i18nU('chameleon_spray_not_in_inventory'))
            elseif errCode == 0x3 then
                GAME.Notification(i18nU('chameleon_spray_already_using'))
            end

            done:resolve(false)

            return
        end

        inventory.ReleaseHandProp()

        local animDict, animName = 'anim@amb@business@weed@weed_inspecting_lo_med_hi@', 'weed_spraybottle_stand_spraying_01_inspector'
        local freeDict = GAME.RequestAnimDict(animDict)
        TaskPlayAnim(CPlayer().Ped, animDict, animName, 1.0, 1.0, -1, 16, 0.0, false, false, false)
        freeDict()

        Wait(13000)

        StopAnimTask(CPlayer().Ped, animDict, animName, -4.0)
        m:EmitServer('chameleonSprayUsed', uniqueId, vehicleNetId)
        done:resolve(true)
    end, uniqueId, vehicleNetId)

    return Citizen.Await(done)
end

m:OnStart(function()
    inventory.RegisterHandContext('chameleon-spray', function(uniqueId)
        return {
            label = i18n("repaint"),
            targets = 'vehicle',
            distance = 2.5,
            canTarget = function(vehicle)
                return NetworkGetEntityIsNetworked(vehicle)
            end,
            onInteract = function(vehicle)
                return paint(vehicle, uniqueId)
            end
        }
    end)
end)

local SpraySoundIID = IID.NewFactory(1, 10)

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `chameleon_spray` then return end

    local soundCoords = GetEntityCoords(netAttachedEntity.handle)
    local soundId = ('chameleon_spray:%u'):format(SpraySoundIID:NextId())
    audio.CPlayUrlPos(soundId, ('%s/sounds/spray.ogg'):format(m:GetCfxNuiPath()), E.SoundTypes.EFFECT, 0.2, soundCoords, false, nil, 8.0)
    audio.Distance(soundId, 3.0)
end)