local m = iAm('dj-gta5')

local audio = Modules.Get('audio')

local music = Modules.Get('music-gta5')

local vehicleRadioSounds = {}

function m.OpenVehicleRadioMenu(parentMenu, vehicleNetId)
    m.LoadDjMenu(vehicleNetId, 'VEHICLE_RADIO', nil, parentMenu)
end

m:OnStart(function()
    music.RegisterCastTarget('VEHICLE_RADIO', {
        label = i18n('dj_vehicle_radio'),
        icon = 'car',
        list = function()
            local player = CPlayer()
            local vehicle = player.Vehicle

            if not player.InVehicle or not NetworkGetEntityIsNetworked(vehicle) then
                return {}
            end

            return { {
                id = NetworkGetNetworkIdFromEntity(vehicle),
                label = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))),
                subtitle = Utils.String.Trim(GetVehicleNumberPlateText(vehicle) or '')
            } }
        end,
        play = m.CastPlay('VEHICLE_RADIO'),
        stop = function(targetId)
            m:EmitServer('stopVehicleRadio', targetId)
        end,
        inRange = function(targetId)
            if math.type(targetId) ~= 'integer' then
                return false
            end

            if not NetworkDoesNetworkIdExist(targetId) then
                return false
            end

            local vehicle = NetworkGetEntityFromNetworkId(targetId)

            return vehicle ~= 0 and DoesEntityExist(vehicle)
                and #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(vehicle)) <= m.VehicleRadioLinkRange
        end
    })
end)

AddStateBagChangeHandler('radioSound', '', function(bagName, key, value, reserved, replicated)
    if replicated then return end

    local entity = GetEntityFromStateBagName(bagName)
    if entity == 0 then
        return
    end

    if not value then
        if vehicleRadioSounds[entity] then
            vehicleRadioSounds[entity]:Destroy()
        end

        return
    end

    local sound = vehicleRadioSounds[entity]
    if sound then
        sound:SetVolume(value.volume)
        return
    end

    sound = audio.CreateSound(value.id, value.url, E.SoundTypes.MUSIC, {
        volume = value.volume,
        distance = m.VehicleRadioLinkRange,
        loop = false
    })

    sound:once('destroyed', function()
        vehicleRadioSounds[entity] = nil
    end)

    sound:Play(GetEntityCoords(entity), value.initiatorId, CPlayer().RoutingBucket, SEED.GetSvTime() - value.startTimestamp)

    GAME.TrackEntityDeletion(entity, function()
        if vehicleRadioSounds[entity] then
            vehicleRadioSounds[entity]:Destroy()
        end
    end)

    vehicleRadioSounds[entity] = sound
end)

m:Thread(function()
    while true do
        local playerVehicle = CPlayer().Vehicle

        for vehicle, sound in pairs(vehicleRadioSounds) do
            local isInVehicle = playerVehicle == vehicle
            local isDynamic = sound:IsDynamic()

            if isInVehicle and isDynamic then
                sound:SetCoords(nil)
            elseif not isInVehicle and not isDynamic then
                sound:SetCoords(GetEntityCoords(vehicle))
            elseif not isInVehicle and GetEntitySpeed(vehicle) > 0 then
                sound:SetCoords(GetEntityCoords(vehicle))
            end
        end

        Wait(100)
    end
end)
