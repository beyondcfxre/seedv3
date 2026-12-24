--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("ui")

if not IS_GTA5 then
    return
end

local Hints = {}
Hints.__index = Hints

local MOUSE_BUTTONS <const> = {
    ['MouseClick.LeftClick'] = 'left',
    ['MouseClick.RightClick'] = 'right',
    ['MouseClick.MiddleClick'] = 'middle',
    ['WheelMouseMove.Up'] = 'wheel',
    ['MouseMove.LeftRight'] = 'move'
}

local UNBOUND_BUTTON <const> = 'b_995'

local KEY_CAPS <const> = {
    ['NumpadSubstract'] = 'Num -',
    ['NumpadDot'] = 'Num .'
}

local DRAW_TIMEOUT <const> = 250

local LAYER_PREFIX <const> = 'lua:'

local nextLayer = 0

local active = {}

local sent = {}

local dirty = false
local pumping = false
local firstMessage = true
local usingKeyboard = nil

local function controlAtom(control, padIndex)
    local bind <const> = SEED.TranslateControlInstructionalButton(GetControlInstructionalButton(padIndex or 0, control, true))
    local mouse <const> = MOUSE_BUTTONS[bind]

    if bind == UNBOUND_BUTTON then
        return { key = i18n("key_unassigned"), pad = SEED.GetControlPadButton(control, padIndex) }
    end

    if mouse or bind:find('^b_%d+$') then
        return { mouse = mouse, pad = SEED.GetControlPadButton(control, padIndex) }
    end

    return { key = KEY_CAPS[bind] or (bind:gsub('^Numpad(%d)$', 'Num %1')), pad = SEED.GetControlPadButton(control, padIndex) }
end

local function controlHash(control)
    if type(control) == 'string' then
        return GAME.GetControl(control):GetHashBinding()
    end

    if type(control) == 'CControl' then
        return control:GetHashBinding()
    end

    return nil
end

local function controlAtoms(control)
    if type(control) == 'number' then
        return { controlAtom(control) }
    end

    local hash <const> = controlHash(control)

    if hash then
        return { controlAtom(hash, 2) }
    end

    if type(control.mapping) == 'string' then
        return { controlAtom(ujoaat(GetHashKey(control.mapping)) | 0x80000000, 2) }
    end

    if type(control[1]) == 'string' then
        return { controlAtom(controlHash(control[1]), 2), controlAtom(controlHash(control[2]), 2) }, '/'
    end

    if control.keys then
        if control.pad and usingKeyboard == false then
            return { { pad = control.pad } }
        end

        local atoms <const> = {}

        for i = 1, #control.keys do
            local atom <const> = control.keys[i]
            local atomHash <const> = controlHash(atom) or (type(atom) == 'table' and atom.id and controlHash(atom.id)) or nil

            if atomHash then
                atoms[i] = controlAtom(atomHash, 2)
                atoms[i].sep = type(atom) == 'table' and atom.sep or nil
            elseif atom.control then
                atoms[i] = controlAtom(atom.control)
                atoms[i].sep = atom.sep
            else
                atoms[i] = atom
            end
        end

        return atoms, control.sep
    end

    if control.key or control.mouse or control.pad then
        return { { key = control.key, mouse = control.mouse, pad = control.pad } }
    end

    if type(control[1]) == 'number' and type(control[2]) == 'number' then
        return { controlAtom(control[2]), controlAtom(control[1]) }, '/'
    end

    IO.Warn(('hints: not a control of any form: %s'):format(tostring(control)))

    return {}
end

