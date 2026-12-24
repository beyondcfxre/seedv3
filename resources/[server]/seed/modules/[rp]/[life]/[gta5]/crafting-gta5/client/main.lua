--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('crafting-gta5')

local ui = Modules.Get('ui')

local worldEditorMod = Modules.Get('world-editor')

local propertiesMod = Modules.Get("properties-gta5")

local CFG = m:CFG()

local currentCraftInterfaceId = nil
local activeTableId = nil

local _recipeFavorites = nil
local quickCraftControlsActive = false

local function getCraftInterfaceId(data)
    return data.quick and 'quickCraft' or 'craftStation'
end

local function startQuickCraftControlBlocker()
    if quickCraftControlsActive then
        return
    end

    quickCraftControlsActive = true

    CreateThread(function()
        while currentCraftInterfaceId == 'quickCraft' do
            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 257, true)
            DisableControlAction(0, 140, true)
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)
            DisableControlAction(0, 263, true)
            DisableControlAction(0, 264, true)
            Wait(0)
        end

        quickCraftControlsActive = false
    end)
end

m:OnStart(function()
    m.CreateItemPickerMenu()
end)

local function closeCurrentCraftingSession()
    if currentCraftInterfaceId and ui.vueUi then
        ui.vueUi:SendMessage({
            action = ('%s_setInterfaceData'):format(currentCraftInterfaceId),
            interfaceId = currentCraftInterfaceId,
            data = { visible = false }
        })
        currentCraftInterfaceId = nil
    end

    ui.vueUi:Unfocus()
    ExecuteCommand("e c")
    m:EmitServer("closeTable")

    if CFG.MaxPlayersPerTable == 1 then
        FreezeEntityPosition(CPlayer().Ped, false)
    end

    activeTableId = nil
end

function m.SetActiveTable(tableId)
    activeTableId = tableId
end

function m.OnTableExited(tableId)
    if activeTableId ~= tableId then
        return
    end

    closeCurrentCraftingSession()
end

local function ensureRecipeFavorites()
    if not _recipeFavorites then
        local recipeFavoritesSaved = GetResourceKvpString('recipe_favorites')
        if not recipeFavoritesSaved or recipeFavoritesSaved == '' then
            _recipeFavorites = {}
            return _recipeFavorites
        end

        _recipeFavorites = json.decode(recipeFavoritesSaved)
    end

    return _recipeFavorites
end

local function saveRecipeFavorites()
    SetResourceKvp('recipe_favorites', json.encode(ensureRecipeFavorites()))
end

local function updateRecipeFavorite(recipeId, isFavorite)
    local recipeFavorites = ensureRecipeFavorites()

    if isFavorite then
        if not Utils.Table.Has(recipeFavorites, recipeId) then
            recipeFavorites[#recipeFavorites + 1] = recipeId
            saveRecipeFavorites()
        end
    else
        for i = 1, #recipeFavorites do
            if recipeFavorites[i] == recipeId then
                table.remove(recipeFavorites, i)
                saveRecipeFavorites()
                break
            end
        end
    end
end

m.UiReceivers = {
    ["crafting_toggleRecipeFav"] = function(data, cb)
        updateRecipeFavorite(data.recipeId, data.isFavorite)
        cb("ok")
    end,
    ["crafting_addAwaitingCraft"] = function(data, cb)
        if MATCH_PROJECT('rp:ninja') then
            m:EmitServerCb("tryInstantCraft", function(success, id, timeLeftSecs)
                if not success and id == 0x0 then
                    SEED.PlaySoundFile('craft-fail.ogg', E.SoundTypes.EFFECT, 0.5)
                    GAME.Notification("Vous avez raté votre craft.")
                elseif success then
                    SEED.PlaySoundFile('craft-success.ogg', E.SoundTypes.EFFECT, 0.5)
                end
            end, data.recipeId)
        else
            m:EmitServerCb("addAwaitingCraft", function(success, id, timeLeftSecs)
            end, data.recipeId)
        end

        cb("ok")
    end,
    ["crafting_removeAwaitingCraft"] = function(data, cb)
        m:EmitServerCb("removeAwaitingCraft", function(success, reason)
            if not success then
                return
            end
        end, data._id, data.reason)

        cb("ok")
    end,
    ["craftStation_hideUI"] = function(data, cb)
        closeCurrentCraftingSession()
        cb("ok")
    end,
    ["quickCraft_hideUI"] = function(data, cb)
        closeCurrentCraftingSession()
        cb("ok")
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local uiMessageCb = m.UiReceivers[data.action]
        if uiMessageCb then
            uiMessageCb(data, cb)
        end
    end)
end)

m:OnNet("openCraftingUi", function(data)
    if not ui.vueUi then
        IO.Debug("[crafting-gta5] Vue UI is not initialized")
        return
    end

    local interfaceId = getCraftInterfaceId(data)
    currentCraftInterfaceId = interfaceId

    if not ui.vueUi.visible then
        ui.vueUi:Show()
    end

    if interfaceId == 'quickCraft' then
        ui.vueUi:Focus(true, true)
        startQuickCraftControlBlocker()
    else
        ExecuteCommand("e mechanic")
        ui.vueUi:Focus(true, false)

        if CFG.MaxPlayersPerTable == 1 then
            FreezeEntityPosition(CPlayer().Ped, true)
        end
    end

    local favoritesById = {}

    local recipeFavorites = ensureRecipeFavorites()

    for i = 1, #recipeFavorites do
        favoritesById[recipeFavorites[i]] = true
    end

    for i = 1, #data.recipes do
        local recipe = data.recipes[i]
        recipe.isFavorite = not not favoritesById[recipe._id]
    end

    ui.vueUi:SendMessage({
        action = ("%s_setInterfaceData"):format(interfaceId),
        interfaceId = interfaceId,
        data = data
    })
end)

m:OnNet("update", function(data)
    if not ui.vueUi then
        IO.Debug("[crafting-gta5] Vue UI is not initialized")
        return
    end

    data.inventoryItems = {}

    local playerInventory = CPlayer.GetCharacterInventory()
    if not playerInventory or not playerInventory.items then
        ui.vueUi:SendMessage({
            action = "crafting_update",
            data = data
        })
        return
    end

    local invItems = playerInventory.items
    for i = 1, #invItems do
        local invItem = invItems[i]
        data.inventoryItems[i] = {
            name = invItem.name,
            amount = invItem.amount
        }
    end

    ui.vueUi:SendMessage({
        action = "crafting_update",
        data = data
    })
end)

local function refreshAllTablesVisibility()
    local manager = worldEditorMod.GetNodeManager('crafting-tables')
    for _, craftingTable in pairs(manager and manager:GetAllNodes() or {}) do
        craftingTable:RefreshVisibility()
    end
end

propertiesMod:On("propertyEntered", refreshAllTablesVisibility)
propertiesMod:On("propertyLeft", refreshAllTablesVisibility)
