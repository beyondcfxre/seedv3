--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('mechanic')

local SCHEMA <const> = 'mechanic'

local function cfg()
    return s:Get('cfg') or {}
end

local function vehicleMod()
    return Modules.Get('vehicle')
end

local function societyMod()
    return Modules.Get('society')
end

local function mechanicOf(playerId, jobId)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return nil
    end

    local entry, society = m.CheckJob(player, jobId, SCHEMA, true)

    if not entry then
        return nil
    end

    return player, entry, society
end

local function vehicleNear(playerId, netId, maxDistance)
    local entity = tonumber(netId) and NetworkGetEntityFromNetworkId(tonumber(netId)) or 0

    if entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 2 then
        return nil
    end

    if #(GetEntityCoords(entity) - m.PlayerCoords(playerId)) > (maxDistance or 8.0) then
        return nil
    end

    return entity
end

local applyNonce = 0

local function applyProps(entity, props)
    applyNonce = applyNonce + 1
    props._n = applyNonce
    Entity(entity).state:set('props', props, true)
end

local REPAIRS <const> = {
    Engine = { price = 'RepairEnginePrice', duration = 'RepairEngineDuration', props = function()
        return { engineHealth = 1000.0 }
    end },
    Appearance = { price = 'RepairAppearancePrice', duration = 'RepairAppearanceDuration', props = function()
        return { bodyHealth = 1000.0, meta = { setFixedOnlyDecoratives = true, setDeformationFixed = true, removeDecalsFromVehicle = true } }
    end },
    Tires = { price = 'RepairTiresPrice', duration = 'RepairTiresDuration', props = function()
        return { meta = { setTyreFixed = { 0, 1, 2, 3, 4, 5, 6, 7 } } }
    end },
    Service = { price = 'ServicePrice', duration = 'ServiceDuration', props = nil },
}

local pendingRepairs = {}

for kind, def in pairs(REPAIRS) do
    local startName = kind == 'Service' and 'mechanic:startService' or ('mechanic:start%sRepair'):format(kind)
    local endName = kind == 'Service' and 'mechanic:endService' or ('mechanic:end%sRepair'):format(kind)

    m:OnNetCb(startName, function(playerId, reply, netId, jobId)
        local player = mechanicOf(playerId, jobId)
        if not player then
            return reply('needs_to_be_in_duty')
        end

        if not vehicleNear(playerId, netId, 6.0) then
            return reply('generic_error')
        end

        local price = tonumber(cfg()[def.price]) or 0
        local society = societyMod()

        if price > 0 and society and society.RemoveTreasury and not society.RemoveTreasury(jobId, price, 'mechanic_parts') then
            return reply('error_no_society_money')
        end

        local duration = tonumber(cfg()[def.duration]) or 0
        pendingRepairs[playerId] = { kind = kind, netId = tonumber(netId), societyId = jobId, readyAt = GetGameTimer() + math.floor(duration * 0.8) }

        reply(nil)
    end)

    m:OnNet(endName, function(playerId, netId)
        local pending = pendingRepairs[playerId]
        pendingRepairs[playerId] = nil

        if not pending or pending.kind ~= kind or pending.netId ~= tonumber(netId) or GetGameTimer() < pending.readyAt then
            return
        end

        local entity = vehicleNear(playerId, netId, 8.0)
        if not entity then
            return
        end

        if def.props then
            applyProps(entity, def.props())
        end

        local mod = vehicleMod()
        local owned = mod and mod.GetOwnedFromNetId and mod.GetOwnedFromNetId(tonumber(netId))

        if owned then
            if kind == 'Service' then
                owned.serviceMileage = owned.mileage or 0
            elseif kind == 'Appearance' then
                owned.damages = {}
            end

            mod.Repository.Save(owned)
        end
    end)
end

m:OnNet('mechanic:cleanVehicle', function(playerId, netId)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return
    end

    local entity = vehicleNear(playerId, netId, 6.0)
    if entity then
        applyProps(entity, { dirtLevel = 0.0 })
    end
end)

m:OnNetCb('mechanic:getMileage', function(playerId, reply, netId)
    local mod = vehicleMod()
    local owned = mod and mod.GetOwnedFromNetId and mod.GetOwnedFromNetId(tonumber(netId))

    if not owned then
        return reply(nil)
    end

    reply(tonumber(owned.mileage) or 0, tonumber(owned.serviceMileage) or 0)
end)

