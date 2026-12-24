--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('statistics')

if not m then
    return
end

local CFG = m:CFG() or {}
local GRID <const> = 100.0
local MAX_LAYERS <const> = 32

local pending = {}

local function hourOf(timestamp)
    return math.floor(timestamp / 3600) * 3600
end

local function binOf(coords)
    local x = math.floor(coords.x / GRID)
    local y = math.floor(coords.y / GRID)

    return ('%d:%d'):format(x, y)
end

function m.RecordHeat(player, layer, coords, amount)
    if CFG.Enabled == false or CFG.HeatEnabled == false or not player or not coords then
        return false
    end

    if type(coords) ~= 'vector3' then
        return false
    end

    if coords.x ~= coords.x or coords.y ~= coords.y or math.abs(coords.x) > 1e7 or math.abs(coords.y) > 1e7 then
        return false
    end

    layer = tostring(layer or 'movement'):sub(1, 32)
    amount = math.max(1, math.floor(tonumber(amount) or 1))

    if layer == '' then
        return false
    end

    local now = os.time()
    local hour = hourOf(now)
    local key = ('%d:%s'):format(hour, layer)
    local bucket = pending[key]

    if not bucket then
        bucket = { hour = hour, layer = layer, bins = {}, count = 0 }
        pending[key] = bucket

        local layers = 0
        for _ in pairs(pending) do
            layers = layers + 1
        end

        if layers > MAX_LAYERS * 4 then
            m.FlushHeat()
        end
    end

    local bin = binOf(coords)
    bucket.bins[bin] = (bucket.bins[bin] or 0) + amount
    bucket.count = bucket.count + amount

    return true
end

function m.FlushHeat()
    if not DB.IsReady() then
        return 0
    end

    local written = 0

    for key, bucket in pairs(pending) do
        local doc = {
            id = key,
            hour = bucket.hour,
            layer = bucket.layer,
            at = bucket.hour,
            bins = bucket.bins,
            count = bucket.count,
        }

        if DB.Set('stats_heat', key, doc) then
            pending[key] = nil
            written = written + 1
        end
    end

    return written
end

function m.GetHeat(layer, hours)
    local cutoff = os.time() - ((hours or 24) * 3600)
    local bins = {}

    for _, doc in pairs(DB.All('stats_heat')) do
        if doc.layer == layer and (doc.at or 0) >= cutoff then
            for bin, count in pairs(doc.bins or {}) do
                bins[bin] = (bins[bin] or 0) + count
            end
        end
    end

    return bins
end
