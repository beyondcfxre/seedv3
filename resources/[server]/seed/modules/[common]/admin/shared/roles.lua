local m = iAm('admin')

m.Roles = {}

if IS_SERVER then
    function m.RegisterRole(role)
        m.Roles[role:DbGetId()] = role

        role:once('destroyed', function()
            m.Roles[role:DbGetId()] = nil
        end)

        m:Emit('role:init', role)
    end
else
    function m.RegisterRole(role)
        m.Roles[role:DbGetId()] = role

        role:once('destroyed', function()
            m.Roles[role:DbGetId()] = nil
        end)

        m:Emit('crole:init', role)
    end
end

function m.GetRoles()
    return m.Roles
end

function m.GetRole(roleId)
    return m.Roles[roleId]
end

function m.DoesRoleExists(roleId)
    return m.Roles[roleId] ~= nil
end

function m.GetHighestPlayerRole(playerRoles)
    local highestRole = nil

    for i = 1, #playerRoles do
        local role = m.GetRole(playerRoles[i].id)

        if role and (highestRole == nil or role.position > highestRole.position) then
            highestRole = role
        end
    end

    return highestRole
end