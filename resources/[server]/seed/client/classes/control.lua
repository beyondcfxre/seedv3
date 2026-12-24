--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CControl = {}

local __instance = {
    __index = CControl,
    __type = 'CControl'
}

local EVENTS <const> = { pressed = true, released = true }

local JUST_MS <const> = 250

local CLAIM_TTL_MS <const> = 2000

local nextSeq = 0

CControl.NewInstance = function()
    return setmetatable(EventBase(), __instance)
end

function CControl.New(id, name, key, pad, group, game)
    local self = CControl.NewInstance()

    self.id = id
    self.name = name
    self.key = key
    self.pad = pad
    self.group = group
    self.game = game or {}
    self.disabled = false
    self.pressed = false
    self.pressedAt = 0
    self.releasedAt = 0

    self.always = EventBase()

    self.claims = {}

    self.pressCount, self.releaseCount = 0, 0
    self.snapFrame, self.snapPress, self.prevPress, self.snapRelease, self.prevRelease = -1, 0, 0, 0, 0

    return self
end

local function checkEvent(event)
    assert(EVENTS[event], ("CControl: no event '%s' (pressed, released)"):format(tostring(event)))
end

local function add(self, event, fn, opts, once)
    checkEvent(event)
    assert(type(fn) == 'function', ('CControl %s: the listener of %s is not a function'):format(self.id, event))

    local emitter <const> = opts and opts.dead and self.always or self
    local allListeners = emitter.listeners
    if not allListeners then
        allListeners = {}
        emitter.listeners = allListeners
    end

    local list = allListeners[event]
    if not list then
        list = {}
        allListeners[event] = list
    end

    nextSeq = nextSeq + 1
    list[#list + 1] = {
        fn = fn,
        once = once or nil,
        seq = nextSeq,
        exclusive = opts and opts.exclusive or nil
    }
end

function CControl:on(event, fn, opts)
    add(self, event, fn, opts, false)

    return self
end

function CControl:once(event, fn, opts)
    add(self, event, fn, opts, true)

    return self
end

function CControl:removeListener(event, fn)
    EventBase.removeListener(self, event, fn)
    EventBase.removeListener(self.always, event, fn)

    return self
end

local function ownerOf(self, event, dead)
    local owner = nil
    local claims <const> = self.claims
    local now <const> = GetGameTimer()

    for i = #claims, 1, -1 do
        local claim <const> = claims[i]

        if claim.released or now - claim.seenAt > CLAIM_TTL_MS then
            table.remove(claims, i)
        elseif not owner or claim.seq > owner.seq then
            owner = claim
        end
    end

    for _, emitter in ipairs({ self, self.always }) do
        local list <const> = emitter.listeners and emitter.listeners[event]

        if list and not (dead and emitter == self) then
            for i = 1, #list do
                local listener <const> = list[i]

                if listener.exclusive and (not owner or listener.seq > owner.seq) then
                    owner = listener
                end
            end
        end
    end

    return owner
end

local function run(self, listener, event, heldMs)
    if listener.once then
        self:removeListener(event, listener.fn)
    end

    local fn <const> = listener.fn

    Citizen.CreateThreadNow(function()
        fn(heldMs)
    end)
end

local function dispatch(self, event, heldMs)
    local dead <const> = CPlayer().Dead == true
    local aliveList <const> = not dead and self.listeners and self.listeners[event] or nil
    local alwaysList <const> = self.always.listeners and self.always.listeners[event]

    if not aliveList and not alwaysList then
        return
    end

    local owner <const> = ownerOf(self, event, dead)

    if owner then
        if not owner.control then
            run(self, owner, event, heldMs)
        end

        return
    end

    if aliveList then
        for i = 1, #aliveList do
            run(self, aliveList[i], event, heldMs)
        end
    end

    if alwaysList then
        for i = 1, #alwaysList do
            run(self, alwaysList[i], event, heldMs)
        end
    end
end

function CControl:_press()
    self.pressed = true
    self.pressCount = self.pressCount + 1
    self.pressedAt = GetGameTimer()

    dispatch(self, 'pressed')
end

function CControl:_release(accepted)
    local now <const> = GetGameTimer()
    local heldMs <const> = self.pressed and now - self.pressedAt or 0

    self.pressed = false

    if not accepted then
        return
    end

    self.releaseCount = self.releaseCount + 1
    self.releasedAt = now

    dispatch(self, 'released', heldMs)
end

