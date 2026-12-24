--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

if not m then
    return
end

local S = m.Server

local MIGRATION <const> = 'weapons_durability_v1'

local function migrateItem(item)
    if type(item) ~= 'table' or type(item.name) ~= 'string' then
        return false
    end

    local definition = SEED.GetItem(item.name)

    if not definition or definition.category ~= 'weapon' then
        return false
    end

    local maximum = S.GetMaxDurability(item.name)

    if not maximum then
        return false
    end

    local extra = item.extra or {}
    item.extra = extra

    if tonumber(extra.durability) ~= nil then
        return false
    end

    extra.durability = maximum

    return true
end

CreateThread(function()
    while not DB.IsReady() do
        Wait(100)
    end

    if DB.Get('migrations', MIGRATION) then
        return
    end

    local migrated = 0

    for id, character in pairs(DB.All('characters')) do
        local changed = false

        local lists = {
            character.items,
            character.inventory and character.inventory.items,
        }

        for l = 1, #lists do
            local list = lists[l]

            if type(list) == 'table' then
                for i = 1, #list do
                    if migrateItem(list[i]) then
                        changed = true
                        migrated = migrated + 1
                    end
                end
            end
        end

        if changed then
            DB.Set('characters', id, character)
        end
    end

    DB.Set('migrations', MIGRATION, { ranAt = os.time(), migrated = migrated })
    IO.Info(('weapons migration: %d weapon items given a durability'):format(migrated))
end)
