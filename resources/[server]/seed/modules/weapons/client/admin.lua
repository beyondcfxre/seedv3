--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

local CFG = m:CFG()

local adminMod = Modules.Get('admin')

local WEAPON_GROUP_LABELS = {}

if IS_GTA5 then
    WEAPON_GROUP_LABELS = {
        ['group_melee'] = i18n("weapons_admin_group_melee"),
        ['group_pistol'] = i18n("pistols"),
        ['group_smg'] = i18n("smgs"),
        ['group_rifle'] = i18n("assault_rifles"),
        ['group_mg'] = i18n("weapons_admin_group_mg"),
        ['group_shotgun'] = i18n("shotguns"),
        ['group_sniper'] = i18n("weapons_admin_group_sniper"),
        ['group_heavy'] = i18n("weapons_admin_group_heavy"),
        ['group_thrown'] = i18n("weapons_admin_group_thrown")
    }
elseif IS_RDR3 then
    WEAPON_GROUP_LABELS = {
        ['group_melee'] = 'Corps à corps',
        ['group_bow'] = 'Arcs',
        ['group_pistol'] = 'Pistolets',
        ['group_revolver'] = 'Revolvers',
        ['group_repeater'] = 'Armes à répétition',
        ['group_rifle'] = 'Fusils',
        ['group_shotgun'] = 'Fusils à pompe',
        ['group_sniper'] = 'Fusils de précision',
        ['group_thrown'] = 'Armes de jet'
    }
end

local OTHER_GROUP_LABEL <const> = i18n("other")
local MAX_SEARCH_RESULTS <const> = 50

local carriableWeapons = {}
local listedWeapons = {}
local listedWeaponsChanged = false

local currentWeapon
local currentValues
local currentDefaults
local currentDraft

local function getWeaponName(weapon)
    return weapon:GetName() or weapon.hashKey
end

