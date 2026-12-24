--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Module = {}
local __instance = {
    __index = function(t, k)
        if Module[k] then
            return Module[k]
        end

        return t:Get(k)
    end,
    __newindex = function(t, k, v)
        if type(v) == 'function' then
            rawset(t, k, v)
            return
        end

        t:Set(k, v)
    end,
    __type = "Module"
}

function Module.New(name, path, configFiles)
    local self = {}

    self.__vars__ = {}
    self.eventManager = EventBase()

    self.name = name
    self.moduleEventNamePrefix = name .. ":"
    self.path = path
    self.description = "Undefined"
    self.author = "Unknown"
    self.version = "1.0.0"
    self.dependencies = {}
    self.state = "uninitialized"

    self.configFiles = configFiles or {}
    self.loadedConfigFiles = {}
    self.configFileEnvs = {}
    self.cfg = {}

    Module.ExtendNew(self)

    setmetatable(self, __instance)

    return self
end

function Module:ExtendNew()
end

function Module:GetName()
    return self.name
end

function Module:Description(description)
    assert(type(description) == "string", "Module:Description expects 'description' as a 'string'")
    self.description = description
    return self
end

function Module:Author(author)
    assert(type(author) == "string", "Module:Author expects 'author' as a 'string'")
    self.author = author
    return self
end

function Module:Version(version)
    assert(type(version) == "string", "Module:Version expects 'version' as a 'string'")
    self.version = version
    return self
end

function Module:Dependency(name)
    assert(type(name) == "string", "Module:Dependency expects 'name' as a 'string'")
    local foundIndex = Utils.Table.IndexOf(self.dependencies, name)

    if foundIndex ~= -1 then
        IO.Warn(("Can't register Module '%s' dependency '%s' cause it's already registered"):format(self.name, name))
        return false
    end

    table.insert(self.dependencies, name)
    return self
end

function Module:Start()
    if self.state == "started" or self.state == "starting" then
        return self
    end

    CreateThread(function()
        while self.state == "stopping" do
            Wait(0)
        end

        self.state = "starting"
        IO.Debug(("Module '%s' starting..."):format(self.name))
        self:Emit('start')
        self.state = "started"
        self:Emit('started')
        IO.Info(("Module '%s' started!"):format(self.name))
    end)

    return self
end

function Module:Stop()
    if self.state == "stopped" or self.state == "stopping" or self.state == "uninitialized" then
        return self
    end

    Citizen.CreateThreadNow(function()
        while self.state == "starting" do
            Wait(0)
        end

        self.state = "stopping"
        IO.Debug(("Module '%s' stopping..."):format(self.name))
        self:Emit('stop')
        self.state = "stopped"
        self:Emit('stopped')
        IO.Info(("Module '%s' stopped!"):format(self.name))
    end)

    return self
end

function Module:OnStart(cb)
    self:On('start', cb)
    return self
end

function Module:OnStarted(cb)
    self:On('started', cb)
    return self
end

function Module:OnStop(cb)
    self:On('stop', cb)
    return self
end

function Module:OnStopped(cb)
    self:On('stopped', cb)
    return self
end

function Module:GetPath()
    return self.path
end

function Module:GetCfxNuiPath(filePath)
    if filePath then
        return ("https://cfx-nui-%s/%s/%s"):format(GetCurrentResourceName(), self:GetPath(), filePath)
    end

    return ("https://cfx-nui-%s/%s"):format(GetCurrentResourceName(), self:GetPath())
end

function Module:LoadDataFile(file)
    return Utils.EvalFile(GetCurrentResourceName(), ("%s/data/%s"):format(self:GetPath(), file), { vector3 = vector3, rageE = rageE })
end

do
    local seedEventNamePrefix = "seed:"
    function Module:EventFormatter(eventName, withoutPrefix)
        return withoutPrefix and self.moduleEventNamePrefix .. eventName or seedEventNamePrefix .. self.moduleEventNamePrefix .. eventName
    end
