--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('bar')

local target = Modules.Get('target')

local dj = Modules.Get('dj-gta5')
local inventory = Modules.Get('inventory')

local function OpenJobActionsMenu(job, menu)
    m.barMenu = menu or SEED.Classes.xMenu("job_bar_actions", i18nU('actions_menu'), i18n('available_actions'))
    if not menu then
        m.barMenu:Show(not m.barMenu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', OpenJobActionsMenu)

m:Thread(function()
    if CHECK_SERVER(eServerType.HURRICANE) then
        return
    end

    local playerTarget = nil

    while true do
        Wait(1000)

        if s:IsActive() then
            if not playerTarget then
                playerTarget = target.Player({ distance = 2.5 })

                local menu = playerTarget:AddOption(i18nU('interact_menu_bar'), 'users')

                menu:ShowWhen(function()
                    return CPlayer().OnFoot
                end)

                local search = menu:AddOption(i18nU('search_player'), 'search')
                search:on('select', function(ctx)
                    local targetPlayer = NetworkGetPlayerIndexFromPed(ctx.entity)
                    local targetPlayerServerId = GetPlayerServerId(targetPlayer)
                    if not Player(targetPlayerServerId).state.hasHandsUp then
                        GAME.Notification(i18n('target_needs_hands_up'))
                        return
                    end

                    inventory.SearchCharacterInventory(targetPlayerServerId, inventory.SEARCHING_PLAYER_AS.CIVILIAN_SECURITY)
                end)
            end
        else
            if playerTarget then
                playerTarget:Destroy()
                playerTarget = nil
            end
        end
    end
end)

local function openFridge(node)
    local society = node:GetSociety()
    if not society then
        return
    end

    local societyId = node.societyId

    m:EmitServer('bar:openedFridge', societyId)

    inventory.OpenInventory({
        target = {
            id = society.fridgeInventoryId,
            name = ('%s - %s'):format(i18nU('fridge'), node.name)
        },
        hooks = {
            ['removeTargetItem'] = function(data, cb)
                m:EmitServer('bar:getFridgeItem', societyId, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
            end,
            ['addTargetItem'] = function(data, cb)
                m:EmitServer('bar:putFridgeItem', societyId, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
            end,
            ['dropTargetItem'] = function(data, cb)
                m:EmitServer('bar:dropFridgeItem', societyId, data.name, data.amount, data.uniqueId, data.fromSlot)
                cb()
            end,
            ['pickupToTarget'] = function(data, cb)
                m:EmitServer('bar:putFridgeLoot', societyId, data.lootId, data.toSlot)
                cb()
            end,
            ['closed'] = function()
                m:EmitServer('bar:closedFridge', societyId)
            end
        }
    })
end

function s.OpenBarRecipesMenu(node)
    m:TriggerServerCallback('bar:openRecipes', function(tableId)
        local crafting = Modules.Get('crafting-gta5')
        if not tableId or not crafting then
            return
        end

        node.recipesTableId = tableId
        crafting.SetActiveTable(tableId)
    end, node.societyId)
end

function s.OnBarRecipesZoneExited(node)
    local crafting = Modules.Get('crafting-gta5')
    if node.recipesTableId and crafting then
        crafting.OnTableExited(node.recipesTableId)
    end
end

function s.OpenDjMenu(node)
    dj.LoadDjMenu(node.societyId, 'TURNTABLE')
end

function s.OpenFridge(node)
    openFridge(node)
end