adminMod:OnStarted(function()
    local weaponsMenu = SEED.Classes.xMenu('admin_weapons_management', i18n("weapons_admin_management"), i18n("weapons_admin_categories"))

    local weaponsListMenu = SEED.Classes.xMenu('admin_weapons_list', i18n("weapons"), i18n("weapons_admin_weapons_list"))

    local weaponMenu = SEED.Classes.xMenu('admin_weapon_parameters', i18nU("weapon"), i18n("weapons_admin_weapon_parameters"))

    local blockedInputMenu = SEED.Classes.xMenu('admin_weapon_blocked_input', i18n("weapons_admin_blocked_controls"), i18n("weapons_admin_blocked_controls_sub"))

    local function openWeaponsList(fromMenu, label, weapons)
        listedWeapons = weapons
        listedWeaponsChanged = true

        weaponsListMenu.label = label
        weaponsListMenu.description = i18n("weapons_admin_weapons_count", #weapons)

        if fromMenu == weaponsListMenu then
            fromMenu = weaponsMenu
        end

        fromMenu:SwitchTo(weaponsListMenu)
    end

    local function addSearchInput(menu)
        local searchInput = menu:AddInput(i18n("weapons_admin_search_weapon"), nil, i18n("weapons_admin_weapon_name")):SetMaxLength(40):SetMinLength(1)
        searchInput:SetIcon('search')

        searchInput:on('inputChange', function(value)
            searchInput:SetValue(nil)

            local search = value:lower()
            local matches = {}

            for i = 1, #carriableWeapons do
                local weapon = carriableWeapons[i]

                if getWeaponName(weapon):lower():find(search, 1, true) or weapon.hashKey:find(search, 1, true) then
                    matches[#matches + 1] = weapon

                    if #matches >= MAX_SEARCH_RESULTS then
                        break
                    end
                end
            end

            if #matches == 0 then
                GAME.Notification(i18n("weapons_admin_no_match"))
                return
            end

            openWeaponsList(menu, i18n("weapons_admin_search_title", value), matches)
        end)
    end

    weaponsListMenu:on('beforeOpening', function()
        weaponsListMenu:Reset(not listedWeaponsChanged)
        listedWeaponsChanged = false

        addSearchInput(weaponsListMenu)

        for i = 1, #listedWeapons do
            local weapon = listedWeapons[i]

            weaponsListMenu:AddButton(getWeaponName(weapon), weapon.hashKey):SetIcon('crosshair')
                :SetRightText(m.WeaponsParametersOverrides[weapon.hashKey] and i18n("modified") or '')
                :on('buttonPress', function()
                    currentWeapon = weapon
                    currentDefaults = m.GetWeaponDefaultParameters(weapon)
                    currentDraft = table.clone(m.WeaponsParametersOverrides[weapon.hashKey] or {})
                    currentValues = table.clone(currentDefaults)
                    for field, value in pairs(currentDraft) do
                        currentValues[field] = value
                    end
                    currentValues.blockedInput = currentValues.blockedInput and table.clone(currentValues.blockedInput) or {}
                    currentDefaults.name = weapon:GetDefaultName() or weapon.hashKey
                    currentValues.name = getWeaponName(weapon)

                    weaponMenu.label = getWeaponName(weapon)
                    weaponMenu.description = weapon.hashKey

                    weaponsListMenu:SwitchTo(weaponMenu)
                end)
        end

        weaponsListMenu:Refresh()
    end)

    weaponsMenu:on('beforeOpening', function()
        weaponsMenu:Reset(true)
        addSearchInput(weaponsMenu)

        table.wipe(carriableWeapons)

        for _, weapon in pairs(m.Weapons) do
            if m.IsWeaponCarriable(weapon) then
                carriableWeapons[#carriableWeapons + 1] = weapon
            end
        end

        table.sort(carriableWeapons, function(a, b)
            return getWeaponName(a) < getWeaponName(b)
        end)

        local weaponsPerLabel = {}
        local groupLabels = {}

        for i = 1, #carriableWeapons do
            local weapon = carriableWeapons[i]
            local groupLabel = WEAPON_GROUP_LABELS[weapon.group] or OTHER_GROUP_LABEL

            if not weaponsPerLabel[groupLabel] then
                weaponsPerLabel[groupLabel] = {}
                groupLabels[#groupLabels + 1] = groupLabel
            end

            local groupWeapons = weaponsPerLabel[groupLabel]
            groupWeapons[#groupWeapons + 1] = weapon
        end

        table.sort(groupLabels, function(a, b)
            if a == OTHER_GROUP_LABEL or b == OTHER_GROUP_LABEL then
                return b == OTHER_GROUP_LABEL
            end

            return a < b
        end)

        for i = 1, #groupLabels do
            local groupLabel = groupLabels[i]
            local groupWeapons = weaponsPerLabel[groupLabel]

            weaponsMenu:AddButton(('%s (%i)'):format(groupLabel, #groupWeapons)):SetIcon('folder'):SetRightText('➤'):on('buttonPress', function()
                openWeaponsList(weaponsMenu, groupLabel, groupWeapons)
            end)
        end

        weaponsMenu:Refresh()
    end)

    local function populateBlockedInputMenu()
        local blockedInput = currentValues.blockedInput

        blockedInputMenu:Reset()

        local addControlInput = blockedInputMenu:AddInput(i18n("weapons_admin_add_control"), nil, i18n("identifier"))
        addControlInput:SetIcon('plus')

        addControlInput:on('inputChange', function(value)
            addControlInput:SetValue(nil)

            if #blockedInput >= m.MAX_BLOCKED_INPUTS then
                GAME.Notification(i18n("weapons_admin_max_blocked", m.MAX_BLOCKED_INPUTS))
                return
            end

            local inputId = tonumber(value)
            if not inputId or inputId ~= math.floor(inputId) or inputId < 0 or inputId > m.MAX_INPUT_ID then
                GAME.Notification(i18n("weapons_admin_invalid_control"))
                return
            end

            if Utils.Table.Has(blockedInput, inputId) then
                GAME.Notification(i18n("weapons_admin_control_already_blocked"))
                return
            end

            blockedInput[#blockedInput + 1] = inputId
            currentDraft.blockedInput = blockedInput
            populateBlockedInputMenu()
        end)

        for i = 1, #blockedInput do
            blockedInputMenu:AddButton(i18n("weapons_admin_control_number", blockedInput[i]), i18n("weapons_admin_press_remove_control")):SetIcon('gamepad-2'):on('buttonPress', function()
                table.remove(blockedInput, i)
                currentDraft.blockedInput = blockedInput
                populateBlockedInputMenu()
            end)
        end

        blockedInputMenu:Refresh()
    end

    blockedInputMenu:on('beforeOpening', function(preventOpening)
        if not currentValues then
            preventOpening()
            return
        end

        populateBlockedInputMenu()
    end)

    local function addToggleField(field, label, description)
        weaponMenu:AddCheckbox(label, currentValues[field], description):SetIcon('sliders-horizontal'):on('checkboxChange', function(checked)
            currentValues[field] = checked
            currentDraft[field] = checked
        end)
    end

    local function addValueField(field, label, description)
        local fieldCfg = m.WeaponParameterFields[field]

        local function currentText()
            local value = currentValues[field]
            return value ~= nil and tostring(value) or nil
        end

        local item = weaponMenu:AddInput(label, currentText(), i18n("weapons_admin_empty_to_reset"), description):SetIcon('sliders-horizontal'):SetMaxLength(fieldCfg.maxLength)

        item:on('inputChange', function(result)
            local value = nil

            if result ~= '' then
                local input = result

                if fieldCfg.type == 'number' then
                    input = tonumber(result)
                end

                value = m.SanitizeWeaponParameter(field, input)

                if value == nil then
                    GAME.Notification(i18n("weapons_admin_invalid_value", fieldCfg.type == 'number'
                        and i18n("weapons_admin_number_between", fieldCfg.min, fieldCfg.max)
                        or i18n("weapons_admin_max_chars", fieldCfg.maxLength)))
                    item:SetValue(currentText())
                    return
                end
            end

            currentValues[field] = value == nil and currentDefaults[field] or value
            currentDraft[field] = value
            item:SetValue(currentText())
        end)
    end

    local function saveWeapon(draft)
        local weaponHashKey = currentWeapon.hashKey

        m:EmitServerCb('admin:saveWeaponParameters', function(errorCode)
            if errorCode then
                GAME.Notification(('~r~%s'):format(m.Errors[errorCode] or m.Errors[0x1]))
                return
            end

            m.SetWeaponParametersOverrides(weaponHashKey, draft and next(draft) and draft or nil)

            GAME.Notification(draft and i18n("weapons_admin_saved") or i18n("weapons_admin_reset_done"))

            if weaponMenu:IsVisible() then
                weaponMenu:Show(false)
            end
        end, weaponHashKey, draft)
    end

    weaponMenu:on('beforeOpening', function(preventOpening)
        if not currentValues then
            preventOpening()
            return
        end

        weaponMenu:Reset(true)

        addValueField('name', i18n("weapons_admin_weapon_name"), i18n("weapons_admin_name_desc"))
        addValueField('recoil', i18n("recoil"), i18n("weapons_admin_recoil_desc"))
        addValueField('damageModifier', i18n("weapons_admin_damage_modifier"), i18n("weapons_admin_damage_modifier_desc"))
        addValueField('durability', i18n("maximum_durability"), i18n("weapons_admin_durability_desc"))

        addToggleField('anim', i18n("weapons_admin_equip_anim"), i18n("weapons_admin_equip_anim_desc"))
        addToggleField('infiniteAmmo', i18n("weapons_admin_infinite_ammo"))
        addToggleField('safezoneAllowed', i18n("weapons_admin_safezone_allowed"), i18n("weapons_admin_next_equip_desc"))
        addToggleField('hostageAllowed', i18n("weapons_admin_hostage_allowed"), i18n("weapons_admin_hostage_allowed_desc"))
        addToggleField('isIllegal', i18n("weapons_admin_illegal"), i18n("weapons_admin_illegal_desc"))

        weaponMenu:AddButton(i18n("weapons_admin_blocked_controls"), i18n("weapons_admin_blocked_controls_desc"))
            :SetRightText(#currentValues.blockedInput > 0 and table.concat(currentValues.blockedInput, ', ') or i18nU("none"))
            :on('buttonPress', function()
                weaponMenu:SwitchTo(blockedInputMenu)
            end)

        addValueField('icon', i18n("icon"), i18n("weapons_admin_icon_desc"))
        addToggleField('canRemove', i18n("weapons_admin_can_remove"),
            i18n("weapons_admin_can_remove_desc"))

        weaponMenu:AddButton(i18n("save")):SetIcon('save'):on('buttonPress', function()
            saveWeapon(currentDraft)
        end)

        weaponMenu:AddButton(i18n("weapons_admin_reset_weapon"), i18n("weapons_admin_reset_weapon_desc"))
            :SetIcon('rotate-ccw')
            :on('buttonPress', function()
                saveWeapon(nil)
            end)

        weaponMenu:Refresh()
    end)

    weaponMenu:on('close', function(_, nextMenu)
        if nextMenu ~= blockedInputMenu then
            ---@diagnostic disable-next-line: cast-local-type
            currentWeapon, currentValues, currentDefaults, currentDraft = nil, nil, nil, nil
        end
    end)

    adminMod.adminServerManagementMenu:AddButton(i18n("weapons_admin_management")):SetRightText('➤'):SetIcon('crosshair'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_weapons') then
            GAME.Notification(i18n("no_permission"))
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(weaponsMenu)
    end)
end)
