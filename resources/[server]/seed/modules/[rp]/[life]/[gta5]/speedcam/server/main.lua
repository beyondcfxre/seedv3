--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('speedcam')
local CFG = m:CFG()

local SPEED_TOLERANCE <const> = 15.0

local lastFlash = {}

local function cameraOf(id)
    local editor = Modules.Get('world-editor')
    local node = editor and type(id) == 'string' and editor.GetNode(id)

    if not node or node.nodeType ~= 'speedcams' or node.nodeDisabled then
        return nil
    end

    return node
end

local function cameraCoords(node)
    local prop = type(node.prop) == 'table' and node.prop or nil
    local c = prop and prop.coords

    if type(c) == 'table' or type(c) == 'vector3' or type(c) == 'vector4' then
        return vector3(c.x + 0.0, c.y + 0.0, c.z + 0.0)
    end

    return nil
end

local function isAuthorized(player)
    local jb = Modules.Get('jobsbuilder')

    if not jb or not jb.GetPlayerJobOfSchema then
        return false
    end

    for _, schema in ipairs(CFG.AuthorizedSchemas or {}) do
        if jb.GetPlayerJobOfSchema(player, schema, true) then
            return true
        end
    end

    return false
end

local function priceFor(overspeed)
    local bills = CFG.FlashSpeedingBills or {}

    for _, bill in ipairs(bills) do
        if overspeed <= bill.max then
            return bill.price
        end
    end

    return bills[#bills] and bills[#bills].price or 0
end

m:OnNet('flash', function(playerId, cameraId, overspeed)
    local player = SEED.GetPlayer(playerId)
    local node = cameraOf(cameraId)
    local coords = node and cameraCoords(node)

    if not player or not coords then
        return
    end

    local ped = GetPlayerPed(playerId)
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped then
        return
    end

    if #(GetEntityCoords(ped) - coords) > (CFG.MinDistance or 100.0) + 20.0 then
        return
    end

    local limit = tonumber(node.speed) or 0
    local speed = GetEntitySpeed(vehicle) * 3.6

    if limit <= 0 or speed + SPEED_TOLERANCE < limit then
        return
    end

    local key = ('%d:%s'):format(playerId, cameraId)

    if lastFlash[key] and GetGameTimer() - lastFlash[key] < (CFG.DelayBetweenFlash or 15000) then
        return
    end

    lastFlash[key] = GetGameTimer()

    if isAuthorized(player) then
        return
    end

    overspeed = math.max(1, math.floor(math.max(tonumber(overspeed) or 0, speed - limit)))

    local price = priceFor(overspeed)
    local billing = Modules.Get('billing-gta5')

    if price <= 0 or not billing or not billing.SendPermanentBill then
        return
    end

    local society = node.society and SEED.FindSociety and SEED.FindSociety(node.society)

    billing.SendPermanentBill(player, {
        societyId = node.society,
        societyName = society and society.GetDisplayedName and society:GetDisplayedName() or 'Radar automatique',
        societyLogoUrl = society and society.settings and society.settings.logoUrl or '',
        schemaName = 'police',
        authorName = 'Radar automatique',
        items = {
            { label = ('Exc\195\168s de vitesse (+%d km/h, limite %d)'):format(overspeed, limit), quantity = 1, unitPrice = price }
        },
        location = { x = coords.x, y = coords.y, z = coords.z }
    })
end)

AddEventHandler('playerDropped', function()
    local prefix = ('%d:'):format(source)

    for key in pairs(lastFlash) do
        if key:sub(1, #prefix) == prefix then
            lastFlash[key] = nil
        end
    end
end)
