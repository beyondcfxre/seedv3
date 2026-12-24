--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditorMod = Modules.Get('world-editor')

local SETTINGS_ID_PREFIX <const> = 'jobsbuilder:'

local Schema = {}
local __instance = {
    __index = function(t, k)
        if Schema[k] then
            return Schema[k]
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
    __type = "Schema"
}

function Schema.New(name)
    local self = EventBase()

    self.__vars__ = {}

    self.name = name
    self.label = nil
    self.description = nil
    self.author = 'Unknown'
    self.isOpened = false

    self.jobsActive = {}
    self.jobsDormant = {}

    self.defineds = {}
    self.addonFields = {}

    self.nodesBySocietyId = {}

    setmetatable(self, __instance)

    return self
end

function Schema:Label(label)
    assert(type(label) == 'string', "Schema:Label expects 'label' as a 'string'")
    self.label = label
    return self
end

function Schema:Description(description)
    assert(type(description) == 'string', "Schema:Description expects 'description' as a 'string'")
    self.description = description
    return self
end

function Schema:Author(author)
    assert(type(author) == 'string', "Schema:Author expects 'author' as a 'string'")
    self.author = author
    return self
end

function Schema:ActivateJob(job)
    if not self.jobsActive[job] then
        self.jobsActive[job] = true
        self:emit('activatedJob', job)
    else
        self:emit('reactivatedJob', job)
    end

    return self
end

function Schema:GetName()
    return self.name
end

function Schema:DeactivateJob(job)
    self.jobsActive[job] = nil
    self.jobsDormant[job] = nil
    self:emit('deactivatedJob', job)
    return self
end

function Schema:SleepJob(job)
    if self.jobsActive[job] then
        self.jobsActive[job] = nil
        self.jobsDormant[job] = true
    end

    return self
end

function Schema:WakeJob(job)
    if not self.jobsDormant[job] then
        return self:ActivateJob(job)
    end

    self.jobsDormant[job] = nil
    self.jobsActive[job] = true

    return self
end

function Schema:IsJobActive(job)
    return self.jobsActive[job] ~= nil
end

function Schema:GetJobsActive()
    return self.jobsActive
end

if IS_SERVER then
    function Schema:IsActiveForCharacter(character)
        local societies = character:GetSocieties()

        for i = 1, #societies do
            local society = societies[i]

            if society.type == 'job' and self.jobsActive[society] then
                return true
            end
        end

        return false
    end
else
    function Schema:IsActive()
        return next(self.jobsActive) ~= nil
    end
end

function Schema:Define(name, fn)
    assert(type(name) == 'string', "Schema:Define expects 'name' as a 'string'")
    assert(type(fn) == 'function', "Schema:Define expects 'fn' as a 'function'")
    self.defineds[name] = fn
    return self
end

Schema.Def = Schema.Define

function Schema:IsDefined(name)
    assert(type(name) == 'string', "Schema:IsDefined expects 'name' as a 'string'")
    return not not self.defineds[name]
end

Schema.IsDef = Schema.IsDefined

function Schema:CallDefinition(name, ...)
    assert(type(name) == 'string', "Schema:CallDefinition expects 'name' as a 'string'")
    self.defineds[name](...)
    return self
end

Schema.CallDef = Schema.CallDefinition

function Schema:AddonFields(addonFields)
    assert(type(addonFields) == 'table', "Schema:AddonFields expects 'addonFields' as a 'table'")

    for i = 1, #addonFields do
        self:AddonField(addonFields[i])
    end

    return self
end

