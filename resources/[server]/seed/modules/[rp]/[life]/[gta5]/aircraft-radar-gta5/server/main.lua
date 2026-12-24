--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('aircraft-radar-gta5')
local CFG = m:CFG()

local watchers = {}
local authorized = {}

local function indexModels()
    table.wipe(authorized)

    for _, name in ipairs(CFG.AuthorizedModels or {}) do
        authorized[GetHashKey(name)] = true
    end
end

local function vehicleOf(playerId)
    local ped = GetPlayerPed(playerId)
    local vehicle = ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0

    return vehicle ~= 0 and vehicle or nil
end

local function aircraftType(vehicle)
    local kind = GetVehicleType(vehicle)

    if kind == 'heli' then
        return 'helicopter'
    elseif kind == 'plane' then
        return 'plane'
    end

    return nil
end

m:OnNet('aircraft-radar:toggle', function(playerId, show)
    if not show then
        watchers[playerId] = nil
        return
    end

    local vehicle = vehicleOf(playerId)

    if vehicle and authorized[GetEntityModel(vehicle)] then
        watchers[playerId] = true
    end
end)

m:OnNet('aircraft-radar:setImmatriculation', function(playerId, immatriculation)
    local vehicle = vehicleOf(playerId)

    if not vehicle or not aircraftType(vehicle) or GetPedInVehicleSeat(vehicle, -1) ~= GetPlayerPed(playerId) then
        return
    end

    if type(immatriculation) ~= 'string' or not immatriculation:match('^%w%w%w%w$') then
        return
    end

    Entity(vehicle).state:set('aircraftImmat', immatriculation:upper(), true)

    local player = SEED.GetPlayer(playerId)

    if player then
        player:Notify(('Identifiant de l\'appareil : ~b~%s'):format(immatriculation:upper()))
    end
end)

local function scan(origin, own)
    local list = {}
    local range = CFG.DetectionRange or 2000

    for _, vehicle in ipairs(GetAllVehicles()) do
        local kind = vehicle ~= own and aircraftType(vehicle)

        if kind then
            local coords = GetEntityCoords(vehicle)

            if #(vector2(coords.x, coords.y) - vector2(origin.x, origin.y)) <= range and not Entity(vehicle).state.aircraftRadarMuted then
                local plate = GetVehicleNumberPlateText(vehicle) or ''

                list[#list + 1] = {
                    id = NetworkGetNetworkIdFromEntity(vehicle),
                    immatriculation = Entity(vehicle).state.aircraftImmat or plate:gsub('%s', ''):sub(1, 4),
                    type = kind,
                    position = { x = coords.x, y = coords.y, z = coords.z },
                    heading = GetEntityHeading(vehicle)
                }
            end
        end
    end

    return list
end

m:OnStart(function()
    indexModels()

    m:Thread(function()
        while true do
            Wait(CFG.UpdateInterval or 1000)

            for playerId in pairs(watchers) do
                local vehicle = GetPlayerName(playerId) and vehicleOf(playerId)

                if not vehicle or not authorized[GetEntityModel(vehicle)] then
                    watchers[playerId] = nil
                else
                    m:EmitClient('aircraft-radar:updateData', playerId, scan(GetEntityCoords(vehicle), vehicle))
                end
            end
        end
    end)
end)

m:On('settingsChanged', indexModels)

AddEventHandler('playerDropped', function()
    watchers[source] = nil
end)