end

function Module:Thread(threadFunction)
    if not threadFunction then
        IO.Error(("Module '%s' #Thread expects 'threadFunction' as a 'function'"):format(self.name))
        return self
    end

    CreateThread(threadFunction)
    return self
end

function Module:ThreadNow(threadFunction)
    if not threadFunction then
        IO.Error(("Module '%s' #Thread expects 'threadFunction' as a 'function'"):format(self.name))
        return self
    end

    Citizen.CreateThreadNow(threadFunction)
    return self
end

function Module:RemoveListener(eventName, fn)
    self.eventManager:removeListener(eventName, fn)
    return self
end

function Module:RemoveListeners(eventName)
    self.eventManager:removeListeners(eventName)
    return self
end

function Module:On(eventName, eventRoutine)
    return self.eventManager:on(eventName, eventRoutine)
end

function Module:Once(eventName, eventRoutine)
    return self.eventManager:once(eventName, eventRoutine)
end

function Module:EmitSync(eventName, ...)
    self.eventManager:emitSync(eventName, ...)
    return self
end

function Module:Emit(eventName, ...)
    self.eventManager:emit(eventName, ...)
    return self
end

function Module:OnNet(eventName, eventRoutine) return self end

if IS_SERVER then
    function Module:EmitClient(eventName, playerId, ...) return self end

    function Module:EmitClients(eventName, playersId, ...) return self end

    function Module:EmitClientsMap(eventName, playersIdMap, exceptId, ...) return self end

    function Module:EmitLatentClient(eventName, playerId, bps, ...) return self end

    function Module:EmitLatentClients(eventName, playersId, bps, ...) return self end

    function Module:OnNetCb(eventName, eventRoutine) return self end

    function Module:RegisterServerCallback(eventName, eventRoutine) return self end
else
    function Module:EmitServer(eventName, ...) return self end

    function Module:EmitLatentServer(eventName, bps, ...) return self end

    function Module:EmitServerCb(eventName, cb, ...) return self end

    function Module:TriggerServerCallback(eventName, cb, ...) return self end

    function Module:EmitLatentServerCb(eventName, cb, bps, ...) return self end
end

function Module:Get(k)
    return self.__vars__[k]
end

function Module:Set(k, v)
    self.__vars__[k] = v
end

function Module:CFG(v)
    if v == nil then
        return self.cfg
    end

    self.cfg = v
    return nil
end