local function hintSignature(hint)
    local parts = { hint.label, hint.sep or '', hint.reserve or '', tostring(hint.clickable) }

    for i = 1, #hint.keys do
        local atom <const> = hint.keys[i]
        parts[#parts + 1] = ('%s.%s.%s.%s.%s'):format(atom.key or '', atom.mouse or '', atom.pad or '', atom.times or '', atom.sep or '')
    end

    return table.concat(parts, '|')
end

local function clickHandler(item)
    if item.onClick then
        return item.onClick
    end

    local hash <const> = controlHash(item.control)

    return hash and GTA5.GetAddonControlPress(hash) or nil
end

local function build(self)
    if self.built and self.builtFor == usingKeyboard then
        return self.built, self.signature
    end

    local hints, signatures = {}, {}

    for i = 1, #self.items do
        local item <const> = self.items[i]
        local atoms <const>, sep <const> = controlAtoms(item.control)

        hints[i] = { label = item.name, keys = atoms, sep = sep, reserve = item.reserve, clickable = clickHandler(item) ~= nil or nil }
        signatures[i] = hintSignature(hints[i])
    end

    self.built, self.signature, self.builtFor = hints, table.concat(signatures, '\n'), usingKeyboard

    return self.built, self.signature
end

local function flush()
    local set, clear, want = {}, {}, {}

    for i = 1, #active do
        local layer <const> = active[i]
        local hints <const>, signature <const> = build(layer)

        if #hints > 0 then
            want[layer.id] = true

            if sent[layer.id] ~= signature then
                sent[layer.id] = signature
                set[#set + 1] = { id = layer.id, hints = hints, exclusive = layer.exclusive or nil }
            end
        end
    end

    for id in pairs(sent) do
        if not want[id] then
            sent[id] = nil
            clear[#clear + 1] = id
        end
    end

    if #set == 0 and #clear == 0 and not firstMessage then
        return
    end

    m.SendHud({ action = "hud_setKeybindLayers", set = set, clear = clear, reset = firstMessage or nil })
    firstMessage = false

    m.SendHud({ action = "hud_setInputScheme", gamepad = not IsUsingKeyboard(0) })
end

local function pump()
    if pumping then
        return
    end

    pumping = true

    m:Thread(function()
        while true do
            local timeNow <const> = GetGameTimer()
            local keyboard <const> = IsUsingKeyboard(0)

            if keyboard ~= usingKeyboard then
                usingKeyboard = keyboard

                for i = 1, #active do
                    active[i].built = nil
                end

                m.SendHud({ action = "hud_setInputScheme", gamepad = not keyboard })
                dirty = true
            end

            for i = #active, 1, -1 do
                local layer <const> = active[i]

                if layer.drawnAt and (timeNow - layer.drawnAt) > DRAW_TIMEOUT then
                    table.remove(active, i)
                    layer.attached, layer.drawnAt = false, nil
                    dirty = true
                end
            end

            if dirty then
                dirty = false
                flush()
            end

            if #active == 0 then
                break
            end

            Wait(0)
        end

        pumping = false
    end)
end

local function attach(self)
    if self.attached then
        return
    end

    self.attached = true
    active[#active + 1] = self
    dirty = true
    pump()
end

local function detach(self)
    if not self.attached then
        return
    end

    for i = 1, #active do
        if active[i] == self then
            table.remove(active, i)
            break
        end
    end

    self.attached, self.drawnAt = false, nil
    dirty = true
    pump()
end

local function changed(self)
    self.built = nil

    if self.attached then
        dirty = true
        pump()
    end
end

function Hints.New(options)
    nextLayer = nextLayer + 1

    return setmetatable({
        id = LAYER_PREFIX .. nextLayer,
        exclusive = type(options) == 'table' and options.exclusive == true,
        items = {},
        display = false,
        attached = false,
        color = { 0, 0, 0, 80 }
    }, Hints)
end

function Hints:Add(name, control, where)
    local button = { name = name, control = control }
    local idx <const> = type(where) == 'number' and where or (type(where) == 'table' and where.index) or nil

    if type(where) == 'table' then
        button.reserve = where.reserve
        button.onClick = where.onClick
    end

    if idx then
        table.insert(self.items, idx, button)
    else
        self.items[#self.items + 1] = button
    end

    changed(self)

    return button
end

function Hints:Set(list)
    table.wipe(self.items)

    for i = 1, #list do
        self.items[i] = { name = list[i][1], control = list[i][2], reserve = list[i][3], onClick = list[i].onClick }
    end

    changed(self)

    return self
end

function Hints:SetButtonName(button, name)
    button.name = name
    changed(self)
end

function Hints:Remove(name, control)
    for i = #self.items, 1, -1 do
        local item = self.items[i]

        if (name == nil or item.name == name) and (control == nil or item.control == control) then
            table.remove(self.items, i)
        end
    end

    changed(self)
end

function Hints:RemoveAll()
    table.wipe(self.items)
    changed(self)
end

function Hints:Show(shown)
    if shown == false then
        return self:Hide()
    end

    self.display = true
    self.drawnAt = nil
    attach(self)

    return self
end

function Hints:Hide()
    self.display = false
    detach(self)

    return self
end

function Hints:Visible(bool)
    self.display = bool

    if not bool then
        detach(self)
    end

    return self.display
end

function Hints:Refresh()
    changed(self)
end

function Hints:Draw()
    if #self.items > 0 and self.display then
        self.drawnAt = GetGameTimer()
        attach(self)
    end
end

function Hints:UpdateBackground(r, g, b, a)
    self.color = { r, g, b, a }

    return self.color
end

function Hints:Destroy()
    self.display = false
    detach(self)
    table.wipe(self.items)
    self.built = nil
end

m.Hints = Hints

m:On("ready", function()
    m.vueUi:on("message", function(data, cb)
        if data.action ~= "hud_hintClick" then
            return
        end

        cb({})

        for i = 1, #active do
            local item <const> = active[i].id == data.layer and active[i].items[data.index]

            if item and item.name == data.label then
                local handler <const> = clickHandler(item)

                if handler then
                    handler()
                end

                return
            end
        end
    end)
end)

m.GetControlAtoms = controlAtoms
