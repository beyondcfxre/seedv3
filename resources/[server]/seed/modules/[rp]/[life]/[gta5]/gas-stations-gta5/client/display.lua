--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gas-stations-gta5')
local CFG = m:CFG()
local Fuel = m.Fuel

local MAX_DISPLAYS <const> = 3
local TEXTURE_W <const> = 512
local TEXTURE_H <const> = 256

local UPDATE_MS <const> = 150
local RESEND_MS <const> = 1000
local HYSTERESIS <const> = 3.0
local FADE <const> = 3.0

local IDLE_MS <const> = 250

local flows = {}

local displays = 0

local running = false

local function closeDisplay(flow)
    if flow.dui then
        flow.dui:Remove()
        flow.dui = nil
        displays = displays - 1
    end
end

local function openDisplay(flow)
    if flow.dui or flow.opening or displays >= MAX_DISPLAYS then
        return
    end

    flow.opening = true
    displays = displays + 1

    m:Thread(function()
        local url <const> = m:GetCfxNuiPath('ui/index.html')

        IO.Debug(('[gas-stations-gta5] opening the screen of a pump: %s'):format(url))

        local dui <const> = SEED.Classes.Dui({ url = url, width = TEXTURE_W, height = TEXTURE_H, pool = 'gas_pump' })

        flow.opening = false

        if not dui or flow.closed then
            displays = displays - 1

            if dui then
                dui:Remove()
            end

            return
        end

        flow.dui, flow.sentAt, flow.sentKey, flow.resentAt = dui, 0, nil, 0
    end)
end

local function litersOf(flow)
    if not flow.flowing then
        return flow.liters
    end

    return math.floor(math.min(flow.rate * (GetGameTimer() - flow.startedAt) / 1000.0, flow.limit) * 10) / 10
end

local function poly(dui, a, b, c, alpha)
    DrawTexturedPoly(a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3], 255, 255, 255, alpha, dui.dictName, dui.txtName, a[4], a[5], 0.0, b[4], b[5], 0.0, c[4], c[5], 0.0)
end

local function drawScreen(dui, center, facing, width, height, alpha)
    local rightX <const>, rightY <const> = -facing.y * width / 2, facing.x * width / 2
    local halfHeight <const> = height / 2

    local bottomLeft <const> = { center.x - rightX, center.y - rightY, center.z - halfHeight, 0.0, 1.0 }
    local bottomRight <const> = { center.x + rightX, center.y + rightY, center.z - halfHeight, 1.0, 1.0 }
    local topRight <const> = { center.x + rightX, center.y + rightY, center.z + halfHeight, 1.0, 0.0 }
    local topLeft <const> = { center.x - rightX, center.y - rightY, center.z + halfHeight, 0.0, 0.0 }

    poly(dui, bottomLeft, bottomRight, topRight, alpha)
    poly(dui, bottomLeft, topRight, topLeft, alpha)
    poly(dui, bottomLeft, topRight, bottomRight, alpha)
    poly(dui, bottomLeft, topLeft, topRight, alpha)
end

local function drawFlow(flow)
    local pump <const> = m.FindPump(flow.pump)

    if not pump or not DoesEntityExist(pump.entity) then
        closeDisplay(flow)

        return false
    end

    local display <const> = CFG.PumpDisplay
    local center <const>, facing <const>, size <const> = m.GetPumpScreen(pump, flow.side)
    local distance <const> = #(CPlayer().Coords - center)

    if distance > display.range + HYSTERESIS then
        closeDisplay(flow)

        return false
    end

    if not flow.dui then
        if distance <= display.range then
            openDisplay(flow)
        end

        return false
    end

    local now <const> = GetGameTimer()

    if now - flow.sentAt >= UPDATE_MS then
        flow.sentAt = now

        local liters <const> = litersOf(flow)
        local amount <const> = Fuel.Cost(liters, flow.price)
        local key <const> = ('%d:%d'):format(math.floor(liters * 10), amount)

        if key ~= flow.sentKey or now - flow.resentAt >= RESEND_MS then
            flow.sentKey, flow.resentAt = key, now

            flow.dui:SendMessage({
                action = 'set',
                liters = liters,
                amount = amount,
                labels = { price = i18n('layouts.words.price'), fuel = i18n('fuel') }
            })
        end
    end

    local alpha <const> = math.floor(255 * math.min(1.0, math.max(0.0, (display.range - distance) / FADE + 1.0)))

    if alpha > 0 then
        drawScreen(flow.dui, center, facing, size.width, size.height, alpha)
    end

    return true
end

local function run()
    if running then
        return
    end

    running = true

    m:Thread(function()
        while next(flows) do
            local drawing = false

            for _, flow in pairs(flows) do
                if drawFlow(flow) then
                    drawing = true
                end
            end

            Wait(drawing and 0 or IDLE_MS)
        end

        running = false
    end)
end

local function drop(key)
    local flow <const> = flows[key]

    if flow then
        flow.closed = true
        closeDisplay(flow)
        flows[key] = nil
    end
end

function m.OnFuelFlow(d)
    if d.closed then
        local ended <const> = flows[d.key]

        if d.ripped and ended then
            m.PlayRip(ended, d.veh)
        end

        drop(d.key)

        return
    end

    local flow <const> = flows[d.key]

    if flow and flow.id == d.id then
        if flow.flowing and not d.flowing then
            flow.flowing, flow.liters = false, d.liters
        end

        return
    end

    drop(d.key)

    flows[d.key] = {
        id = d.id,
        pump = d.pump,
        side = d.side,
        startedAt = GetGameTimer() - d.elapsed,
        price = d.price,
        rate = d.rate,
        limit = d.limit,
        flowing = d.flowing,
        liters = d.liters,
        sentAt = 0
    }

    run()
end

m:OnNet('fuelFlow', m.OnFuelFlow)

if DEV then
    RegisterCommand('pumpscreen', function()
        local pump <const> = m.GetNearestPump(CPlayer().Coords)

        if not pump then
            IO.Warn('[gas-stations-gta5] no pump near you')
            return
        end

        if flows[Fuel.SlotKey(pump.coords, 1)] then
            drop(Fuel.SlotKey(pump.coords, 1))
            drop(Fuel.SlotKey(pump.coords, 2))

            return
        end

        for side = 1, 2 do
            m.OnFuelFlow({ key = Fuel.SlotKey(pump.coords, side), pump = pump.coords, side = side, id = GetGameTimer() + side, elapsed = 0, price = 20, rate = 2.857, limit = 65.0, flowing = true, liters = 0.0 })
        end
    end, false)
end

m:OnStop(function()
    for key in pairs(flows) do
        drop(key)
    end
end)
