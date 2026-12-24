local m = iAm('weapons')

m.Errors = {
    [0x1] = i18nU('generic_error'),
    [0x2] = i18n('too_far'),
    [0x3] = i18nU('action_repeated_too_fast'),
    [0x4] = i18nU('already_have_brick'),
    [0x5] = i18nU('cant_do_action_now'),
    [0x6] = i18nU('not_enough_perms'),
}

m.Weapons = {}
m.WeaponsFromHash = {}

function m.GetWeaponFromHash(weaponHash)
    return m.WeaponsFromHash[weaponHash & 0xFFFFFFFF]
end

function m.GetWeapon(weaponHashKey)
    if type(weaponHashKey) == "number" then
        return m.GetWeaponFromHash(weaponHashKey)
    end

    weaponHashKey = weaponHashKey:lower()
    return m.Weapons[weaponHashKey]
end

function m.DoesWeaponExist(weaponName)
    return m.GetWeapon(weaponName) ~= nil
end

function m.IsWeaponCarriable(weapon)
    if not IS_GTA5 then
        return true
    end

    return not (not weapon.modelHashKey or weapon.modelHashKey == '' or weapon.vehicleWeaponHashKey or not weapon.carriedInHand)
end

local function setItemExtra(invItem, key, value)
    if type(invItem.SetExtra) == 'function' then
        invItem:SetExtra(key, value)
        return
    end

    invItem.extra = invItem.extra or {}
    invItem.extra[key] = value
end

local function itemUniqueId(invItem)
    return invItem.uniqueId or invItem.uid or invItem.id
end

local function setCurrentWeapon(character, name, uid)
    if not character then
        return
    end

    if type(character.SetCurrentWeapon) == 'function' then
        character:SetCurrentWeapon(name, uid)
        return
    end

    character.currentWeapon = name and { name = name, uid = uid } or nil
end

local function removeStackedComponents(weapon, invItem)
    local keptBones = {}

    if not weapon then
        return
    end

    for key in pairs(invItem.extra or {}) do
        local weaponComponent = string.sub(key, 1, 3) == 'cs:' and weapon:GetComponent(string.sub(key, 4))

        if weaponComponent then
            if keptBones[weaponComponent.attachBone] then
                setItemExtra(invItem, key, nil)
            else
                keptBones[weaponComponent.attachBone] = true
            end
        end
    end
end

function m.RegisterWeaponItem(weaponHashKey, weapon)
    m.ApplyWeaponParameters(weapon)

    if not m.IsWeaponCarriable(weapon) then
        return nil
    end

    local itemName = weaponHashKey:lower()

    if SEED.DoesItemExist(itemName) then
        return nil
    end

    local weaponGroupCfg = GlobalCFG.WeaponsGroups[weapon.group]
    if not weaponGroupCfg then
        IO.Warn(('Missing weapon group config for weapon %s (group %s) — item not registered'):format(weaponHashKey, weapon.group))
        return nil
    end

    local weaponName = weapon:GetName()
    if not weaponName then
        IO.Warn(('Missing weapon name for weapon %s'):format(weaponHashKey))
        weaponName = weaponHashKey
    end

    local itemInfoOptions = {
        category = 'weapon',
        icon = weapon.parameters.icon,
        weight = m.GetWeaponItemWeight(weapon),
        description = m.WEAPONS_DESCRIPTIONS and m.WEAPONS_DESCRIPTIONS[itemName],
        isUnique = true,
        canRemove = weapon.canRemove,
        isIllegal = weapon.parameters.isIllegal,
        hooks = {
            getOptions = function(invItem, options, amount)
                if options.weight then
                    options.weight = nil
                end
            end
        }
    }

    if IS_SERVER then
        itemInfoOptions.hooks.remove = function(inventory, invItem)
            local inventoryParent = inventory.parent
            if not inventoryParent or type(inventoryParent) ~= 'Character' then
                return
            end

            local charCurrentWeapon = inventoryParent.currentWeapon
            if charCurrentWeapon and charCurrentWeapon.name == itemName and charCurrentWeapon.uid == itemUniqueId(invItem) then
                setCurrentWeapon(inventoryParent, nil, nil)
            end

            local carriedWeaponChoices = inventoryParent:GetSession('carriedWeaponChoices')
            if carriedWeaponChoices then
                for slot, choice in pairs(carriedWeaponChoices) do
                    if choice.name == itemName and choice.uniqueId == invItem.uniqueId then
                        invItem:SetWeight(nil, true)
                        carriedWeaponChoices[slot] = nil
                        m.RefreshCarriedWeapons(inventoryParent.parent)
                    end
                end
            end
        end
    end

    local itemInfo = SEED.RegisterItem(itemName, weaponName, itemInfoOptions)

    if weapon.canRemove then
        m.RegisterWeaponBlueprintItem(weapon)
    end

    if IS_SERVER then
        itemInfo:Action('use', i18n('use'), nil, function(player, invItem)
            local character = player:GetCharacter()
            local uniqueId = itemUniqueId(invItem)
            local charCurrentWeapon = character and character.currentWeapon
            if not charCurrentWeapon or charCurrentWeapon.name ~= itemName or charCurrentWeapon.uid ~= uniqueId then
                local registeredWeapon = m.GetWeapon(itemName)
                local maxDurability = registeredWeapon and registeredWeapon.parameters and registeredWeapon.parameters.durability
                if maxDurability and (invItem.extra or {}).durability == nil then
                    setItemExtra(invItem, 'durability', maxDurability)
                end

                removeStackedComponents(registeredWeapon, invItem)

                setCurrentWeapon(character, itemName, uniqueId)
                m:EmitClient('equip', player.source, itemName, uniqueId)
                SEED.Emit('inventory:handTaken', player, 'weapon')
            else
                setCurrentWeapon(character, nil, nil)
                m:EmitClient('unequip', player.source, itemName, uniqueId)
            end
        end)
    end
