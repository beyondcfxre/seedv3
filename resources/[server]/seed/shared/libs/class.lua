--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

Class = {}

local rawType = rawtype or type

local function classChainContains(class, target)
    local targetName = nil
    if rawType(target) == 'table' then
        targetName = target.__className or target.__type
    elseif rawType(target) == 'string' then
        targetName = target
    else
        return false
    end

    if not targetName then
        return false
    end

    local cls = class
    while cls do
        local name = cls.__className
        if name == targetName then
            return true
        end

        if not name then
            local mt = getmetatable(cls)
            if rawType(mt) == 'table' and rawType(mt.__index) == 'table' then
                cls = mt.__index
                goto continue
            else
                return false
            end
        end

        cls = cls.__parent
        ::continue::
    end

    return false
end

local function resolveParentNew(parent)
    if rawType(parent) ~= 'table' then
        return nil
    end
    if rawType(rawget(parent, 'New')) == 'function' then
        return rawget(parent, 'New')
    end
    local v = parent.New
    if rawType(v) == 'function' then
        return v
    end
    return nil
end

local function identityTransform(...)
    return ...
end

local function buildInstanceMeta(class, name, extraMeta)
    local meta = {
        __index = class,
        __type = name,
    }

    meta.__tostring = function(self)
        return ('<%s>'):format(name)
    end

    if rawType(extraMeta) == 'table' then
        for k, v in pairs(extraMeta) do
            meta[k] = v
        end
    end

    return meta
end

