--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Role = {}
local __instance = {
    __index = Role,
    __type = 'Role',
}

local ROLE_COLLECTION <const> = 'admin_roles'

function Role.New(id, position, name, permissions)
    local self = setmetatable(EventBase(), __instance)

    self.id = id
    self.position = math.floor(tonumber(position) or 0)
    self.name = name or 'Unknown'
    self.permissions = permissions or {}
    self.permissionsById = Utils.Table.MakeSet(self.permissions)

    return self
end

setmetatable(Role, {
    __index = EventBase,
    __call = function(_, ...)
        return Role.New(...)
    end,
})

function Role:DbGetId()
    return self.id
end

function Role:HasPermission(permissionId)
    return self.permissionsById[permissionId] == true
end

function Role:GetPermissions()
    return self.permissions
end

function Role:SetPermissions(permissions)
    local oldPermissions = self.permissions

    self.permissions = permissions or {}
    self.permissionsById = Utils.Table.MakeSet(self.permissions)

    self:emit('permissionsUpdated', self.permissions, oldPermissions)
    return self
end

function Role:GetName()
    return self.name
end

function Role:Rename(name)
    local oldName = self.name

    if oldName == name then
        return self
    end

    self.name = name
    self:emit('renamed', name, oldName)

    return self
end

function Role:SetPosition(position)
    local oldPosition = self.position

    position = math.floor(tonumber(position) or 0)

    if oldPosition == position then
        return self
    end

    self.position = position
    self:emit('positionUpdated', position, oldPosition)

    return self
end

function Role:ToClient()
    return {
        id = self.id,
        position = self.position,
        name = self.name,
        permissions = self.permissions,
    }
end

function Role:GetDocument()
    return {
        id = self.id,
        position = self.position,
        name = self.name,
        permissions = self.permissions,
        updatedAt = os.time(),
    }
end

function Role:Save()
    local document = DB.Get(ROLE_COLLECTION, self.id) or { id = self.id, createdAt = os.time() }
    document.position = self.position
    document.name = self.name
    document.permissions = self.permissions
    document.updatedAt = os.time()

    return DB.Set(ROLE_COLLECTION, self.id, document)
end

function Role:Destroy()
    self:emit('destroyed')
    DB.Delete(ROLE_COLLECTION, self.id)
end

SEED.Classes = SEED.Classes or {}
SEED.Classes.AdminRole = Role

return Role
