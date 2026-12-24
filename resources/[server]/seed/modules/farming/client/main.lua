--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("farming")
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local actionIndexes = {}

m.SchemasCB = {
    ["NormalFarm"] = function(farmId)
        m.ANIMS.PlayFarmAnim(m.GetSchemaDelay('NormalFarm'))
    end,
    ["NormalProcess"] = function(farmId)
        m.ANIMS.PlayFarmAnim(m.GetSchemaDelay('NormalProcess'))
    end,
    ["NormalSell"] = function(farmId)
        local manager = worldEditorMod.GetNodeManager('farms')
        local farm = manager and manager:GetNode(farmId)

        if farm and farm.ped and farm.ped.pedHandle then
            m.ANIMS.PlayAnim(CPlayer().Ped, 'mp_common', 'givetake1_a', m.GetSchemaDelay('NormalSell'))
            m.ANIMS.PlayAnim(farm.ped.pedHandle, 'mp_common', 'givetake1_a', m.GetSchemaDelay('NormalSell'))
        end
    end,
    ["BelugaFarm"] = function(farmId)
        GAME.TurnTo(PlayerPedId(), 188.88, { timeout = 1000 })
        TaskStartScenarioInPlace(PlayerPedId(), "world_human_stand_fishing", 0, false)
        Wait(m.GetSchemaDelay('BelugaFarm'))
        ClearPedTasks(PlayerPedId())
    end,
    ["PetrolProcess"] = function(farmId)
        m.ANIMS.PlayFarmAnim(m.GetSchemaDelay('PetrolProcess'))
    end
}

function m.GetFarmActionIndex(farmId)
    return actionIndexes[farmId] or 1
end

m:OnNet('changeMarker', function(farmId, index)
    actionIndexes[farmId] = index

    local manager = worldEditorMod.GetNodeManager('farms')
    local farm = manager and manager:GetNode(farmId)
    local data = worldEditorMod.GetNodeData(farmId)
    local coords = data and rawtype(data.coords) == 'table' and data.coords[index]
    if not farm or not coords then
        return
    end

    farm:SetActionCoords(vector3(coords.x, coords.y, coords.z))
end)

local function rebuildWhitelistedFarms(societyId)
    worldEditorMod.RebuildNodes('farms', function(data)
        return data.whitelistedJob ~= nil and (not societyId or data.whitelistedJob == societyId)
    end)
end

SEED.On('gm:data:updated', function(target, data)
    if target == 'character' then
        rebuildWhitelistedFarms(nil)
    elseif target == 'society:added' then
        rebuildWhitelistedFarms(data.id)
    elseif target == 'society:removed' then
        rebuildWhitelistedFarms(data)
    end
end)

m:OnNet('limitReachedFarmZone', function(farmId)
    SEED.Notification('Vous avez ~r~atteint la limite~s~ de gains journaliers.')

    local manager = worldEditorMod.GetNodeManager('farms')
    local farm = manager and manager:GetNode(farmId)
    if farm then
        farm.limitReached = true
    end
end)

m:On('settingsChanged', function(changed)
    if not worldEditorMod.HasSettingChanged(changed, 'MarkerType', 'MarkerColor', 'MarkerSize') then
        return
    end

    local manager = worldEditorMod.GetNodeManager('farms')
    if not manager then
        return
    end

    for _, farm in pairs(manager:GetAllNodes()) do
        if farm.actionCoords then
            farm:BindInteraction()
        end
    end
end)