function Module:LoadConfig(fileName, reload, addonConfigEnv)
    if self.loadedConfigFiles[fileName] and not reload then
        return
    end

    local fullPath = ('%s/%s'):format(self:GetPath(), fileName)
    local configFile = LoadResourceFile(CURRENT_RESOURCE, fullPath)
    if not configFile then
        IO.Warn(("[%s] Can't find config file %s"):format(self:GetName(), fileName))
        return
    end

    if IS_SERVER then
        SEED.LoadedConfigs = SEED.LoadedConfigs or {}
        SEED.LoadedConfigs[fullPath] = true
    end

    local function prepare(source, modCfg, sunk)
        local configEnvFakeModule = setmetatable({}, {
            __index = function(t, k)
                if k ~= 'CFG' then
                    IO.Error(('[%s] Config file %s attempt to access module variable %s'):format(self:GetName(), fileName, k))
                    return nil
                end

                return function(self, v)
                    if v == nil then
                        return setmetatable({}, {
                            __index = function(t2, k2)
                                return modCfg[k2]
                            end,
                            __newindex = function(t2, k2, v2)
                                modCfg[k2] = v2
                            end
                        })
                    end

                    for k2, v2 in pairs(v) do
                        modCfg[k2] = v2
                    end

                    return nil
                end
            end
        })

        local function configEnvMetaGetModule()
            return function(name)
                if name ~= self:GetName() then
                    IO.Error(('[%s] Config file %s attempt to access module %s'):format(self:GetName(), fileName, name))
                    return nil
                end

                return configEnvFakeModule
            end
        end

        local configEnvFakeModules = setmetatable({}, {
            __index = function(t, k)
                if k == 'Get' then
                    return configEnvMetaGetModule()
                end
            end
        })

        local configEnv = table.clone(SEED.GetConfigEnv())

        if addonConfigEnv then
            for k, v in pairs(addonConfigEnv) do
                if ConfigOverrides.IsSink(v) then
                    v = function(id, cfg)
                        sunk[k] = sunk[k] or {}
                        sunk[k][id] = cfg
                    end
                elseif type(v) == 'table' then
                    v = Utils.Table.GetReadOnlyRef(v, true)
                end

                configEnv[k] = v
            end
        end

    	setmetatable(configEnv, {
    		__index = function(t, k)
                if k == 'iAm' then
                    return configEnvMetaGetModule()
                elseif k == 'Modules' then
                    return configEnvFakeModules
                elseif modCfg[k] then
                    return modCfg[k]
                end

                IO.Error(('[%s] Can\'t find variable %s in config file %s'):format(self:GetName(), k, fileName))
    		end,
            __newindex = function(t, k, v)
                modCfg[k] = v
            end
    	})

        return load(source, '@' .. fullPath, 't', configEnv)
    end

    local sunk = {}
    local func, err = prepare(configFile, self:CFG(), sunk)
    if not func then
        IO.Error(('[%s] Can\'t load config file %s\nError: %s'):format(self:GetName(), fileName, err))
        return
    end

    func()

    local key = ('%s/%s'):format(self:GetName(), fileName)
    if IS_SERVER then
        ConfigOverrides.Own(fullPath, key, function(source)
            local scratch, scratchSunk = ConfigOverrides.Clone(self:CFG()), {}
            local chunk, loadErr = prepare(source, scratch, scratchSunk)
            if not chunk then return nil, loadErr end

            local ok, runErr = pcall(chunk)
            if not ok then return nil, runErr end

            for name, byId in pairs(scratchSunk) do scratch[name] = byId end
            return scratch
        end)
    end

    local cfg = self:CFG()
    for name, byId in pairs(sunk) do cfg[name] = byId end
    ConfigOverrides.ApplyTo(key, cfg)
    for name, byId in pairs(sunk) do
        cfg[name] = nil
        for id, value in pairs(byId) do addonConfigEnv[name].fn(id, value) end
    end

    self.loadedConfigFiles[fileName] = true
    self.configFileEnvs[fileName] = addonConfigEnv
end

function Module:LoadConfigs(addonConfigEnv)
    for i = 1, #self.configFiles do
        self:LoadConfig(self.configFiles[i], false, addonConfigEnv)
    end
end

