--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")

local eco = Modules.Get("economy")

local banking = Modules.Get("banking-gta5")

local paymentGateway = Modules.Get("payment-gateway-gta5")

local worldEditorMod = Modules.Get("world-editor")

local currentGrocery = nil
local itemsData = nil

m:On("settingsChanged", function(changed)
    if worldEditorMod.HasSettingChanged(changed, "Items") then
        itemsData = nil
    end
end)

local function getBalances()
    local inventory = CPlayer.GetCharacterInventory()
    local cashItem = inventory and inventory:GetItem("cash")
    local dirtyItem = inventory and inventory:GetItem("black_cash")
    local bankAccount = CPlayer.GetCharacterMainBankAccount()

    return {
        bank = bankAccount and bankAccount:GetBalance() or 0,
        cash = cashItem and cashItem.amount or 0,
        dirty = dirtyItem and dirtyItem.amount or 0,
    }
end

local function buildItems()
    local items = {}

    for i = 1, #CFG.Items do
        local itemCfg = CFG.Items[i]
        local data = itemsData[itemCfg.name]

        items[#items + 1] = {
            id = i,
            name = itemCfg.name,
            label = data.label or itemCfg.name,
            price = eco.SA(itemCfg.price, eco.AT.LIFE_COSTS),
            description = itemCfg.description or data.description or "",
            weight = data.weight,
            category = data.category or "other",
            icon = data.icon or itemCfg.name,
            effects = data.effects,
            isUnique = itemCfg.isUnique == true,
            maxQuantity = itemCfg.isUnique and 1 or 100,
        }
    end

    return items
end

local function getStreetName(coords)
    local streetHash = GAME.GetStreetNameAtCoord(coords)
    return GAME.GetStreetNameFromHashKey(streetHash) or ""
end

local function ensureItemsData()
    if itemsData then
        return
    end

    local p = promise.new()
    m:TriggerServerCallback("getItemsData", function(data)
        itemsData = data or {}

        p:resolve()
    end)

    Citizen.Await(p)
end

function m.OpenGroceryUI(grocery)
    if currentGrocery then
        return
    end

    currentGrocery = grocery
    currentGrocery.npc:SetFocused(true)

    ensureItemsData()

    ui.vueUi:SendMessage({
        action = "grocery_setInterfaceData",
        data = {
            address = getStreetName(grocery.npc.coords),
            balances = getBalances(),
            items = buildItems(),
        },
    })
    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "grocery", data = { visible = true } })
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    ui.vueUi:Focus(true, false)

    banking.GetBankAccounts(function(bankAccounts)
        bankAccounts = bankAccounts or {}

        local firstAccount = bankAccounts[1]
        ui.vueUi:SendMessage({
            action = "grocery_setBankAccounts",
            bankAccounts = bankAccounts,
            selectedBankId = firstAccount and firstAccount.id or "",
        })
    end)
end

function m.CloseGroceryUI()
    if not currentGrocery then
        return
    end

    currentGrocery.npc:SetFocused(false)
    currentGrocery = nil

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
    DisplayRadar(true)

    ui.vueUi:SendMessage({ action = "setInterfaceData", interfaceId = "grocery", data = { visible = false } })
    ui.vueUi:Unfocus()
end

local function buy(data, cb)
    local paymentMethod = data.paymentMethod
    local bankAccountId = (paymentMethod == paymentGateway.Methods.SOCIETY_ACCOUNT) and data.selectedBankId or nil

    local grocery = currentGrocery

    m:TriggerServerCallback("buyItem", function(errorLocaleKey)
        if errorLocaleKey then
            GAME.Notification(i18n(errorLocaleKey))
            grocery:PlayClerkSpeech("GENERIC_FRIGHTENED_MED")

            cb({ success = false })
            return
        end

        GAME.Notification(i18n("purchase_done"))
        grocery:PlayClerkSpeech("SHOP_SELL")
        cb({ success = true })
    end, paymentMethod, bankAccountId, data.itemId, data.quantity)
end

local UiReceivers = {
    ["grocery_buy"] = function(data, cb)
        buy(data, cb)
    end,

    ["grocery_hideUI"] = function(_, cb)
        m.CloseGroceryUI()
        cb({})
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)

local function pushBalances()
    if not currentGrocery then
        return
    end

    ui.vueUi:SendMessage({ action = "grocery_setBalances", balances = getBalances() })
end

SEED.On("cinventory:init", function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    local function onCurrencyChanged(invItem)
        if invItem.name == "cash" or invItem.name == "black_cash" then
            pushBalances()
        end
    end

    inventory:on("itemAdded", onCurrencyChanged)
    inventory:on("itemRemoved", onCurrencyChanged)
    inventory:on("item:amountUpdated", onCurrencyChanged)
end)

banking:On("cbankAccount:init", function(bankAccount)
    if bankAccount:DbGetId() ~= CPlayer.GetCharacterMainBankAccountId() then
        return
    end

    bankAccount:on("balanceUpdated", pushBalances)
end)
