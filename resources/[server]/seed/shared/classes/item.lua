--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Item = {}
local __instance = {
    __index = Item,
    __type = "Item"
}

Item.category = "other"
Item.icon = "none"
Item.weight = 1.0
Item.isUnique = false
Item.isIllegal = false
Item.preset = 0
Item.preventStaffGive = false
Item.isCustomItem = false

local defaultActions, defaultUniqueActions = nil, nil

local function getDefaultActions(isUnique)
    if not defaultActions then
        local clientFlag = not IS_SERVER or nil
        local amountInput = { type = 'amount' }
        local giveAction = {
            name = i18n('give'),
            priority = -2,
            icon = 'hand-holding-hand',
            needInput = amountInput,
            client = clientFlag
        }
        local renameAction = {
            name = i18n('rename'),
            priority = -1,
            icon = 'pencil',
            client = clientFlag
        }
        local dropAction = not IS_GTA5 and {
            name = i18n('drop'),
            priority = -3,
            icon = 'trash',
            needInput = amountInput,
            client = clientFlag
        } or nil

        defaultActions = { give = giveAction, drop = dropAction }
        defaultUniqueActions = { rename = renameAction, give = giveAction, drop = dropAction }
    end

    return isUnique and defaultUniqueActions or defaultActions
end

function Item.New(name, label, options)
    local self = setmetatable(EventBase(), __instance)
    options = options or {}

    self.name = name
    self.label = label
    if options.category and options.category ~= "other" then
        self.category = options.category
    end
    if options.icon and options.icon ~= "none" then
        self.icon = options.icon
    end
    if options.description ~= nil then
        self.description = options.description
    end
    if options.weight ~= nil and options.weight ~= 1.0 then
        self.weight = options.weight
    end
    if options.isUnique == true then
        self.isUnique = true
    elseif options.stackBy ~= nil then
        self.stackBy = options.stackBy
    end
    if options.limit ~= nil then
        self.limit = options.limit
    end
    if options.objectModel ~= nil then
        self.objectModel = options.objectModel
    end
    if options.objectModelKey ~= nil then
        self.objectModelKey = options.objectModelKey
    end
    if options.handPlacement ~= nil then
        self.handPlacement = options.handPlacement
    end
    if options.consumableAnim ~= nil then
        self.consumableAnim = options.consumableAnim
    end
    if options.canRemove ~= nil then
        self.canRemove = options.canRemove
    end
    if options.isIllegal == true then
        self.isIllegal = true
    end
    if options.preset ~= nil and options.preset ~= 0 then
        self.preset = options.preset
    end
    if options.statuses ~= nil then
        self.statuses = options.statuses
    end
    if options.healthCooldown ~= nil then
        self.healthCooldown = options.healthCooldown
    end
    if options.consumableAnimPreset ~= nil then
        self.consumableAnimPreset = options.consumableAnimPreset
    end
    if options.weaponRepair ~= nil then
        self.weaponRepair = options.weaponRepair
    end

    if options.preventStaffGive == true then
        self.preventStaffGive = true
    end
    if options.staffGiveRequiredPerm ~= nil then
        self.staffGiveRequiredPerm = options.staffGiveRequiredPerm
    end
    if options.isCustomItem == true then
        self.isCustomItem = true
    end

    if MATCH_PROJECT('rp:ninja') then
        self.rarity = options.rarity or GlobalCFG.DefaultItemRarity
    end

    if IS_SERVER then
        if options.canRemove == nil then
            options.canRemove = true
        end

        self.canRemove = options.canRemove
        self.canAdd = options.canAdd
        self.getDefaultExtra = options.getDefaultExtra
        self.container = options.container
        self.hooks = options.hooks or {}

        local shared = getDefaultActions(self.isUnique)
        local actions = {}
        for id, act in pairs(shared) do
            actions[id] = act
        end
        self.actions = actions
    else
        self.actions = getDefaultActions(self.isUnique)
    end

    return self
end

function Item:GetStackKey(extra)
    local field <const> = not self.isUnique and self.stackBy
    local value <const> = field and type(extra) == 'table' and extra[field]

    if type(value) ~= 'string' or value == '' then
        return nil
    end

    return (value:gsub('[%%.]', function(char)
        return ('%%%02X'):format(char:byte())
    end))
end

function Item:GetActionClientData(id, action)
    return {
        id = id,
        name = action.name,
        priority = action.priority,
        icon = action.icon,
        needInput = action.needInput
    }
end

function Item:SortClientActions(clActions)
    table.sort(clActions, function(a, b)
        return a.priority > b.priority
    end)
end

function Item:GetClientData(minimal)
    local clItem = {
        name = self.name,
        label = self.label,
        category = self.category,
        icon = self.icon,
        description = self.description,
        weight = self.weight,
        isUnique = self.isUnique,
        limit = self.limit,
        preset = self.preset,
        isCustomItem = self.isCustomItem,
        canRemove = self.canRemove,
        isIllegal = self.isIllegal,
        statuses = self.statuses,
        healthCooldown = self.healthCooldown,
        consumableAnimPreset = self.consumableAnimPreset,
        weaponRepair = self.weaponRepair,
        container = self.container and {
            accepts = self.container.accepts,
            acceptsCategories = self.container.acceptsCategories,
            sealed = self.container.sealed
        }
    }

    if MATCH_PROJECT('rp:ninja') then
        clItem.rarity = self.rarity
    end

    if not minimal then
        local clActions = {}

        for id, action in pairs(self.actions) do
            clActions[#clActions + 1] = self:GetActionClientData(id, action)
        end

        self:SortClientActions(clActions)

        clItem.actions = clActions
    end

    return clItem
end

function Item:GetAction(id, ...)
    return self.actions[id]
end

function Item:RunAction(id, ...)
    local action = self.actions[id]
    if not action then return end
    action.fn(...)
end

function Item:Action(id, name, options, fn)
    options = options or {}
    local priority = options.priority

    if not priority then
        for _id, _action in pairs(self.actions) do
            if not priority or _action.priority >= priority then
                priority = _action.priority + 1
            end
        end
    end

    local action = {
        name = name,
        priority = priority,
        icon = options.icon,
        needInput = options.needInput,
        visible = options.visible,
        watch = options.watch,
        fn = fn
    }

    if not IS_SERVER then
        action.client = true
    end

    if options.visible then
        self.hasActionVisibility = true
    end

    if self.actions == defaultActions or self.actions == defaultUniqueActions then
        local cloned = {}
        for k, v in pairs(self.actions) do
            cloned[k] = v
        end
        self.actions = cloned
    end

    self.actions[id] = action

    return self
end

function Item:GetClientActionsFor(invItem, clActions)
    if not self.hasActionVisibility or not clActions then
        return clActions
    end

    local shown = {}

    for i = 1, #clActions do
        local action = self.actions[clActions[i].id]

        if not (action and action.visible) or action.visible(invItem) then
            shown[#shown + 1] = clActions[i]
        end
    end

    return shown
end

function Item:Update(properties)
    local updates = {}
    local oldValues = {}

    for key, newValue in pairs(properties) do
        local value = self[key]
        if value ~= nil and value ~= newValue then
            updates[key] = newValue
        end

        oldValues[key] = value
        self[key] = newValue
    end

    if next(updates) then
        self:emit('updated', updates, oldValues)
    end
end

setmetatable(Item, {
    __index = EventBase,
    __call = function(self, ...)
        return Item.New(...)
    end
})

SEED.Classes.Item = Item