function Module:ReloadConfigs()
    local fileNames = {}

    for fileName in pairs(self.loadedConfigFiles) do
        fileNames[#fileNames + 1] = fileName
    end

    table.sort(fileNames)

    for i = 1, #fileNames do
        self:LoadConfig(fileNames[i], true, self.configFileEnvs[fileNames[i]])
    end
end

function Module:Destroy()
    table.wipe(self)
end

Modules = {}
Modules.ListByName = {}
Modules.List = {}

local moduleNameTrieRoot = { children = {} }

local function moduleNameTrieInsert(path, name)
    local node = moduleNameTrieRoot

    for segment in path:gmatch('[^/]+') do
        local child = node.children[segment]
        if not child then
            child = { children = {} }
            node.children[segment] = child
        end
        node = child
    end

    node.moduleName = name
end

local function moduleNameTrieRemove(path)
    local node = moduleNameTrieRoot

    for segment in path:gmatch('[^/]+') do
        local child = node.children[segment]
        if not child then
            return
        end
        node = child
    end

    node.moduleName = nil
end

function Modules.GetModuleNameByFilePath(filePath)
    if type(filePath) ~= 'string' then
        return nil
    end

    local node = moduleNameTrieRoot
    local lastMatch = nil

    for segment in filePath:gmatch('[^/]+') do
        local child = node.children[segment]
        if not child then
            break
        end

        node = child
        if node.moduleName then
            lastMatch = node.moduleName
        end
    end

    return lastMatch
end

local moduleNameByCallerSource = {}

local CFX_SOURCE_PREFIX <const> = '@@' .. (CURRENT_RESOURCE or '') .. '/'
local CFX_SOURCE_PREFIX_LEN <const> = #CFX_SOURCE_PREFIX

local function sourceToFilePath(source)
    if source:sub(1, CFX_SOURCE_PREFIX_LEN) == CFX_SOURCE_PREFIX then
        return source:sub(CFX_SOURCE_PREFIX_LEN + 1)
    end

    return nil
end

function Modules.GetCallerModuleName(stackLevel)
    local info = debug.getinfo((stackLevel or 1) + 1, 'S')
    if not info then
        return nil
    end

    local source = info.source
    if not source then
        return nil
    end

    local cached = moduleNameByCallerSource[source]
    if cached then
        return cached
    end

    local filePath = sourceToFilePath(source)
    if not filePath then
        return nil
    end

    local moduleName = Modules.GetModuleNameByFilePath(filePath)
    if moduleName then
        moduleNameByCallerSource[source] = moduleName
    end

    return moduleName
end

function Modules.Get(name, needed)
    assert(type(name) == "string", "Modules.Get expects 'name' as a 'string'")
    local module = Modules.ListByName[name]

    if not module then
        if needed then
            IO.Error(("Modules.Get / Can't get Module '%s' cause it's not registered"):format(name))
        end

        return nil
    end

    return module
end

function Modules.iAm(name)
    assert(type(name) == "string", "Modules.iAm expects 'name' as a 'string'")
    local module = Modules.ListByName[name]

    if not module then
        IO.Warn(("Modules.iAm / Can't get Module '%s' cause it's not registered"):format(name))
        return nil
    end

    return module
end

iAm = Modules.iAm

function Modules.Register(name, path, configFiles)
    assert(type(name) == "string", "Modules.Register expects 'name' as a 'string'")
    assert(type(path) == "string", "Modules.Register expects 'path' as a 'string'")

    if Modules.ListByName[name] then
        IO.Warn(("Modules.Register / Can't register Module '%s' cause it's already registered"):format(name))
        return nil
    end

    local module = Module.New(name, path, configFiles)

    Modules.List[#Modules.List + 1] = module
    Modules.ListByName[name] = module
    moduleNameTrieInsert(path, name)

    IO.Debug(("Module '%s' successfully registered"):format(name))

    return module
end

function Modules.Unregister(name)
    assert(type(name) == "string", "Modules.Unregister expects 'name' as a 'string'")
    local moduleIdx = -1

    for i = 1, #Modules.List do
        if Modules.List[i].name == name then
            moduleIdx = i
            break
        end
    end

    if moduleIdx == -1 then
        IO.Warn(("Modules.Unregister / Can't unregister Module '%s' cause it's not registered"):format(name))
        return false
    end

    local module = Modules.ListByName[name]
    moduleNameTrieRemove(module.path)

    table.remove(Modules.List, moduleIdx)
    Modules.ListByName[name] = nil

    module:Destroy()
    IO.Debug(("Module '%s' successfully unregistered"):format(name))

    return true
end

function Modules.GetList()
    return Modules.List
end

function Modules.AreAllStarted()
    for i = 1, #Modules.List do
        local state = Modules.List[i].state
        if state ~= 'started' and state ~= 'stopped' then
            return false
        end
    end

    return true
end

Modules.Module = Module

setmetatable(Modules, {
    __call = function(self, ...)
        return Modules.Register(...)
    end
})