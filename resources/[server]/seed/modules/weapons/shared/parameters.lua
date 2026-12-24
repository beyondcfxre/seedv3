--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')
local CFG = m:CFG()

m.WeaponsParametersOverrides = {}

m.WeaponParameterFields = {
    name = { type = 'string', maxLength = 30 },
    recoil = { type = 'number', min = 0.0, max = 100.0 },
    anim = { type = 'boolean' },
    damageModifier = { type = 'number', min = 0.0, max = 100.0 },
    infiniteAmmo = { type = 'boolean' },
    safezoneAllowed = { type = 'boolean' },
    hostageAllowed = { type = 'boolean' },
    blockedInput = { type = 'table' },
    icon = { type = 'string', maxLength = 100 },
    canRemove = { type = 'boolean' },
    isIllegal = { type = 'boolean' },
    durability = { type = 'number', min = 1, max = 100000, integer = true }
}

m.MAX_BLOCKED_INPUTS = 20
m.MAX_INPUT_ID = 400

local GROUP_BLOCKED_INPUTS <const> = {
    ['group_heavy'] = { 21, 22 },
    ['group_sniper'] = { 21, 22 },
    ['group_rifle'] = { 22 },
    ['group_mg'] = { 22 },
    ['group_shotgun'] = { 22 }
}

local GROUP_BLOCKED_INPUTS_WHITELIST <const> = {
    weapon_laser = true,
    weapon_laser2 = true
}

local function isValidInputList(inputIds)
    if #inputIds > m.MAX_BLOCKED_INPUTS or Utils.Table.Length(inputIds) ~= #inputIds then
        return false
    end

    local seen = {}

    for i = 1, #inputIds do
        local inputId = inputIds[i]

        if type(inputId) ~= 'number' or inputId ~= math.floor(inputId) or inputId < 0 or inputId > m.MAX_INPUT_ID or seen[inputId] then
            return false
        end

        seen[inputId] = true
    end

    return true
end

function m.SanitizeWeaponParameter(field, value)
    local fieldCfg = m.WeaponParameterFields[field]

    if not fieldCfg or type(value) ~= fieldCfg.type then
        return nil
    end

    if fieldCfg.type == 'number' then
        if value ~= value or value < fieldCfg.min or value > fieldCfg.max or (fieldCfg.integer and value ~= math.floor(value)) then
            return nil
        end

        return fieldCfg.integer and value or Utils.Math.Round(value, 2)
    end

    if fieldCfg.type == 'string' then
        local trimmed = Utils.String.Trim(value)

        return (trimmed ~= '' and trimmed:len() <= fieldCfg.maxLength) and trimmed or nil
    end

    if fieldCfg.type == 'table' then
        return isValidInputList(value) and value or nil
    end

    return value
end

local function durabilityForGroup(group)
    for _, entry in ipairs(CFG.WeaponDurabilityByGroup or {}) do
        if entry.group == group then
            return entry.durability
        end
    end

    return nil
end

local function defaultWeaponIcon(itemName)
    local key = itemName:gsub('^weapon_', '')

    local v3Icon = m.WEAPONS_ICONS_V3 and m.WEAPONS_ICONS_V3[key]

    if v3Icon then
        if type(v3Icon) == 'string' and v3Icon:sub(1, 3) == 'v3/' then
            return v3Icon
        end

        return ('weapons/%s'):format(v3Icon == true and key or v3Icon)
    end

    return (m.WEAPONS_ICONS and m.WEAPONS_ICONS[itemName]) or ('weapons/%s'):format(key)
end

function m.GetWeaponDefaultParameters(weapon)
    local itemName = weapon.hashKey:lower()

    return {
        anim = true,
        canRemove = true,
        isIllegal = true,
        infiniteAmmo = false,
        safezoneAllowed = false,
        hostageAllowed = weapon.group == 'group_pistol',
        durability = durabilityForGroup(weapon.group),
        scoped = weapon.group == 'group_sniper',
        blockedInput = not GROUP_BLOCKED_INPUTS_WHITELIST[itemName] and GROUP_BLOCKED_INPUTS[weapon.group] or nil,
        icon = defaultWeaponIcon(itemName)
    }
