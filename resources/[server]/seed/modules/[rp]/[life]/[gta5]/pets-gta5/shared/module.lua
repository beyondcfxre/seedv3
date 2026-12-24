--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pets-gta5")
local CFG = m:CFG()

local petsShop = Modules.Get("pets-shop-gta5")

local eco = Modules.Get('economy')

local statusesByType = {}
local displayedStatuses = {}

local function indexSettings()
    table.wipe(statusesByType)
    table.wipe(displayedStatuses)

    local list = {}

    for key, entry in pairs(CFG.Statuses or {}) do
        if type(entry) == 'table' then
            if not entry.type and type(key) == 'string' then
                entry = table.clone(entry)
                entry.type = key
            end

            list[#list + 1] = entry
        end
    end

    for _, status in ipairs(list) do
        statusesByType[status.type] = status

        if not IS_SERVER then
            displayedStatuses[#displayedStatuses + 1] = {
                type = status.type,
                label = i18nU(status.type),
                desc = i18n(('pet_%s_desc'):format(status.type)),
            }
        end
    end

    table.sort(displayedStatuses, function(a, b)
        return a.label < b.label
    end)
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetStatusCfg(statusType)
    return statusesByType[statusType]
end

function m.GetStatuses()
    return statusesByType
end

function m.GetDisplayedStatuses()
    return displayedStatuses
end

function m.GetPetTypeVeterinaryPrice(petType)
    local petTypeCfg <const> = petsShop.RetrievePetCfg(petType)
    return math.floor(eco.SA(petTypeCfg.price, eco.AT.LIFE_COSTS) * CFG.VeterinaryPriceMultiplier)
end