end

function m.RegisterWeaponComponentItem(componentHashKey, component)
    local componentItemName = componentHashKey:lower()

    local itemLabel = component.name ~= "Undefined" and component.name or SEED.GetLabelText(component.nameGxt, true) or componentItemName
    local itemIcon = 'weap_comp'

    if IS_GTA5 then
        if component.type and component.type:find('CWeaponComponent') and not component.type:find('CWeaponComponentInfo') then
            local cWeaponComponentLen = ('CWeaponComponent'):len()
            local infoLen = ('Info'):len()
            itemIcon = ('weap_comp_%s'):format(component.type:sub(cWeaponComponentLen + 1, -infoLen - 1):lower())
        end
    elseif IS_RDR3 then
        if component.category then
            itemIcon = ('weap_comp_%s'):format(component.category:lower())
        end
    end

    local objectModel = nil

    if IS_GTA5 then
        local modelHashKey = component.modelHashKey

        if type(modelHashKey) == 'string' and modelHashKey ~= '' then
            objectModel = GetHashKey(modelHashKey)
        elseif component.type == 'CWeaponComponentClipInfo' then
            objectModel = `prop_ld_ammo_pack_01`
        end
    end

    local universalItem = SEED.RegisterItem(componentItemName, i18n('weapons_component_universal', itemLabel), {
        category = 'weapon_component',
        icon = itemIcon,
        weight = 0.1,
        isIllegal = true,
        objectModel = objectModel
    })

    local item = SEED.RegisterItem(('u_%s'):format(componentItemName), itemLabel, {
        category = 'weapon_component',
        icon = itemIcon,
        weight = 0.1,
        isIllegal = true,
        isUnique = true,
        preventStaffGive = true,
        objectModel = objectModel
    })

    local function onUse(player, invItem)
        local charCurrentWeapon = player.character.currentWeapon
        if not charCurrentWeapon then
            player:RPC('Notification', i18n('weapons_no_weapon_equipped'))
            return
        end

        local weapon = m.GetWeapon(charCurrentWeapon.name)
        if not weapon:DoesComponentExist(componentItemName) or (invItem.extra?.onlyOn and invItem.extra.onlyOn ~= charCurrentWeapon.name) then
            player:RPC('Notification', i18n('weapons_incompatible', itemLabel))
            return
        end

        local weaponItem, weaponItemIdx = player.character.inventory:GetItem(charCurrentWeapon.name, charCurrentWeapon.uid)
        if weaponItemIdx == -1 then
            return
        end

        local extraKey = ('cs:%s'):format(componentItemName)
        local weaponItemComponent = weaponItem.extra[extraKey]

        if weaponItemComponent then
            player:RPC('Notification', i18n('weapons_component_already_equipped', itemLabel))
            return
        end

        if IS_GTA5 then
            local attachBone = weapon:GetComponent(componentItemName).attachBone
            local weaponComponents = weapon:GetComponents()

            for i = 1, #weaponComponents do
                local otherWeaponComponent = weaponComponents[i]

                if otherWeaponComponent.attachBone == attachBone then
                    local otherWeaponComponentItemName = otherWeaponComponent.hashKey:lower()

                    if otherWeaponComponentItemName ~= componentItemName then
                        weaponItem:SetExtra(('cs:%s'):format(otherWeaponComponentItemName), nil)
                    end
                end
            end
        elseif IS_RDR3 then
        end

        invItem:Remove(1)
        weaponItem:SetExtra(extraKey, true)
    end

    if IS_SERVER then
        item:Action('use', i18n('use'), nil, onUse)
        universalItem:Action('use', i18n('use'), nil, onUse)
    end
end