end

function m.GetWeaponItemWeight(weapon)
    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]

    if not weapon.canRemove or not weaponGroupCfg then
        return 0.0
    end

    return Utils.Math.Round(weaponGroupCfg.weight, 2)
end

function m.RegisterWeaponBlueprintItem(weapon)
    local itemName = weapon.hashKey:lower()
    local blueprintItemName = ('%s_blueprint'):format(itemName)

    if SEED.DoesItemExist(blueprintItemName) then
        return
    end

    local weaponIcon = weapon.parameters and weapon.parameters.icon or defaultWeaponIcon(itemName)

    SEED.RegisterItem(blueprintItemName, i18n('weapons_blueprint', weapon:GetName() or itemName), {
        category = 'weapon',
        icon = ('blueprint:%s'):format(weaponIcon),
        weight = 0.05,
        isIllegal = true
    })
end

local clientGroupParamMetas = {}

local function getClientGroupParamMeta(group, whitelisted)
    local cacheKey = whitelisted and (group .. ':wl') or group
    local mt = clientGroupParamMetas[cacheKey]
    if not mt then
        mt = {
            __index = {
                anim = true,
                canRemove = true,
                isIllegal = true,
                infiniteAmmo = false,
                safezoneAllowed = false,
                hostageAllowed = group == 'group_pistol',
                durability = durabilityForGroup(group),
                scoped = group == 'group_sniper',
                blockedInput = not whitelisted and GROUP_BLOCKED_INPUTS[group] or nil
            }
        }
        clientGroupParamMetas[cacheKey] = mt
    end
    return mt
end

function m.ApplyWeaponParameters(weapon)
    local itemName = weapon.hashKey:lower()
    local overrides = m.WeaponsParametersOverrides[itemName]
    local parameters

    if not IS_SERVER then
        parameters = setmetatable({
            icon = defaultWeaponIcon(itemName)
        }, getClientGroupParamMeta(weapon.group, GROUP_BLOCKED_INPUTS_WHITELIST[itemName] == true))

        if overrides then
            for field in pairs(m.WeaponParameterFields) do
                if overrides[field] ~= nil then
                    parameters[field] = overrides[field]
                end
            end
        end
    else
        parameters = m.GetWeaponDefaultParameters(weapon)

        if overrides then
            for field in pairs(m.WeaponParameterFields) do
                if overrides[field] ~= nil then
                    parameters[field] = overrides[field]
                end
            end
        end
    end

    weapon:SetParameters(parameters)
    weapon.canRemove = parameters.canRemove

    local labelChanged = parameters.name ~= nil or weapon.renamed
    weapon.renamed = parameters.name ~= nil

    local item = SEED.GetItem(itemName)
    if not item then
        return
    end

    local properties = {
        icon = parameters.icon,
        weight = m.GetWeaponItemWeight(weapon),
        canRemove = weapon.canRemove,
        isIllegal = parameters.isIllegal
    }

    if labelChanged then
        properties.label = weapon:GetName() or itemName

        local blueprintItem = SEED.GetItem(('%s_blueprint'):format(itemName))
        if blueprintItem then
            blueprintItem:Update({ label = i18n('weapons_blueprint', properties.label) })
        end
    end

    item:Update(properties)

    if weapon.canRemove then
        m.RegisterWeaponBlueprintItem(weapon)
    end
end

local function applyAllWeaponsParameters()
    table.wipe(clientGroupParamMetas)

    for _, weapon in pairs(m.Weapons) do
        m.ApplyWeaponParameters(weapon)
    end
end

m:On("settingsInit", applyAllWeaponsParameters)
m:On("settingsChanged", applyAllWeaponsParameters)

function m.SetWeaponParametersOverrides(weaponHashKey, overrides)
    weaponHashKey = weaponHashKey:lower()
    m.WeaponsParametersOverrides[weaponHashKey] = overrides

    local weapon = m.Weapons[weaponHashKey]
    if weapon then
        m.ApplyWeaponParameters(weapon)
    end

    return weapon
end
