--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target')
local CFG = m:CFG()

local Option = m.Option
local Registry = m.core.registry
local Validate = m.core.validate
local Shape = m.core.shape
Validate.Own()

local MODES <const> = { 'eye', 'prompt', 'both' }
local TYPES <const> = { 'ped', 'vehicle', 'object', 'player' }

local DEFAULT_PROMPT_CONTROL <const> = 'context_primary'

local BASE_KEYS <const> = { 'title', 'distance', 'hintDistance', 'mode', 'promptBone', 'promptOffset', 'promptFlat', 'promptDriverDistance', 'promptControl' }

local function keysWith(extra)
    local keys = table.move(BASE_KEYS, 1, #BASE_KEYS, 1, {})

    return table.move(extra, 1, #extra, #keys + 1, keys)
end

local BONES_KEYS <const> = keysWith({ 'bones' })
local PLAYER_KEYS <const> = keysWith({ 'bones', 'includeSelf' })
local ZONE_KEYS <const> = keysWith({ 'marker', 'helpText', 'text3D' })

local SETTERS <const> = {}

for _, keys in ipairs({ BONES_KEYS, PLAYER_KEYS, ZONE_KEYS }) do
    for _, key in ipairs(keys) do
        SETTERS[key] = 'Set' .. key:sub(1, 1):upper() .. key:sub(2)
    end
end

local KIND_LABELS <const> = { ped = 'Ped', vehicle = 'Vehicle', object = 'Object', player = 'Player', box = 'Box', circle = 'Circle', sphere = 'Sphere', polygon = 'Polygon' }

local Target = Class.Define('Target', { extends = EventBase, manual = true, abstract = true })

Target.mode = 'eye'
Target.promptControl = DEFAULT_PROMPT_CONTROL
Target.paused = false
Target.destroyed = false

function Target.New(kind)
    local self = Target.Super.New()

    self.kind = kind
    self.seq = Registry.NextSeq()
    self.distance = CFG.DefaultDistance
    self.options = {}

    return self
end

function Target:_selectors()
    return {}
end

function Target:_excludes(ctx)
    return self.bones ~= nil and not self.bones[ctx.bone]
end

function Target:_release()
end

function Target:_applyOptions(where, options, allowed)
    if options == nil then
        return
    end

    Validate.Type(options, 'table', where .. ' options')
    Validate.Keys(options, allowed, where)

    for i = 1, #allowed do
        local key = allowed[i]

        if options[key] ~= nil then
            self[SETTERS[key]](self, options[key])
        end
    end
end

function Target:SetTitle(title)
    if type(title) == 'string' then
        if #title == 0 then
            Validate.Fail('SetTitle: title must not be empty')
        end
    elseif type(title) ~= 'function' then
        Validate.Fail('SetTitle: title must be a string or a function, got %s', type(title))
    end

    self.title = title
    Registry.Touch(self)

    return self
end

function Target:SetDistance(distance)
    Validate.Positive(distance, 'SetDistance: distance')

    self.distance = distance
    Registry.Touch(self)

    return self
end

function Target:SetHintDistance(distance)
    if distance ~= nil then
        Validate.Positive(distance, 'SetHintDistance: distance')
    end

    self.hintDistance = distance
    Registry.Touch(self)

    return self
end

function Target:_supportsPrompt()
    return false
end

function Target:SetMode(mode)
    Validate.OneOf(mode, MODES, 'SetMode: mode')

    if mode ~= 'eye' and not self:_supportsPrompt() then
        Validate.Fail("SetMode: a %s target only supports 'eye', the prompt needs an entity, a model or a zone target", self.kind)
    end

    self.mode = mode
    Registry.Touch(self)

    return self
end

function Target:SetPromptControl(control)
    if type(control) ~= 'string' and type(control) ~= 'number' then
        Validate.Fail('SetPromptControl: control must be a control id or a number, got %s', type(control))
    end

    self.promptControl = control
    Registry.Touch(self)

    return self
end

function Target:SetPromptOffset(offset)
    if type(offset) ~= 'function' then
        Validate.Point(offset, 'SetPromptOffset: offset')
    elseif self.kind == 'zone' then
        Validate.Fail('SetPromptOffset: a zone has no entity, its offset is a vector3')
    end

    self.promptOffset = offset
    Registry.Touch(self)

    return self
end

function Target:SetPromptFlat(flat)
    Validate.Type(flat, 'boolean', 'SetPromptFlat: flat')

    self.promptFlat = flat
    Registry.Touch(self)

    return self
end

function Target:SetPromptDriverDistance(distance)
    Validate.Positive(distance, 'SetPromptDriverDistance: distance')

    self.promptDriverDistance = distance
    Registry.Touch(self)

    return self
end

function Target:SetPromptBone(bone)
    if bone ~= nil then
        if type(bone) ~= 'string' and type(bone) ~= 'number' then
            Validate.Fail('SetPromptBone: bone must be a bone name or index, got %s', type(bone))
        end

        if self.kind ~= 'entity' then
            Validate.Fail('SetPromptBone: only an entity target has a bone, not a %s target', self.kind)
        end
    end

    self.promptBone = bone
    Registry.Touch(self)

    return self
end

function Target:SetBones(bones)
    local set = {}

    if type(bones) == 'string' then
        set[bones] = true
    elseif type(bones) == 'table' and #bones > 0 then
        for i = 1, #bones do
            Validate.Type(bones[i], 'string', 'SetBones: bone')
            set[bones[i]] = true
        end
    else
        Validate.Fail('SetBones: bones must be a bone name or a non-empty list of names, got %s', type(bones))
    end

    self.bones = set
    Registry.Touch(self)

    return self
end

function Target:ShowWhen(fn)
    if fn ~= nil then
        Validate.Type(fn, 'function', 'ShowWhen: fn')
    end

    self.showFn = fn
    Registry.Touch(self)

    return self
end

function Target:Pause()
    self.paused = true
    Registry.Touch(self)

    return self
end

function Target:Resume()
    self.paused = false
    Registry.Touch(self)

    return self
end

function Target:IsPaused()
    return self.paused
end

function Target:AddOption(label, icon)
    if self.destroyed then
        Validate.Fail('AddOption: this target was destroyed')
    end

    local option = Option.New(self, nil, label, icon)
    self.options[#self.options + 1] = option
    Registry.Touch(self)

    return option
end

function Target:AddOptions(definitions, defaults)
    if self.destroyed then
        Validate.Fail('AddOptions: this target was destroyed')
    end

    return Option.Build(self, definitions, defaults)
end

function Target:GetOptions()
    return self.options
end

function Target:Destroy()
    if self.destroyed then
        return
    end

    self.destroyed = true
    Registry.Unindex(self)
    self:_release()
    self:emit('destroy')
end

function Target:IsDestroyed()
    return self.destroyed
end

local ModelTarget = Class.Define('ModelTarget', { extends = Target, manual = true })

local function toHash(model)
    local kind = type(model)

    if kind == 'string' and #model > 0 then
        return GetHashKey(model)
    end

    if kind == 'number' then
        return model
    end

    Validate.Fail('a model must be a name or a hash, got %s', kind)
end

function ModelTarget.New(models, options)
    local self = ModelTarget:Adopt(Target.New('model'))
    self.models = {}

    self:SetModels(models)
    self:_applyOptions('Model', options, BONES_KEYS)

    return self
end

function ModelTarget:SetModels(models)
    local set = {}

    if type(models) == 'table' then
        for i = 1, #models do
            set[toHash(models[i])] = true
        end
    else
        set[toHash(models)] = true
    end

    self.models = set
    Registry.Reindex(self)

    return self
end

function ModelTarget:_supportsPrompt()
    return true
end

function ModelTarget:_selectors()
    local selectors = {}

    for hash in pairs(self.models) do
        selectors[#selectors + 1] = { 'model', hash }
    end

    return selectors
end

local EntityTarget = Class.Define('EntityTarget', { extends = Target, manual = true })

function EntityTarget.New(subject, options)
    local self = EntityTarget:Adopt(Target.New('entity'))
    self.entities = {}

    if type(subject) == 'StreamableEntity' or (type(subject) == 'table' and type(subject.on) == 'function') then
        self:_follow(subject)
    elseif type(subject) == 'table' then
        if #subject == 0 then
            Validate.Fail('Entity: the entity list must not be empty')
        end

        for i = 1, #subject do
            self:_addEntity(subject[i])
        end
    else
        self:_addEntity(subject)
    end

    self:_applyOptions('Entity', options, BONES_KEYS)

    return self
end

function EntityTarget:_addEntity(entity)
    if type(entity) ~= 'number' or entity <= 0 then
        Validate.Fail('Entity: %s is not an entity handle', tostring(entity))
    end

    self.entities[entity] = true

    local tracker = function()
        Registry.Unindex(self)
        self.entities[entity] = nil
        if self.deletionTrackers then
            self.deletionTrackers[entity] = nil
        end

        if next(self.entities) == nil then
            self:Destroy()
        else
            Registry.Index(self)
        end
    end

    if not self.deletionTrackers then
        self.deletionTrackers = {}
    end
    self.deletionTrackers[entity] = tracker
    GAME.TrackEntityDeletion(entity, tracker)
end

function EntityTarget:_follow(streamable)
    self.streamable = streamable

    local function setHandle(handle)
        self.entities = {}

        if handle and handle ~= -1 then
            self.entities[handle] = true
        end

        Registry.Reindex(self)
    end

    self.onStreamedIn = setHandle
    self.onStreamedOut = function()
        setHandle(nil)
    end

    setHandle(streamable.handle)
    streamable:on('streamedIn', self.onStreamedIn)
    streamable:on('streamedOut', self.onStreamedOut)
end

function EntityTarget:_supportsPrompt()
    return true
end

function EntityTarget:_selectors()
    local selectors = {}

    for entity in pairs(self.entities) do
        selectors[#selectors + 1] = { 'entity', entity }
    end

    return selectors
end

function EntityTarget:_release()
    if self.deletionTrackers then
        for entity, tracker in pairs(self.deletionTrackers) do
            GAME.UntrackEntityDeletion(entity, tracker)
        end

        self.deletionTrackers = nil
    end

    if self.streamable then
        self.streamable:removeListener('streamedIn', self.onStreamedIn)
        self.streamable:removeListener('streamedOut', self.onStreamedOut)
    end
end

local TypeTarget = Class.Define('TypeTarget', { extends = Target, manual = true })
TypeTarget.includeSelf = false

function TypeTarget.New(typeName, options)
    Validate.OneOf(typeName, TYPES, 'target type')

    local self = TypeTarget:Adopt(Target.New('type'))
    self.typeName = typeName

    self:_applyOptions(KIND_LABELS[typeName], options, typeName == 'player' and PLAYER_KEYS or BONES_KEYS)

    return self
end

function TypeTarget:SetIncludeSelf(includeSelf)
    Validate.Type(includeSelf, 'boolean', 'SetIncludeSelf: includeSelf')

    if self.typeName ~= 'player' then
        Validate.Fail('SetIncludeSelf only exists on player targets')
    end

    self.includeSelf = includeSelf
    Registry.Touch(self)

    return self
end

function TypeTarget:_selectors()
    return { { 'type', self.typeName } }
end

function TypeTarget:_excludes(ctx)
    return (self.typeName == 'player' and not self.includeSelf and ctx.isSelf == true) or Target._excludes(self, ctx)
end

local ZoneTarget = Class.Define('ZoneTarget', { extends = Target, manual = true })
ZoneTarget.isIn = false
ZoneTarget.helpPaused = false

function ZoneTarget.New(shape, options)
    local self = ZoneTarget:Adopt(Target.New('zone'))
    self.shape = shape

    self.distance = math.max(self.distance, shape.radius or math.max(shape.halfWidth, shape.halfLength))

    self:_applyOptions(KIND_LABELS[shape.kind], options, ZONE_KEYS)

    return self
end

function ZoneTarget:SetMarker(marker)
    if marker == nil or marker == true then
        marker = {}
    end

    Validate.Type(marker, 'table', 'SetMarker: marker')
    Validate.Keys(marker, { 'type', 'colour', 'rotation', 'scale', 'minDistance' }, 'SetMarker')

    local colour = marker.colour or {}

    self.marker = {
        type = marker.type or 1,
        colour = { r = colour.r or 255, g = colour.g or 255, b = colour.b or 255, a = colour.a or 100 },
        rotation = marker.rotation or vec3(0.0, 0.0, 0.0),
        scale = marker.scale or Shape.MarkerScale(self.shape),
        minDistance = marker.minDistance or 20.0
    }

    Registry.Touch(self)

    return self
end

function ZoneTarget:SetHelpText(text)
    Validate.Type(text, 'string', 'SetHelpText: text')

    self.helpText = text
    Registry.Touch(self)

    return self
end

function ZoneTarget:SetText3D(text3D)
    Validate.Type(text3D, 'table', 'SetText3D: text3D')
    Validate.Keys(text3D, { 'text', 'coords', 'size', 'font', 'colour' }, 'SetText3D')
    Validate.Type(text3D.text, 'string', 'SetText3D: text')

    local center = self.shape.coords

    self.text3D = {
        text = text3D.text,
        coords = text3D.coords or vec3(center.x, center.y, center.z + 1.0),
        size = text3D.size,
        font = text3D.font,
        colour = text3D.colour
    }

    Registry.Touch(self)

    return self
end

function ZoneTarget:PauseHelp(timeout)
    if timeout ~= nil then
        Validate.Type(timeout, 'number', 'PauseHelp: timeout')
    end

    if not self.helpPaused then
        self.helpPaused = true
        Registry.Touch(self)

        if timeout then
            SetTimeout(timeout, function()
                self:ResumeHelp()
            end)
        end
    end

    return self
end

function ZoneTarget:ResumeHelp()
    if self.helpPaused then
        self.helpPaused = false
        Registry.Touch(self)
    end

    return self
end

function ZoneTarget:IsHelpPaused()
    return self.helpPaused
end

function ZoneTarget:GetCenter()
    return self.shape.coords
end

function ZoneTarget:Contains(point)
    return Shape.Contains(self.shape, point)
end

function ZoneTarget:IsIn()
    return self.isIn
end

function ZoneTarget:OnControl(controlId, event, fn)
    local control <const> = GAME.GetControl(controlId)
    local listening = false

    local function handler()
        fn()
    end

    local function listen()
        if not listening then
            listening = true
            control:on(event, handler, { exclusive = true })
        end
    end

    local function stop()
        if listening then
            listening = false
            control:removeListener(event, handler)
        end
    end

    self:on('entered', listen)
    self:on('exited', stop)
    self:once('destroy', stop)

    if self.isIn then
        listen()
    end

    return self
end

function ZoneTarget:SetBones()
    Validate.Fail('a zone has no bones')
end

function ZoneTarget:_supportsPrompt()
    return true
end

function ZoneTarget:_release()
    self.isIn = false
end

function ZoneTarget:_selectors()
    return { { 'zone' } }
end

m.Target = Target
m.ModelTarget = ModelTarget
m.EntityTarget = EntityTarget
m.TypeTarget = TypeTarget
m.ZoneTarget = ZoneTarget
