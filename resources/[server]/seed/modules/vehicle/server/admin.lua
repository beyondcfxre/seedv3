--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('vehicle')
if not m then
    return
end

local MAX_PRICE <const> = 1.0e12
local MAX_MODEL_LENGTH <const> = 64
local MAX_CATEGORY_LENGTH <const> = 40

local function canManage(player)
    return player:HasPermission('manage_vehicles') or player:HasPermission('admin')
end

local function validModel(model)
    if type(model) ~= 'string' then
        return nil
    end

    model = model:lower():gsub('%s+', '')

    if model == '' or #model > MAX_MODEL_LENGTH then
        return nil
    end

    return model
end

m:OnNetCb('admin:editVehiclePrice', function(playerId, reply, model, price)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(0x5)
    end

    model = validModel(model)
    price = tonumber(price)

    if not model or not price or price < 0 or price > MAX_PRICE then
        return reply(0x1)
    end

    m.Repository.SetModelSettings(model, { price = math.floor(price) })

    reply(nil)
end)

m:OnNetCb('admin:editVehicleCategory', function(playerId, reply, model, category)
    local player = SEED.GetPlayer(playerId)

    if not player or not canManage(player) then
        return reply(0x5)
    end

    model = validModel(model)

    if not model then
        return reply(0x1)
    end

    if category ~= nil then
        if type(category) ~= 'string' or category == '' or #category > MAX_CATEGORY_LENGTH then
            return reply(0x1)
        end
    end

    m.Repository.SetModelSettings(model, { category = category })

    reply(nil)
end)

m:OnNetCb('getVehiclesSettings', function(playerId, reply)
    local payload = {}

    for model, settings in pairs(m.Settings.models) do
        payload[ujoaat(model)] = {
            price = settings.price or 0,
            category = settings.category,
        }
    end

    reply(payload)
end)

function m.GetVehiclePrice(model)
    return m.Repository.GetFactoryPrice(model)
end

function m.GetVehicleCategory(model)
    return m.Repository.GetCategory(model)
end