function Schema:AddonField(addonField)
    assert(type(addonField) == 'table', "Schema:AddonField expects 'addonField' as a 'table'")
    self.addonFields[#self.addonFields + 1] = addonField
    return self
end

function Schema:GetSettingsId()
    return SETTINGS_ID_PREFIX .. self.name
end

function Schema:Settings(settingsSchema)
    assert(type(settingsSchema) == 'table', "Schema:Settings expects 'settingsSchema' as a 'table'")

    local migrate = settingsSchema.migrate

    settingsSchema.migrate = nil

    if migrate then
        self.__vars__.settingsMigrate = migrate

        if self.__vars__.rawCfg then
            self:Set('cfg', self.__vars__.rawCfg)
        end
    end

    if not worldEditorMod then
        return self
    end

    local settingsId = self:GetSettingsId()
    settingsSchema.label = settingsSchema.label or self.label or self.name
    settingsSchema.description = settingsSchema.description or self.description
    settingsSchema.folder = 'jobs'
    settingsSchema.id = settingsId
    settingsSchema.nodeTypes = { self.name }

    worldEditorMod.RegisterSettingsTarget(settingsId, m:GetName(), function()
        return self:Get('cfg')
    end)

    if IS_SERVER then
        if worldEditorMod.RegisterSettingsSchema then
            worldEditorMod.RegisterSettingsSchema(settingsSchema)
        end

        if migrate and worldEditorMod.RegisterSettingsMigration then
            worldEditorMod.RegisterSettingsMigration(('config.jobsbuilder.%s:settings'):format(self.name), settingsId, migrate)
        end
    end

    return self
end

function Schema:Get(k)
    return self.__vars__[k]
end

function Schema:Set(k, v)
    if k == 'cfg' and type(v) == 'table' then
        local migrate = self.__vars__.settingsMigrate
        self.__vars__.rawCfg = v

        if migrate then
            local ok, migrated = pcall(migrate, v)

            if ok and type(migrated) == 'table' then
                local merged = {}

                for key, value in pairs(v) do
                    merged[key] = value
                end

                for key, value in pairs(migrated) do
                    merged[key] = value
                end

                v = merged
            end
        end
    end

    self.__vars__[k] = v
    return self
end

function Schema:GetCfxNuiPath()
    return ("https://cfx-nui-%s/%s/schemas/%s"):format(GetCurrentResourceName(), m:GetPath(), self.name)
end

function Schema:GetWorldManager()
    if not self.worldManager and worldEditorMod then
        if IS_SERVER then
            self.worldManager = worldEditorMod.WorldRoot:GetNodeManager(self.name)
        else
            self.worldManager = worldEditorMod.GetNodeManager(self.name)
        end
    end

    return self.worldManager
end

function Schema:BindWorldManager()
    local manager = self:GetWorldManager()
    if not manager then
        return
    end

    manager:on('created', function(node)
        self:IndexWorldNode(node)
    end)

    manager:on('destroyed', function(node)
        self:UnindexWorldNode(node)
    end)

    manager:on('updated', function(node)
        m:Emit('jobUpdated', node)
    end)

    for _, node in pairs(manager:GetAllNodes()) do
        self:IndexWorldNode(node)
    end
end

function Schema:GetWorldNodeFromSocietyId(societyId)
    return self.nodesBySocietyId[societyId]
end

function Schema:IndexWorldNode(node)
    if node.societyId then
        self.nodesBySocietyId[node.societyId] = node
    end
end

function Schema:UnindexWorldNode(node)
    if node.societyId then
        self.nodesBySocietyId[node.societyId] = nil
    end
end

local SchemaManager = {}
SchemaManager.childs = {}

function SchemaManager:Register(schema)
    self.childs[schema.name] = schema
end

function SchemaManager:DoesExists(name)
    return not not self.childs[name]
end

function SchemaManager:GetAll()
    return self.childs
end

function SchemaManager:Get(name)
    return self.childs[name]
end

function SchemaManager:GetFromSettingsId(settingsId)
    if type(settingsId) ~= 'string' or settingsId:sub(1, #SETTINGS_ID_PREFIX) ~= SETTINGS_ID_PREFIX then
        return nil
    end

    return self.childs[settingsId:sub(#SETTINGS_ID_PREFIX + 1)]
end

function SchemaManager:emit(name, ...)
    for schemaName, schema in pairs(self.childs) do
        schema:emit(name, ...)
    end
end

setmetatable(Schema, {
    __index = EventBase,
    __call = function(self, name)
        if SchemaManager:DoesExists(name) then
            return SchemaManager:Get(name)
        else
            local schema = Schema.New(name)
            SchemaManager:Register(schema)
            return schema
        end
    end
})

m.Schema = Schema
m.SchemaManager = SchemaManager