local function snapshot(self)
    local frame <const> = GetFrameCount()

    if self.snapFrame ~= frame then
        self.snapFrame = frame
        self.prevPress, self.snapPress = self.snapPress, self.pressCount
        self.prevRelease, self.snapRelease = self.snapRelease, self.releaseCount
    end
end

local function justHappened(self, event, opts, claim)
    local dead <const> = opts and opts.dead == true

    if claim then
        claim.seenAt = GetGameTimer()

        if claim.released or ownerOf(self, event, dead) ~= claim then
            return false
        end
    end

    snapshot(self)

    if event == 'pressed' then
        return self.snapPress ~= self.prevPress and GetGameTimer() - self.pressedAt < JUST_MS and (dead or not CPlayer().Dead)
    end

    return self.snapRelease ~= self.prevRelease and GetGameTimer() - self.releasedAt < JUST_MS and (dead or not CPlayer().Dead)
end

function CControl:IsPressed(opts)
    return self.pressed and (opts ~= nil and opts.dead == true or not CPlayer().Dead)
end

function CControl:JustPressed(opts)
    return justHappened(self, 'pressed', opts)
end

function CControl:JustReleased(opts)
    return justHappened(self, 'released', opts)
end

function CControl:Flush()
    self.snapFrame = GetFrameCount()
    self.snapPress, self.prevPress = self.pressCount, self.pressCount
    self.snapRelease, self.prevRelease = self.releaseCount, self.releaseCount
end

local Claim = {}
Claim.__index = Claim

function CControl:Claim()
    nextSeq = nextSeq + 1

    local claim <const> = setmetatable({ control = self, seq = nextSeq, seenAt = GetGameTimer(), released = false }, Claim)

    self.claims[#self.claims + 1] = claim

    return claim
end

function Claim:JustPressed(opts)
    return justHappened(self.control, 'pressed', opts, self)
end

function Claim:JustReleased(opts)
    return justHappened(self.control, 'released', opts, self)
end

function Claim:IsPressed(opts)
    self.seenAt = GetGameTimer()

    return not self.released and ownerOf(self.control, 'pressed', opts ~= nil and opts.dead == true) == self and self.control:IsPressed(opts)
end

function Claim:Release()
    self.released = true
end

function CControl:Wait(event, timeoutMs, opts)
    checkEvent(event)

    local waiting <const> = promise.new()
    local done = false

    local function finish(value)
        if not done then
            done = true
            waiting:resolve(value)
        end
    end

    local function onEvent(heldMs)
        finish(event == 'released' and heldMs or true)
    end

    self:once(event, onEvent, opts)

    if timeoutMs then
        SetTimeout(timeoutMs, function()
            finish(false)
        end)
    end

    local result <const> = Citizen.Await(waiting)

    if result == false then
        self:removeListener(event, onEvent)
    end

    return result
end

function CControl:Hold(ms, onProgress, opts)
    if not self:IsPressed(opts) then
        self:Wait('pressed', nil, opts)
    end

    local startedAt <const> = self.pressedAt

    while self:IsPressed(opts) do
        local heldMs <const> = GetGameTimer() - startedAt

        if heldMs >= ms then
            return true
        end

        if onProgress then
            onProgress(heldMs / ms)
        end

        Wait(0)
    end

    return false
end

function CControl:DisableGameActionThisFrame()
    local game <const> = self.game

    for i = 1, #game do
        DisableControlAction(0, game[i], true)
    end
end

function CControl:GetHashBinding()
    return GTA5.GetControlHashBinding(self.id)
end

local function count(emitter, event)
    local list <const> = emitter.listeners and emitter.listeners[event]

    return list and #list or 0
end

function CControl:Describe()
    local exclusive = 0

    for _, emitter in ipairs({ self, self.always }) do
        if emitter.listeners then
            for _, list in pairs(emitter.listeners) do
                for i = 1, #list do
                    if list[i].exclusive then
                        exclusive = exclusive + 1
                    end
                end
            end
        end
    end

    return {
        id = self.id,
        name = self.name,
        key = self.key[2],
        pad = self.pad and self.pad[2] or nil,
        pressed = self.pressed,
        blocked = self.blocked and ('%s, %d ms ago'):format(self.blocked, GetGameTimer() - self.blockedAt) or nil,
        pressedListeners = count(self, 'pressed') + count(self.always, 'pressed'),
        releasedListeners = count(self, 'released') + count(self.always, 'released'),
        exclusiveListeners = exclusive,
        claims = #self.claims
    }
end

setmetatable(CControl, {
    __index = EventBase,
    __call = function(self, ...)
        return CControl.New(...)
    end
})

SEED.Classes.CControl = CControl
