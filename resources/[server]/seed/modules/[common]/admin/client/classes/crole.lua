--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local CRole = {}
local __instance = {
    __index = CRole,
    __type = "CRole"
}

function CRole.New(id, position, name, permissions)
    local self = setmetatable(EventBase(), __instance)

    self.id = id
    self.position = position
    self.name = name or "Unknown"
    self.permissions = permissions or { }

    self.permissionsById = Utils.Table.MakeSet(permissions)

    return self
end

function CRole:DbGetId()
    return self.id
end

function CRole:HasPermission(permissionId)
    return self.permissionsById[permissionId] == true
end

function CRole:GetPermissions()
    return self.permissions
end

function CRole:SetPermissions(permissions)
    local oldPermissions = self.permissions
    self.permissions = permissions
    self.permissionsById = Utils.Table.MakeSet(permissions)

    self:emit('permissionsUpdated', permissions, oldPermissions)

    return self
end

function CRole:GetName()
    return self.name
end

function CRole:Rename(name)
    local oldName = self.name
    if oldName == name then
        return self
    end

    self.name = name
    self:emit('renamed', name, oldName)

    return self
end

function CRole:SetPosition(position)
    local oldPosition = self.position
    if oldPosition == position then
        return self
    end

    self.position = position
    self:emit('positionUpdated', position, oldPosition)
    return self
end

setmetatable(CRole, {
    __index = EventBase,
    __call = function(self, ...)
        return CRole.New(...)
    end
})

m.CRole = CRole