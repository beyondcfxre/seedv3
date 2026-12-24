--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("graphics-pack")

local CHANGED_EVENT <const> = "graphics-pack:naturalVisionChanged"

local STRIDE <const> = 7

local OFFSET <const> = { limited = 1, none = 3, full = 5 }

local available = false
local tier = "none"

local twins = {}
local baseOfTwin = {}

local delta = {}
local entryCount = 0

local probes = {}

local patchState = "none"

local ownPending = false

local ownValues

local function hash32(value)
    return value & 0xFFFFFFFF
end

local function same(a, b)
    if a == false or b == false then
        return a == b
    end

    return math.abs(a - b) <= 0.001 * (1.0 + math.abs(b))
end

local function limitedDiffersFromFull(modifier, pos)
    return not same(modifier[pos + OFFSET.limited], modifier[pos + OFFSET.full])
end

local function limitedDiffersFromStock(modifier, pos)
    return not same(modifier[pos + OFFSET.limited], modifier[pos + OFFSET.none])
end

local function pickProbes()
    local limitedStock, limitedFull = {}, {}

    for i, modifier in ipairs(delta) do
        for pos = 2, #modifier, STRIDE do
            if limitedDiffersFromFull(modifier, pos) then
                limitedFull[#limitedFull + 1] = { i, pos }
            elseif limitedDiffersFromStock(modifier, pos) then
                limitedStock[#limitedStock + 1] = { i, pos }
            end
        end
    end

    probes = {}
    for _, list in ipairs({ limitedStock, limitedFull }) do
        local step <const> = math.max(1, #list // 16)
        for i = 1, #list, step do
            probes[#probes + 1] = list[i]
        end
    end
end

function m.LoadTimecycleData()
    local tiers <const> = m.LoadPackData("generated/weather_twins.lua")
    local modifiers <const> = m.LoadPackData("generated/modifier_delta.lua")

    if not tiers or not modifiers then
        return false
    end

    delta = modifiers

    for name, set in pairs(tiers) do
        twins[name] = { prefix = set.prefix, twinned = {} }

        for _, weather in ipairs(set.types) do
            twins[name].twinned[weather] = true
            baseOfTwin[hash32(GetHashKey(set.prefix .. weather))] = GetHashKey(weather)
        end
    end

    entryCount = 0
    for _, modifier in ipairs(delta) do
        entryCount = entryCount + (#modifier - 1) // STRIDE
    end

    pickProbes()

    available = true
    return true
end

function m.HasTimecycleData()
    return available
end

function m.GetTier()
    return tier
end

function m.IsNaturalVision()
    return tier ~= "none"
end

function m.SetTier(value)
    if not available then
        value = "none"
    end

    if value == tier then
        return
    end

    tier = value
    TriggerEvent(CHANGED_EVENT, tier)
end

function m.WeatherName(name)
    if tier == "none" or type(name) ~= "string" then
        return name
    end

    local upper <const> = name:upper()

    for _, wanted in ipairs(tier == "full" and { "full", "limited" } or { "limited" }) do
        local set <const> = twins[wanted]
        if set and set.twinned[upper] then
            return set.prefix .. upper
        end
    end

    return name
end

function m.BaseWeatherHash(hash)
    return baseOfTwin[hash32(hash)] or hash
end

function m.DetectPatchState()
    local candidates = { none = true, limited = true, full = true }

    for _, probe in ipairs(probes) do
        local modifier <const> = delta[probe[1]]
        local pos <const> = probe[2]
        local ok, value = GetTimecycleModifierVar(modifier[1], modifier[pos])

        for name, offset in pairs(OFFSET) do
            local expected <const> = modifier[pos + offset]
            local matches <const> = (expected == false and not ok) or (expected ~= false and ok and same(value, expected))

            if not matches then
                candidates[name] = nil
            end
        end
    end

    patchState = "mixed"
    for _, name in ipairs({ "none", "limited", "full" }) do
        if candidates[name] then
            patchState = name
            break
        end
    end

    ownPending = (patchState == "mixed" or patchState == "none") and ownValues == nil

    return patchState
end

function m.NeedsPatch(target)
    if target == "none" and ownPending then
        return false
    end

    return patchState ~= target
end

function m.NewPatch(target)
    local reading <const> = ownPending and target ~= "none"

    return { tier = target, total = entryCount * (reading and 2 or 1), done = 0, finished = entryCount == 0, mod = 1, pos = 2, snapshot = reading and {} or nil }
end

function m.StepPatch(patch, count)
    if patch.finished then
        return
    end

    local first <const> = OFFSET[patch.tier]

    while count > 0 do
        local modifier <const> = delta[patch.mod]
        if not modifier then
            if not patch.snapshot then
                break
            end

            ownValues, ownPending, patch.snapshot = patch.snapshot, false, nil
            patch.mod, patch.pos = 1, 2
        else
            local pos <const> = patch.pos
            if pos > #modifier then
                patch.mod = patch.mod + 1
                patch.pos = 2
            else
                local at <const> = ((pos - 2) // STRIDE) * 2 + 1

                if patch.snapshot then
                    local read = patch.snapshot[patch.mod]
                    if not read then
                        read = {}
                        patch.snapshot[patch.mod] = read
                    end

                    local ok, value1, value2 = GetTimecycleModifierVar(modifier[1], modifier[pos])
                    if ok then
                        read[at], read[at + 1] = value1, value2
                    else
                        read[at], read[at + 1] = false, false
                    end
                else
                    patchState = "mixed"

                    local value1, value2
                    if patch.tier == "none" and ownValues then
                        value1, value2 = ownValues[patch.mod][at], ownValues[patch.mod][at + 1]
                    else
                        value1, value2 = modifier[pos + first], modifier[pos + first + 1]
                    end

                    if value1 == false then
                        RemoveTimecycleModifierVar(modifier[1], modifier[pos])
                    else
                        SetTimecycleModifierVar(modifier[1], modifier[pos], value1 + 0.0, value2 + 0.0)
                    end
                end

                patch.pos = pos + STRIDE
                patch.done = patch.done + 1
                count = count - 1
            end
        end
    end

    if not patch.snapshot and patch.done >= patch.total then
        patch.finished = true
        patchState = patch.tier
    end
end
