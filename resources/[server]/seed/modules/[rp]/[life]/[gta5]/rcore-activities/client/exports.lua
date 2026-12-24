--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rcore-activities')

local target = Modules.Get('target')

local inventory = Modules.Get('inventory')

local promptZones = {}
local modelTargets = {}
local lastModelTargetId = 0

local RCORE_ICONS <const> = {
    ['fas fa-dice-four'] = 'dice-4',
    ['fas arrow-right'] = 'arrow-right',
    ['fas arrow-left'] = 'arrow-left'
}

local function addRcoreOption(parent, definition)
    local option = parent:AddOption(definition.label, RCORE_ICONS[definition.icon] or definition.icon)

    if definition.canInteract then
        option:ShowWhen(function(ctx)
            return definition.canInteract(ctx.entity, ctx.distance, definition)
        end)
    end

    if definition.distance then
        option:SetDistance(definition.distance)
    end

    if definition.isExclusive then
        option:SetExclusive()
    end

    if definition.submenu then
        for i = 1, #definition.submenu do
            addRcoreOption(option, definition.submenu[i])
        end
    elseif definition.action then
        option:on('select', function(ctx)
            definition.action(ctx.entity)
        end)
    elseif definition.event then
        option:on('select', function(ctx)
            TriggerEvent(definition.event, { entity = ctx.entity, hitCoords = ctx.coords })
        end)
    end
end

exports('rcore_isPlayerStaff', function()
    return CPlayer.HasPermission('access_admin_menu')
end)

exports('rcore_GetCash', function()
    local characterInv = CPlayer.GetCharacterInventory()
    local cashItem = characterInv:GetItem('cash')
    if not cashItem then
        return 0
    end

    return cashItem.amount
end)

exports('rcore_SendNotification', function(msg)
    GAME.Notification(msg)
end)

exports('rcore_AddTargetModel', function(models, parameters)
    local modelTarget = target.Model(models, { distance = parameters.distance })

    for i = 1, #parameters.options do
        addRcoreOption(modelTarget, parameters.options[i])
    end

    lastModelTargetId = lastModelTargetId + 1
    modelTargets[lastModelTargetId] = modelTarget

    return lastModelTargetId
end)

exports('rcore_RemoveTargetModel', function(models, handle)
    local modelTarget = modelTargets[handle]
    if modelTarget then
        modelTarget:Destroy()
        modelTargets[handle] = nil
    end
end)

exports('rcore_AddPromptZone', function(name, coords, distance, hintMinDistance, text, event)
    if promptZones[name] then
        promptZones[name]:Destroy()
    end

    local zone = target.Circle({ coords = coords, radius = distance }, { mode = 'prompt', hintDistance = hintMinDistance })
    zone:AddOption(text):on('select', function()
        TriggerEvent(event)
    end)
    promptZones[name] = zone
end)

exports('rcore_openDartsMenu', function(coords, onCloseCb, minBet, maxBet)
    m.RefreshDartsMenu(coords, onCloseCb, minBet, maxBet)
    m.dartsCfgMenu:Show(true)
    m.dartsCfgMenu:on('close', function()
        if onCloseCb then
            onCloseCb()
        end
    end)
end)

exports('rcore_AddAlcohol', function(amount)
    m:EmitServer('addAlcohol', amount)
end)

local danceMatModels <const> = {}
for letter in ('abcdefg'):gmatch('.') do
    danceMatModels[ujoaat('rcore_dance_prop_color_' .. letter)] = true
end

exports('rcore_SpawnDanceMat', function(objName, coords)
    if type(objName) ~= 'string' and type(objName) ~= 'number' then
        return nil
    end

    local model = ujoaat(objName)
    if not danceMatModels[model] then
        return nil
    end

    local danceMatHandle = GAME.SpawnObject(model, coords, false, false, true, false)
    FreezeEntityPosition(danceMatHandle, true)
    PlaceObjectOnGroundProperly(danceMatHandle)
    SetEntityHeading(danceMatHandle, CPlayer.Heading)
    return danceMatHandle
end)

exports('rcore_DeleteDanceMat', function(objHandle)
    if objHandle then
        GAME.DeleteEntity(objHandle)
    end
end)

exports('rcore_CopyToClipboard', function(text)
    SEED.CopyToClipboard(text)
end)

exports('rcore_CopyPlayerAccountIdentifier', function(targetServerId)
    if not CPlayer.HasPermission('access_admin_menu') then
        return
    end

    m:TriggerServerCallback('getPlayerAccountIdentifier', function(accountIdentifier)
        SEED.CopyToClipboard(accountIdentifier)
        GAME.Notification(i18n("rcore_author_id_copied"))
    end, targetServerId)
end)

AddEventHandler('rtx_lasergame:Global:WeaponHandler', function(started)
    inventory.SetInventoryOpenable(not started)
    CPlayer.SetFlag(E.PlayerFlags.AllowViolentActions, started or nil)
end)
