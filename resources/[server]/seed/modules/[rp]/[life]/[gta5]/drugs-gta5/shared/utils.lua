--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')

local CFG = m:CFG()

m.CHECK_INTERVAL = 60 * 1000
m.COKE_CHECK_INTERVAL = DEV and 10 * 1000 or 60 * 1000

function m.GetFutureSeedCoords(playerPed, forwardVector)
    local coords = GetEntityCoords(playerPed)
    forwardVector = forwardVector or GetEntityForwardVector(playerPed)
    return coords + (forwardVector * 0.7), forwardVector
end

function m.GetDrug(id)
    for _, drug in ipairs(CFG.Drugs or {}) do
        if drug.id == id then
            return drug
        end
    end

    return nil
end

function m.GetDrugByItem(itemName)
    for _, drug in ipairs(CFG.Drugs or {}) do
        if drug.item == itemName then
            return drug
        end
    end

    return nil
end

function m.GetSeedPlantsList()
    local list = {}

    for key, seedPlant in pairs(CFG.SeedPlants or {}) do
        if type(seedPlant) == 'table' then
            seedPlant.name = seedPlant.name or (type(key) == 'string' and key or nil)

            if seedPlant.name then
                list[#list + 1] = seedPlant
            end
        end
    end

    table.sort(list, function(a, b)
        return a.name < b.name
    end)

    return list
end

function m.GetSeedPlant(itemName)
    for _, seedPlant in ipairs(m.GetSeedPlantsList()) do
        if seedPlant.name == itemName then
            return seedPlant
        end
    end

    return nil
end

m.SEED_TIER_STEP = 20
m.SEED_TIER_MAX = 5
m.SEED_TIER_STACK_FIELD = 'tier'

function m.IsSynthesisSeed(itemName)
    for _, seedPlant in pairs(CFG.SeedPlants or {}) do
        if seedPlant.modifiedName == itemName then
            return true
        end
    end

    return false
end

function m.GetSeedTier(quality)
    if type(quality) ~= 'number' or quality ~= quality then
        return 0
    end

    local tier = math.floor(quality / m.SEED_TIER_STEP)

    return math.max(0, math.min(m.SEED_TIER_MAX, tier))
end

function m.GetSeedTierExtra(tier)
    return { [m.SEED_TIER_STACK_FIELD] = ('T%d'):format(tier), quality = tier * m.SEED_TIER_STEP }
end

function m.GetSeedTierLabel(itemLabel, tier)
    return i18n('drugs_seed_tier_label', itemLabel, tier, tier * m.SEED_TIER_STEP)
end

local function bindDrugItems()
    if not IS_SERVER then
        return
    end

    for _, drug in ipairs(CFG.Drugs or {}) do
        local item = SEED.GetItem(drug.item)

        if item then
            item:Action('use', i18n(drug.consumption == 'snort' and 'snort' or 'smoke'), nil, function(player, invItem)
                if drug.consumption == 'joint' then
                    local emotes <const> = Modules.Get('emotes-gta5')

                    if not emotes.IsInVehicle(player) then
                        emotes.StartSmoking(player, 'smokingJoint', invItem, 'started_joint', function()
                            m:EmitClient('consumingDrug', player.serverId, drug.id, true)
                            m:Emit('consumingDrug', player, invItem, drug.id)
                        end)

                        return
                    end

                    if not emotes.CanSmoke(player) then
                        return
                    end
                end

                invItem:Remove(1)
                m:EmitClient('consumingDrug', player.serverId, drug.id)
                m:Emit('consumingDrug', player, invItem, drug.id)
            end)

            item:Action('hold', i18n('drugs_action_hold'), nil, function(player, invItem)
                Modules.Get('inventory').UseInHand(player, invItem, 'drug-pooch', invItem.name, drug.id)
            end)
        end
    end
end

local function bindDrugHandPlacements()
    local inventoryCfg <const> = Modules.Get('inventory'):CFG()

    if not inventoryCfg.PouchHandPlacement then
        return
    end

    for _, drug in ipairs(CFG.Drugs or {}) do
        inventoryCfg.HandPlacement[drug.item] = inventoryCfg.PouchHandPlacement
    end
end

m:On('settingsInit', bindDrugItems)
m:On('settingsChanged', bindDrugItems)
m:On('settingsInit', bindDrugHandPlacements)
m:On('settingsChanged', bindDrugHandPlacements)
