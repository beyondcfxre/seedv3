--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("territory-raids-gta5")
local CFG = m:CFG()

m.RaidEndReason = {
    SUCCESS = 1,
    LEFT_ZONE = 2,
    DIED = 3,
    DISCONNECTED = 4,
    CANCELLED = 5,
}

m.ResidentPhase = {
    CALM = 1,
    RAID = 2,
    FLEE = 3,
}

local function indexResidentGroups()
    local patterns = {}
    local options = {}

    for i = 1, #CFG.ResidentGroups do
        local group <const> = CFG.ResidentGroups[i]
        local residents = {}

        for j = 1, #group.residents do
            residents[j] = table.clone(group.residents[j])
        end

        patterns[group.id] = residents
        options[i] = { label = group.id, value = group.id }
    end

    m.ResidentPatterns = patterns
    m.ResidentPatternOptions = options
end

indexResidentGroups()

m:On("settingsInit", indexResidentGroups)
m:On("settingsChanged", indexResidentGroups)

function m.SpotNetEventId(spotId)
    return ("territory_raid_spot_%s"):format(spotId)
end

function m.SeededRandom(seed, step, salt)
    local h = (seed ~ (step * 0x9E3779B1) ~ (salt * 0x85EBCA77)) & 0xFFFFFFFF

    h = ((h ~ (h >> 16)) * 0x7FEB352D) & 0xFFFFFFFF
    h = ((h ~ (h >> 15)) * 0x846CA68B) & 0xFFFFFFFF
    h = h ~ (h >> 16)

    return h / 0x100000000
end

local function stepDuration(seed, step)
    return CFG.ResidentActivityMin + m.SeededRandom(seed, step, 1) * (CFG.ResidentActivityMax - CFG.ResidentActivityMin)
end

function m.GetGatherStep(seed, elapsed)
    local step = 0
    local stepEnd = stepDuration(seed, 0)

    while elapsed >= stepEnd do
        step = step + 1
        stepEnd = stepEnd + stepDuration(seed, step)
    end

    return step, stepEnd - elapsed
end

function m.GetGatherPoint(seed, center, step)
    if step == 0 then
        return center
    end

    local angle <const> = m.SeededRandom(seed, step, 2) * 2.0 * math.pi
    local distance <const> = math.sqrt(m.SeededRandom(seed, step, 3)) * CFG.ResidentWanderRadius

    return vec3(center.x + math.cos(angle) * distance, center.y + math.sin(angle) * distance, center.z)
end
