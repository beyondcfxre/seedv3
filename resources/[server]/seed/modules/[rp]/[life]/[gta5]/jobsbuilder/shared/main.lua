--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

m:LoadConfig('shared/config.lua', false, nil)

m.EmergencyAlertType = {
    POLICE = 1,
    GOVERNMENT = 2
}

m.Errors = {
    [0x1] = 'generic_error',
    [0x2] = 'already_rated_society',
    [0x3] = 'not_enough_perms'
}

function m.IsInterimSchema(schemaName)
    local name <const> = (schemaName == nil or schemaName == '') and 'basic' or schemaName

    for _, interimSchema in ipairs(m:CFG().InterimSchemas or {}) do
        if interimSchema == name then
            return true
        end
    end

    return false
end

function m.GetWorldJobBySocietyId(societyId)
    for _, schema in pairs(m.SchemaManager:GetAll()) do
        local node = schema:GetWorldNodeFromSocietyId(societyId)
        if node then
            return node
        end
    end

    return nil
end

m:OnStart(function()
    for _, schema in pairs(m.SchemaManager:GetAll()) do
        schema:BindWorldManager()
    end
end)

m:On('settingsInit', function(settingsId)
    local schema = m.SchemaManager:GetFromSettingsId(settingsId)
    if schema then
        schema:emit('settingsInit')
    end
end)

m:On('settingsChanged', function(changed, settingsId)
    local schema = m.SchemaManager:GetFromSettingsId(settingsId)
    if schema then
        schema:emit('settingsChanged', changed)
    end
end)