local function trackInstance(class, instance)
    local mode = class.__tracked
    if not mode then
        return
    end

    if rawType(mode) == 'function' then
        local key = mode(instance)
        if key ~= nil then
            class.Instances[key] = instance
        end
    else
        class.Instances[#class.Instances + 1] = instance
    end
end

local function abstractError(className, what)
    error(('%s is not instantiable: %s is abstract (no driver loaded for %s).'):format(
        what, className, className
    ), 3)
end

function Class.Define(name, opts)
    assert(rawType(name) == 'string' and #name > 0,
        'Class.Define: `name` must be a non-empty string')

    opts = opts or {}
    assert(rawType(opts) == 'table', 'Class.Define: `opts` must be a table')

    local parent = opts.extends
    if parent ~= nil then
        assert(rawType(parent) == 'table',
            ('Class.Define(%q): `extends` must be a class table'):format(name))

        if parent.__final then
            error(('Class.Define(%q): cannot extend final class %s'):format(
                name, parent.__className or '<unknown>'
            ), 2)
        end
    end

    local class = {}

    class.__className = name
    class.__parent = parent
    class.__abstract = opts.abstract == true
    class.__tracked = opts.tracked or false
    class.__final = opts.final == true
    class.__manual = opts.manual == true
    class.__superTransform = opts.super
    class.__extensionHooks = {}

    class.Super = parent

    if class.__tracked then
        class.Instances = {}
    end

    class.__instanceMeta = buildInstanceMeta(class, name, opts.metatable)

    function class.isA(self, target)
        local mt = getmetatable(self)
        if rawType(mt) ~= 'table' then return false end
        local cls = mt.__index
        if rawType(cls) ~= 'table' then return false end
        return classChainContains(cls, target)
    end

    function class.getClassName(self)
        local mt = getmetatable(self)
        return mt and mt.__type or nil
    end

    function class.getClass(self)
        local mt = getmetatable(self)
        return mt and mt.__index or nil
    end

    function class.NewInstance(self)
        if self.__abstract then
            abstractError(self.__className, ('%s:NewInstance()'):format(self.__className))
        end
        return setmetatable({}, self.__instanceMeta)
    end

    function class.Adopt(self, instance)
        if self.__abstract then
            abstractError(self.__className, ('%s:Adopt()'):format(self.__className))
        end
        if rawType(instance) ~= 'table' then
            error(('%s:Adopt expects a table instance'):format(self.__className), 2)
        end
        setmetatable(instance, self.__instanceMeta)
        return instance
    end

    function class.Track(self, instance)
        trackInstance(self, instance)
        return instance
    end

    function class.RegisterExtension(self, ext)
        if rawType(ext) ~= 'table' then return self end

        if rawType(ext.methods) == 'table' then
            for k, v in pairs(ext.methods) do
                rawset(self, k, v)
            end
        end

        if rawType(ext.hooks) == 'table' then
            for hookName, hookFn in pairs(ext.hooks) do
                if rawType(hookFn) == 'function' then
                    local hooks = self.__extensionHooks[hookName]
                    if not hooks then
                        hooks = {}
                        self.__extensionHooks[hookName] = hooks
                    end
                    hooks[#hooks + 1] = hookFn
                end
            end
        end

        return self
    end

    function class.EmitHook(self, hookName, ...)
        local hooks = self.__extensionHooks[hookName]
        if not hooks then return self end
        for i = 1, #hooks do
            hooks[i](...)
        end
        return self
    end

    if rawType(opts.mixins) == 'table' then
        for i = 1, #opts.mixins do
            local mixin = opts.mixins[i]
            if rawType(mixin) == 'table' then
                for k, v in pairs(mixin) do
                    if k ~= 'New' then
                        class[k] = v
                    end
                end
            end
        end
    end

    local classMeta = {
        __index = parent,
        __call = function(cls, ...)
            local ctor = rawget(cls, 'New')
            if rawType(ctor) ~= 'function' then
                if cls.__abstract then
                    abstractError(cls.__className, ('%s(...)'):format(cls.__className))
                end
                error(('Class %s has no New constructor — define `function %s:New(...)` first'):format(
                    cls.__className, cls.__className
                ), 2)
            end
            return ctor(...)
        end,
    }

    if not class.__manual then
        classMeta.__newindex = function(t, k, v)
            if k ~= 'New' or rawType(v) ~= 'function' then
                rawset(t, k, v)
                return
            end

            local userBody = v
            t.__newBody = userBody

            if t.__abstract then
                t.__abstract = false
            end

            local function wrappedNew(...)
                if t.__abstract then
                    abstractError(t.__className, ('%s.New(...)'):format(t.__className))
                end

                local self
                local p = t.__parent
                if p then
                    local parentNew = resolveParentNew(p)
                    if not parentNew then
                        error(('Class %s extends %s which has no .New constructor — cannot chain construction. Use { manual = true } to take full control.'):format(
                            t.__className, p.__className or '<unknown>'
                        ), 2)
                    end

                    local parentSelf
                    local transform = t.__superTransform
                    if transform then
                        parentSelf = parentNew(transform(...))
                    else
                        parentSelf = parentNew(...)
                    end
                    self = t:Adopt(parentSelf)
                else
                    self = t:NewInstance()
                end

                userBody(self, ...)
                trackInstance(t, self)
                return self
            end

            rawset(t, 'New', wrappedNew)
        end
    end

    setmetatable(class, classMeta)

    return class
end

function Class.IsClass(x)
    return rawType(x) == 'table' and rawType(rawget(x, '__className')) == 'string'
end

function Class.IsInstance(x)
    if rawType(x) ~= 'table' then return false end
    local mt = getmetatable(x)
    if rawType(mt) ~= 'table' then return false end
    return rawType(mt.__type) == 'string' and rawType(mt.__index) == 'table'
end

function Class.GetClass(instance)
    if rawType(instance) ~= 'table' then return nil end
    local mt = getmetatable(instance)
    return mt and mt.__index or nil
end

function Class.MarkConcrete(class)
    assert(Class.IsClass(class), 'Class.MarkConcrete: argument must be a class')
    class.__abstract = false
end

function Class.Final(class)
    assert(Class.IsClass(class), 'Class.Final: argument must be a class')
    class.__final = true
end
