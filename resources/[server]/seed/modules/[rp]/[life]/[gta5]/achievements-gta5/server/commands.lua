--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('achievements-gta5')

RegisterCommand('achievement', function(source, args)
    if source ~= 0 then
        local staff = SEED.GetPlayer(source)

        if not staff or not (staff:HasPermission('owner') or staff:HasPermission('access_admin_menu')) then
            return
        end
    end

    local target = tonumber(args[1])
    local key = args[2]
    local def = key and m.Definitions[key]

    if not target or not def or not m.IsLoaded(target) then
        local text = 'Usage : /achievement <id joueur> <categorie:id> [valeur]'

        if source == 0 then print(text) else SEED.GetPlayer(source):Notify(text) end
        return
    end

    local value = tonumber(args[3])

    if def.legacy then
        m.GrantLegacy(target, key)
    elseif value then
        m.Reach(target, key, value)
    else
        m.Unlock(target, key)
    end
end, false)