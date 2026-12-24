--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')

local Registry = m.core.registry
local Validate = m.core.validate
Validate.Own()

local Option = Class.Define('TargetOption', {
    extends = EventBase,
    manual = true,
    metatable = {
        __tostring = function(self)
            return ("TargetOption<'%s'>"):format(type(self.label) == 'string' and self.label or '?')
        end
    }
})

Option.order = 0
Option.exclusive = false
Option.cooldown = 0
Option.cooldownUntil = 0
Option.visible = true
Option.locked = false
Option.removed = false

function Option.New(target, parent, label, icon)
    local self = Option:Adopt(Option.Super.New())

    self.target = target
    if parent ~= nil then
        self.parent = parent
    end
    self.seq = Registry.NextSeq()

    self:SetLabel(label)

    if icon ~= nil then
        self:SetIcon(icon)
    end

    return self
end

function Option:SetLabel(label)
    if type(label) == 'string' then
        if #label == 0 then
            Validate.Fail('SetLabel: label must not be empty')
        end
    elseif type(label) ~= 'function' then
        Validate.Fail('SetLabel: label must be a string or a function, got %s', type(label))
    end

    self.label = label
    Registry.Touch(self.target)

    return self
end

function Option:SetIcon(icon)
    Validate.Type(icon, 'string', 'SetIcon: icon')

    self.icon = icon
    Registry.Touch(self.target)

    return self
end

function Option:SetDistance(distance)
    if distance ~= nil then
        Validate.Positive(distance, 'SetDistance: distance')
    end

    self.distance = distance
    Registry.Touch(self.target)

    return self
end

function Option:SetOrder(order)
    Validate.Type(order, 'number', 'SetOrder: order')

    self.order = order
    Registry.Touch(self.target)

    return self
end

function Option:SetExclusive(exclusive)
    if exclusive == nil then
        exclusive = true
    end

    Validate.Type(exclusive, 'boolean', 'SetExclusive: exclusive')

    self.exclusive = exclusive
    Registry.Touch(self.target)

    return self
end

function Option:SetCooldown(milliseconds)
    Validate.Type(milliseconds, 'number', 'SetCooldown: milliseconds')

    if milliseconds < 0 then
        Validate.Fail('SetCooldown: milliseconds must not be negative, got %s', milliseconds)
    end

    self.cooldown = milliseconds

    return self
end

function Option:SetVisible(visible)
    Validate.Type(visible, 'boolean', 'SetVisible: visible')

    self.visible = visible
    Registry.Touch(self.target)

    return self
end

function Option:SetLocked(locked, reason)
    Validate.Type(locked, 'boolean', 'SetLocked: locked')

    if reason ~= nil then
        Validate.Type(reason, 'string', 'SetLocked: reason')
    end

    self.locked = locked
    self.lockReason = locked and reason or nil
    Registry.Touch(self.target)

    return self
end

function Option:ShowWhen(fn)
    if fn ~= nil then
        Validate.Type(fn, 'function', 'ShowWhen: fn')
    end

    self.showFn = fn
    Registry.Touch(self.target)

    return self
end

function Option:UnlockWhen(fn)
    if fn ~= nil then
        Validate.Type(fn, 'function', 'UnlockWhen: fn')
    end

    self.unlockFn = fn
    Registry.Touch(self.target)

    return self
end

function Option:AddOption(label, icon)
    if self.removed then
        Validate.Fail('AddOption: this option was removed')
    end

    local child = Option.New(self.target, self, label, icon)
    local children = self.children
    if not children then
        children = {}
        self.children = children
    end
    children[#children + 1] = child
    Registry.Touch(self.target)

    return child
end

local function removeFrom(list, option)
    for i = #list, 1, -1 do
        if list[i] == option then
            table.remove(list, i)
            return
        end
    end
end

function Option:Remove()
    if self.removed then
        return
    end

    self.removed = true
    removeFrom(self.parent and self.parent.children or self.target.options, self)

    if self.children then
        for i = #self.children, 1, -1 do
            self.children[i]:Remove()
        end
    end

    Registry.Touch(self.target)
end

function Option:IsRemoved()
    return self.removed
end

function Option:GetTarget()
    return self.target
end

function Option:GetParent()
    return self.parent
end

function Option:Select(ctx)
    if self.removed or self.locked or self.target.destroyed or self.target.paused or (self.children and #self.children > 0) then
        return false
    end

    if self.cooldown > 0 then
        local now = GetGameTimer()

        if now < self.cooldownUntil then
            return false
        end

        self.cooldownUntil = now + self.cooldown
    end

    ctx.target, ctx.option = self.target, self

    self:emit('select', ctx)
    self.target:emit('select', ctx, self)

    return true
end

local DEFINITION_KEYS <const> = { 'label', 'icon', 'distance', 'order', 'exclusive', 'cooldown', 'showWhen', 'unlockWhen', 'onSelect', 'options' }

local function pick(definition, defaults, key)
    local value = definition[key]

    if value ~= nil then
        return value
    end

    return defaults and defaults[key]
end

function Option.Build(owner, definitions, defaults)
    Validate.Type(definitions, 'table', 'AddOptions: definitions')

    local created = {}

    for i = 1, #definitions do
        local where = ('AddOptions: definition #%d'):format(i)
        local definition = definitions[i]

        Validate.Type(definition, 'table', where)
        Validate.Keys(definition, DEFINITION_KEYS, where)

        local option = owner:AddOption(definition.label, pick(definition, defaults, 'icon'))
        local distance, order = pick(definition, defaults, 'distance'), pick(definition, defaults, 'order')
        local cooldown = pick(definition, defaults, 'cooldown')

        if distance ~= nil then option:SetDistance(distance) end
        if order ~= nil then option:SetOrder(order) end
        if pick(definition, defaults, 'exclusive') then option:SetExclusive() end
        if cooldown ~= nil then option:SetCooldown(cooldown) end
        if definition.showWhen then option:ShowWhen(definition.showWhen) end
        if definition.unlockWhen then option:UnlockWhen(definition.unlockWhen) end
        if definition.onSelect then option:on('select', definition.onSelect) end
        if definition.options then Option.Build(option, definition.options, defaults) end

        created[i] = option
    end

    return created
end

function Option:AddOptions(definitions, defaults)
    return Option.Build(self, definitions, defaults)
end

m.Option = Option
