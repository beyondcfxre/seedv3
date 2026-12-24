--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('atm-robbery-gta5')

local CHECK_RADIUS <const> = 40.0
local MISSES_TO_REMOVE <const> = 3

local sentAtms = {}
local atmMisses = {}
local pinnedInteriors = {}
local cachedDumpedAtms = GlobalState.DumpedAtms

AddStateBagChangeHandler('DumpedAtms', 'global', function(_, _, value)
    cachedDumpedAtms = value
end)

local function dumpSeenAtms(dumpedAtms, playerCoords)
    local seenAtms = {}
    local objects = SEED.GetStaticObjects(4000, playerCoords)

    for i = 1, #objects do
        local object = objects[i]

        if not m.IsObjectAnAtm(object) or IsEntityAMissionEntity(object) then
            goto skip
        end

        local atmCoords = GetEntityCoords(object)
        local atmUniqueId = Utils.CoordsToUniqueId(atmCoords.x, atmCoords.y, atmCoords.z)

        seenAtms[atmUniqueId] = true

        if not dumpedAtms[atmUniqueId] and not sentAtms[atmUniqueId] then
            sentAtms[atmUniqueId] = true
            m:EmitServer('dumpAtm', atmCoords)
        end

        ::skip::
    end

    return seenAtms
end

local function isInteriorLoadedAt(coords, neededInteriors)
    local interior = GetInteriorAtCoords(coords.x, coords.y, coords.z)
    if interior == 0 then
        return true
    end

    neededInteriors[interior] = true

    if not pinnedInteriors[interior] then
        pinnedInteriors[interior] = true
        PinInteriorInMemory(interior)
    end

    return IsInteriorReady(interior)
end

local function unpinInteriors(neededInteriors)
    for interior in pairs(pinnedInteriors) do
        if not neededInteriors[interior] then
            pinnedInteriors[interior] = nil
            UnpinInterior(interior)
        end
    end
end

local function removeMissingAtms(dumpedAtms, seenAtms)
    local ped = CPlayer().Ped
    if not HasCollisionLoadedAroundEntity(ped) then
        return
    end

    local playerCoords = GetEntityCoords(ped)
    local neededInteriors = {}

    for atmUniqueId in pairs(dumpedAtms) do
        local x, y, z = atmUniqueId:match('^(.-):(.-):(.-)$')
        local atmCoords = vec3(tonumber(x), tonumber(y), tonumber(z))

        local inReach = not seenAtms[atmUniqueId]
            and #(atmCoords - playerCoords) <= CHECK_RADIUS
            and isInteriorLoadedAt(atmCoords, neededInteriors)

        atmMisses[atmUniqueId] = inReach and (atmMisses[atmUniqueId] or 0) + 1 or nil

        if atmMisses[atmUniqueId] == MISSES_TO_REMOVE and not sentAtms[atmUniqueId] then
            sentAtms[atmUniqueId] = true
            m:EmitServer('removeAtm', atmUniqueId)
        end
    end

    unpinInteriors(neededInteriors)
end

m:Thread(function()
    while not cachedDumpedAtms do
        Wait(100)
    end

    while true do
        if not CPlayer.HasPermission('dump_atm') then
            table.wipe(atmMisses)
            unpinInteriors({})
        else
            local playerCoords = CPlayer().Coords
            if SEED.ShouldRescanObjects('atmDumper', playerCoords, 5.0, 5000) then
                local dumpedAtms = cachedDumpedAtms
                local seenAtms = dumpSeenAtms(dumpedAtms, playerCoords)

                removeMissingAtms(dumpedAtms, seenAtms)
            end
        end

        Wait(1000)
    end
end)