m:OnNetCb('mechanic:impoundVehicle', function(playerId, reply, netId)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return reply(0x1)
    end

    local entity = vehicleNear(playerId, netId, 6.0)
    if not entity then
        return reply(0x1)
    end

    local garages = Modules.Get('garages-gta5')

    if garages and garages.ImpoundVehicle and garages.ImpoundVehicle(tonumber(netId)) then
        return reply(nil)
    end

    DeleteEntity(entity)
    reply(nil)
end)

local function flatbedConfig(entity)
    local model = GetEntityModel(entity)
    local found = s.GetFlatbedConfig and s.GetFlatbedConfig(model)

    if found then
        return found
    end

    for key, flatbed in pairs(cfg().FlatbedModels or {}) do
        if type(flatbed) == 'table' and (key == model or (type(key) == 'string' and joaat(key) == model)) then
            return flatbed
        end
    end

    return nil
end

m:OnNet('mechanic:towVehicle', function(playerId, netId, flatbedNetId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return
    end

    local vehicle = vehicleNear(playerId, netId, 8.0)
    local flatbed = tonumber(flatbedNetId) and NetworkGetEntityFromNetworkId(tonumber(flatbedNetId)) or 0

    if not vehicle or flatbed == 0 or not DoesEntityExist(flatbed) or flatbed == vehicle then
        return
    end

    local cfgFlatbed = flatbedConfig(flatbed)

    if not cfgFlatbed or Entity(flatbed).state.attachedVehicleNet or Entity(vehicle).state.towedBy then
        return player:Notify(i18n('no_close_flatbed'))
    end

    if #(GetEntityCoords(flatbed) - GetEntityCoords(vehicle)) > (cfgFlatbed.allowedDistance or 10) + 2.0 then
        return player:Notify(i18n('no_close_flatbed'))
    end

    for seat = -1, 6 do
        if GetPedInVehicleSeat(vehicle, seat) ~= 0 then
            return player:Notify(i18n('generic_error'))
        end
    end

    local offset = cfgFlatbed.attachOffset or {}

    Entity(flatbed).state:set('attachedVehicleNet', tonumber(netId), true)
    Entity(vehicle).state:set('towedBy', {
        flatbed = tonumber(flatbedNetId),
        bone = cfgFlatbed.attachBone or 0,
        x = offset.x or 0.0, y = offset.y or 0.0, z = offset.z or 0.0,
    }, true)
end)

m:OnNet('mechanic:removeVehicleFromFlatbed', function(playerId, flatbedNetId)
    local player = SEED.GetPlayer(playerId)
    local flatbed = tonumber(flatbedNetId) and NetworkGetEntityFromNetworkId(tonumber(flatbedNetId)) or 0

    if not player or flatbed == 0 or not DoesEntityExist(flatbed) then
        return
    end

    if not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return
    end

    if #(GetEntityCoords(GetPlayerPed(playerId)) - GetEntityCoords(flatbed)) > 12.0 then
        return
    end

    local towedNet = Entity(flatbed).state.attachedVehicleNet
    local towed = towedNet and NetworkGetEntityFromNetworkId(towedNet) or 0

    Entity(flatbed).state:set('attachedVehicleNet', nil, true)

    if towed ~= 0 and DoesEntityExist(towed) then
        Entity(towed).state:set('towedBy', false, true)
    end
end)

local kitUsers = {}

m:OnNetCb('mechanic:consumeRepairKit', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    local inventory = Modules.Get('inventory')

    if not player or not inventory or not player:HasItem('repairkit', 1) then
        return reply(false)
    end

    if inventory.RemoveItemFromCharacter(player, 'repairkit', 1) == false then
        return reply(false)
    end

    kitUsers[playerId] = GetGameTimer() + math.floor((tonumber(cfg().RepairDuration) or 0) * 0.8)
    reply(true)
end)

m:OnNet('mechanic:usedRepairKit', function(playerId, netId)
    local readyAt = kitUsers[playerId]
    kitUsers[playerId] = nil

    if not readyAt or GetGameTimer() < readyAt then
        return
    end

    local entity = vehicleNear(playerId, netId, 6.0)
    if entity then
        applyProps(entity, { engineHealth = 1000.0, bodyHealth = 1000.0, meta = { setFixed = true, setDeformationFixed = true } })
    end
end)

local customizing = {}

local function vehicleValue(owned)
    local mod = vehicleMod()
    local value = tonumber(owned.price) or 0

    if value <= 0 and mod and mod.Repository and mod.Repository.GetFactoryPrice then
        value = tonumber(mod.Repository.GetFactoryPrice(owned.model)) or 0
    end

    return value > 0 and value or 50000
end

m:OnNetCb('mechanic:startedCustomizing', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    if not player or not m.GetPlayerJobOfSchema(player, SCHEMA, true) then
        return reply(nil)
    end

    local entity = GetVehiclePedIsIn(GetPlayerPed(playerId), false)
    if entity == 0 then
        return reply(nil)
    end

    local netId = NetworkGetNetworkIdFromEntity(entity)
    local mod = vehicleMod()
    local owned = mod and mod.GetOwnedFromNetId and mod.GetOwnedFromNetId(netId)

    if not owned then
        return reply(nil)
    end

    owned.props = owned.props or {}
    owned.props.mods = owned.props.mods or {}
    owned.props.extras = owned.props.extras or {}
    owned.props.neonEnabled = owned.props.neonEnabled or {}

    local value = vehicleValue(owned)
    customizing[playerId] = { netId = netId, vehicleId = owned.id, value = value }

    local props = Utils.Table.DeepClone(owned.props)
    props.originalPlate = owned.originalPlate or props.originalPlate
    props.biometricLock = owned.biometricLock == true

    reply(value, props)
end)

m:OnNet('mechanic:stoppedCustomizing', function(playerId)
    customizing[playerId] = nil
end)

local PERF_MODS <const> = { [11] = true, [12] = true, [13] = true, [15] = true, [16] = true }

local function pctOf(value, percentage)
    return math.floor((value * (tonumber(percentage) or 0)) / 100)
end

local function priceOf(item, value)
    local c = cfg()
    local basic = c.BasicPrices or {}
    local op = item.op

    if op == 'paint' then
        return math.max(0, s.GetColorPrice and s.GetColorPrice(item.value) or 0)
    elseif op == 'customColor' then
        return tonumber(basic[item.name]) or 0
    elseif op == 'mod' then
        local modType = tonumber(item.name)

        if modType == 18 then
            local percentages = s.GetModPricePercentages and s.GetModPricePercentages(18) or {}
            return item.value == true and pctOf(value, percentages[2]) or 0
        end

        if PERF_MODS[modType] then
            local percentages = s.GetModPricePercentages and s.GetModPricePercentages(modType) or {}
            return pctOf(value, percentages[(tonumber(item.value) or -1) + 2])
        end

        local extra = s.GetExtraMod and s.GetExtraMod(modType)
        return pctOf(value, extra and extra.pricePercentage or 1)
    elseif op == 'wheels' then
        local wheel = type(item.value) == 'table' and s.GetWheelType and s.GetWheelType(item.value.wheelType)
        return pctOf(value, wheel and wheel.pricePercentage or 2)
    elseif op == 'tyreSmokeColor' then
        return tonumber(basic.tyreSmokeColor) or 0
    elseif op == 'xenonColor' then
        local color = (c.XenonColors or {})[(tonumber(item.value) or 0) + 1]
        return color and tonumber(color.price) or 0
    elseif op == 'removeNeons' then
        return tonumber(c.NeonsRemovalPrice) or 0
    elseif op == 'neonColor' then
        local neon = (c.Neons or {})[tonumber(item.value) or 0]
        return neon and tonumber(neon.price) or 0
    elseif op == 'windowTint' then
        local tint = (c.WindowTints or {})[(tonumber(item.value) or 0) + 1]
        return tint and tonumber(tint.price) or 0
    elseif op == 'plateIndex' then
        return tonumber(basic.plateIndex) or 0
    elseif op == 'plate' then
        return tonumber(basic.plate) or 0
    elseif op == 'modLivery' then
        return tonumber(basic.modLivery) or 0
    elseif op == 'buyBiometricLock' then
        return tonumber(c.BiometricLockPrice) or 0
    elseif op == 'updateExtra' then
        return tonumber(c.ExtraPrice) or 0
    elseif op == 'installAntiLockpick' then
        local upgrade = (c.AntiLockpickUpgrades or {})[tonumber(item.level) or 0]
        return upgrade and s.GetAntiLockpickPrice and s.GetAntiLockpickPrice(upgrade, value) or 0
    end

    return 0
end

local function rgbOf(value)
    if type(value) == 'table' and tonumber(value[1]) and tonumber(value[2]) and tonumber(value[3]) then
        return { math.floor(tonumber(value[1])) % 256, math.floor(tonumber(value[2])) % 256, math.floor(tonumber(value[3])) % 256 }
    end

    return nil
end

local function isPlateTaken(plate, ownId)
    local mod = vehicleMod()

    for id, vehicle in pairs(mod and mod.Vehicles or {}) do
        if id ~= ownId and vehicle.plate and tostring(vehicle.plate):upper() == plate then
            return true
        end
    end

    return false
end

local function applyItem(owned, props, changed, item, state)
    local op = item.op
    local mods = props.mods

    local function setMod(modType, value)
        mods[tostring(modType)] = value
        changed.mods = changed.mods or {}
        changed.mods[tostring(modType)] = value
    end

    local function set(key, value)
        props[key] = value
        changed[key] = value
    end

    if op == 'paint' then
        if item.name ~= 'color1' and item.name ~= 'color2' and item.name ~= 'pearlescentColor' and item.name ~= 'wheelColor' and item.name ~= 'dashboardColor' and item.name ~= 'interiorColor' then
            return false
        end

        set(item.name, tonumber(item.value))

        if item.name == 'color1' then
            props.customColor1 = nil
            changed.clearCustomColor1 = true
        elseif item.name == 'color2' then
            props.customColor2 = nil
            changed.clearCustomColor2 = true
        end
    elseif op == 'customColor' then
        local rgb = rgbOf(item.value)
        if not rgb or (item.name ~= 'customColor1' and item.name ~= 'customColor2') then
            return false
        end

        set(item.name, rgb)
    elseif op == 'mod' then
        local modType = tonumber(item.name)
        if not modType or modType < 0 or modType > 49 then
            return false
        end

        setMod(modType, type(item.value) == 'boolean' and item.value or tonumber(item.value))
    elseif op == 'setDefaultWheels' then
        setMod(23, -1)
    elseif op == 'wheels' then
        if type(item.value) ~= 'table' then
            return false
        end

        set('wheels', tonumber(item.value.wheelType))
        setMod(23, tonumber(item.value.wheelIndex))
    elseif op == 'tyreSmokeColor' then
        local rgb = rgbOf(item.value)
        if not rgb then
            return false
        end

        setMod(20, true)
        set('tyreSmokeColor', rgb)
    elseif op == 'removeXenon' then
        setMod(22, false)
    elseif op == 'xenonColor' then
        setMod(22, true)
        set('xenonColor', tonumber(item.value))
    elseif op == 'removeNeons' then
        set('neonEnabled', { ['0'] = false, ['1'] = false, ['2'] = false, ['3'] = false })
    elseif op == 'neonColor' then
        local neon = (cfg().Neons or {})[tonumber(item.value) or 0]
        if not neon then
            return false
        end

        set('neonEnabled', { ['0'] = true, ['1'] = true, ['2'] = true, ['3'] = true })
        set('neonColor', { neon.r, neon.g, neon.b })
    elseif op == 'windowTint' then
        set('windowTint', tonumber(item.value))
    elseif op == 'removePlate' then
        if owned.originalPlate then
            owned.plate = owned.originalPlate
            set('plate', owned.originalPlate)
        end

        set('plateIndex', 0)
    elseif op == 'plateIndex' then
        set('plateIndex', tonumber(item.value))
    elseif op == 'plate' then
        local text = type(item.value) == 'string' and item.value:upper():gsub('[^%w ]', ''):sub(1, 8) or ''
        text = text:gsub('^%s+', ''):gsub('%s+$', '')

        if #text < 1 or isPlateTaken(text, owned.id) then
            state.plateError = true
            return false
        end

        owned.originalPlate = owned.originalPlate or owned.plate
        owned.plate = text
        set('plate', text)
    elseif op == 'removeLivery' then
        setMod(48, -1)
        set('modLivery', 0)
    elseif op == 'modLivery' then
        setMod(48, tonumber(item.value))
        set('modLivery', tonumber(item.value))
    elseif op == 'buyBiometricLock' then
        owned.biometricLock = true
    elseif op == 'updateExtra' then
        local extraId = tonumber(item.extraId)
        if not extraId or extraId < 0 or extraId > 12 then
            return false
        end

        props.extras[tostring(extraId)] = item.enable == true
        changed.extras = props.extras
    elseif op == 'installAntiLockpick' then
        local level = tonumber(item.level)
        if not level or level < 1 or level > 3 then
            return false
        end

        owned.antiLockpickLevel = level
        state.antiLockpickLevel = level
    else
        return false
    end

    return true
end

m:OnNetCb('mechanic:applyCart', function(playerId, reply, jobId, list, customerId, marginPercent, discountPercent)
    local player, _, society = mechanicOf(playerId, jobId)
    if not player then
        return reply('needs_to_be_in_duty')
    end

    local session = customizing[playerId]
    local mod = vehicleMod()
    local owned = session and mod and mod.Repository.Get(session.vehicleId)

    if not owned or type(list) ~= 'table' or #list == 0 or #list > 80 then
        return reply('generic_error')
    end

    local entity = session.netId and NetworkGetEntityFromNetworkId(session.netId) or 0
    if entity == 0 or not DoesEntityExist(entity) then
        return reply('generic_error')
    end

    local base = 0
    for i = 1, #list do
        if type(list[i]) ~= 'table' then
            return reply('generic_error')
        end

        base = base + priceOf(list[i], session.value)
    end

    marginPercent = math.max(0, math.min(100, tonumber(marginPercent) or 0))
    discountPercent = math.max(0, math.min(100, tonumber(discountPercent) or 0))

    local total = math.floor(base * (1 + marginPercent / 100) * (1 - discountPercent / 100))
    local customer = customerId and SEED.GetPlayer(tonumber(customerId)) or nil

    if customer and (customer.source == playerId or m.Distance(playerId, customer.source) > 12.0) then
        customer = nil
    end

    if not customer and base > 0 then
        local soc = societyMod()

        if not soc or not soc.RemoveTreasury or not soc.RemoveTreasury(jobId, base, 'mechanic_customization') then
            return reply('error_no_society_money')
        end
    end

    owned.props = owned.props or {}
    owned.props.mods = owned.props.mods or {}
    owned.props.extras = owned.props.extras or {}

    local changed, state = {}, {}

    for i = 1, #list do
        applyItem(owned, owned.props, changed, list[i], state)
    end

    if state.plateError then
        player:Notify('Cette plaque est invalide ou déjà prise : elle n\'a pas été changée.')
    end

    mod.Repository.Save(owned)

    if state.antiLockpickLevel then
        Entity(entity).state:set('antiLockpickLevel', state.antiLockpickLevel, true)
    end

    if changed.plate then
        Entity(entity).state:set('plate', changed.plate, true)
    end

    SetTimeout(1500, function()
        if DoesEntityExist(entity) then
            applyProps(entity, changed)
        end
    end)

    if customer and total > 0 then
        local billing = Modules.Get('billing-gta5')

        if billing and billing.SendPermanentBill and society then
            local lines = {}
            local byPage = {}

            for i = 1, #list do
                local page = s.GetBillPage and s.GetBillPage(list[i]) or 'mechanics'
                byPage[page] = (byPage[page] or 0) + priceOf(list[i], session.value)
            end

            local factor = base > 0 and total / base or 1

            for page, amount in pairs(byPage) do
                if amount > 0 then
                    lines[#lines + 1] = { label = page, quantity = 1, unitPrice = math.floor(amount * factor) }
                end
            end

            pcall(billing.SendPermanentBill, customer, {
                societyId = society.id,
                societyName = society.name,
                societyLogoUrl = society.logoUrl,
                schemaName = SCHEMA,
                items = lines,
                location = 'Atelier',
                authorName = m.FullName(player),
            })
        end
    end

    customizing[playerId] = nil
    reply(nil)
end)

local function isStaff(player)
    return player and (player:IsOwner() or player:HasPermission('access_admin_menu'))
end

m:OnNetCb('mechanic:adminGetVehicleProps', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)
    if not isStaff(player) then
        return reply(0x1)
    end

    local entity = GetVehiclePedIsIn(GetPlayerPed(playerId), false)
    local mod = vehicleMod()
    local owned = entity ~= 0 and mod and mod.GetOwnedFromNetId(NetworkGetNetworkIdFromEntity(entity))

    if not owned then
        return reply(0x1)
    end

    reply(nil, owned.props or {})
end)

m:OnNetCb('mechanic:adminSaveVehicleProps', function(playerId, reply, props, antiLockpickLevel)
    local player = SEED.GetPlayer(playerId)
    if not isStaff(player) or type(props) ~= 'table' then
        return reply(0x1)
    end

    local entity = GetVehiclePedIsIn(GetPlayerPed(playerId), false)
    local mod = vehicleMod()
    local owned = entity ~= 0 and mod and mod.GetOwnedFromNetId(NetworkGetNetworkIdFromEntity(entity))

    if not owned then
        return reply(0x1)
    end

    owned.props = props

    if tonumber(antiLockpickLevel) then
        owned.antiLockpickLevel = tonumber(antiLockpickLevel)
        Entity(entity).state:set('antiLockpickLevel', owned.antiLockpickLevel, true)
    end

    mod.Repository.Save(owned)
    reply(nil)
end)

m:OnNetCb('respawnVehiclePrevisualize', function(_, reply)
    reply(false)
end)

SEED.On('player:dropped', function(player)
    local id = player and player.source

    if id then
        pendingRepairs[id] = nil
        kitUsers[id] = nil
        customizing[id] = nil
    end
end)

IO.Info('jobsbuilder: mechanic server ready')
