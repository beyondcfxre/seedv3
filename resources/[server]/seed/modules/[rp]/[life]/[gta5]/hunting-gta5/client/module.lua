--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("hunting-gta5")
local CFG = m:CFG()

local weaponsMod = Modules.Get("weapons")

local animalsByItem = {}
local animalsByModel = {}

local function indexSettings()
    if type(CFG.Animals) == 'table' and CFG.Animals[1] == nil and type(CFG.Items) == 'table' then
        local list = {}

        for itemName, item in pairs(CFG.Items) do
            local animal = CFG.Animals[item.model] or {}
            list[#list + 1] = { item = itemName, model = item.model, name = animal.name or item.label, price = item.price }
        end

        CFG.Animals = list
    end

    table.wipe(animalsByItem)
    table.wipe(animalsByModel)

    for _, animal in ipairs(CFG.Animals or {}) do
        animalsByItem[animal.item] = animal
        animalsByModel[type(animal.model) == 'number' and animal.model or GetHashKey(animal.model)] = animal
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetAnimal(itemName)
    return animalsByItem[itemName]
end

function m.CanCut(animalModel)
    return animalsByModel[animalModel] ~= nil
end

function m.HasMeatInInventory(targetInventory)
    local invItems = targetInventory.items

    for i = 1, #invItems do
        if animalsByItem[invItems[i].name] then
            return true
        end
    end

    return false
end

local function isKnife(invItem)
    local weapon = weaponsMod.GetWeapon(invItem.name)

    return weapon ~= nil and weapon.butcherBlade == true
end

function m.HasKnife()
    local inventory = CPlayer.GetCharacterInventory()

    return inventory ~= nil and inventory:HasItem(isKnife)
end