--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')
local INPUT_ATTACK <const> = IS_RDR3 and `INPUT_ATTACK` or 24

m.ActiveWeaponChangeRequestIID = IID.NewFactory()

m.activeWeapon = nil
m.weaponStateUpdateQueue = {}

function m.IsActiveWeaponWornOut()
    local activeWeapon = m.activeWeapon
    if not activeWeapon or not activeWeapon.item then
        return false
    end

    local weapon = m.GetWeapon(activeWeapon.name)
    local maxDurability = weapon and weapon.parameters.durability
    if not maxDurability then
        return false
    end

    local durability = activeWeapon.item.extra.durability
    return durability ~= nil and durability <= 0
end

function m.IsActiveWeaponBroken()
    if not m.IsActiveWeaponWornOut() then
        return false
    end

    local triedToShoot = IsControlJustPressed(0, INPUT_ATTACK) or IsDisabledControlJustPressed(0, INPUT_ATTACK)

    DisablePlayerFiring(CPlayer().ID, true)

    if triedToShoot then
        GAME.Notification(i18n('weapons_too_worn'))
    end

    return true
end

function m.RegisterActiveWeaponShot(ammo, shotsFired)
    local activeWeapon = m.activeWeapon
    if not activeWeapon or not activeWeapon.item then
        return
    end

    local extra = activeWeapon.item.extra
    extra.ammo = ammo

    local weapon = m.GetWeapon(activeWeapon.name)
    local maxDurability = weapon and weapon.parameters.durability
    local durability
    if maxDurability then
        durability = math.min(extra.durability or maxDurability, maxDurability)
        if durability > 0 then
            durability = math.max(0, durability - shotsFired)
            extra.durability = durability
        end
    end

    local weaponId = ('%s|%s'):format(activeWeapon.name, activeWeapon.uid)
    local queued = m.weaponStateUpdateQueue[weaponId]
    if queued then
        queued.ammo = ammo
        queued.durability = durability
    else
        m.weaponStateUpdateQueue[weaponId] = {
            name = activeWeapon.name,
            uid = activeWeapon.uid,
            ammo = ammo,
            durability = durability,
            gt = GetGameTimer()
        }
    end
end

function m.GetInventoryItemExtraWeaponComponents(weapon, invItemExtra)
    local weaponComponents, weaponComponentsLen = {}, 0

    for k, v in pairs(invItemExtra) do
        if string.sub(k, 1, 3) == 'cs:' then
            local componentName = string.sub(k, 4)
            local weaponComponent = weapon:GetComponent(componentName)

            if weaponComponent then
                weaponComponentsLen = weaponComponentsLen + 1
                weaponComponents[weaponComponentsLen] = weaponComponent
            end
        end
    end

    return weaponComponents, weaponComponentsLen
end

function m.IsWeaponItemActive(playerWeapon, weaponName, weaponUniqueId, assert)
    local weapon = m.GetWeapon(weaponName)
    local uWeaponHash = ujoaat(weapon.hash)
    local uPlayerWeaponHash = ujoaat(playerWeapon)

    if uWeaponHash ~= uPlayerWeaponHash or not m.activeWeapon or weaponName ~= m.activeWeapon.name or weaponUniqueId ~= m.activeWeapon.uid then
        if assert then
            IO.Warn(('Weapon sync error, server : %s, %s / client : %s, %s'):format(uWeaponHash, weaponUniqueId, uPlayerWeaponHash, m.activeWeapon and m.activeWeapon.uid or nil))
        end

        return false
    end

    return true
end

function m.UnequipWeapon(weaponName, weaponUniqueId, instantly)
    local requestId = m.ActiveWeaponChangeRequestIID:NextId()

    local oldActiveWeapon = m.activeWeapon
    m.activeWeapon = nil

    if m.RefreshWeaponHandStyles then
        m.RefreshWeaponHandStyles()
    end

    local weapon = m.GetWeapon(weaponName)

    local function physicallyRemoveWeapon()
        if m.ActiveWeaponChangeRequestIID.idTracker ~= requestId then
            return false
        end

        local PlayerPed = CPlayer().Ped

        if IS_RDR3 then
            if oldActiveWeapon.ammoHash then
                RemoveAmmoFromPedByType(PlayerPed, oldActiveWeapon.ammoHash, GetPedAmmoByType(PlayerPed, oldActiveWeapon.ammoHash), `REMOVE_REASON_USED`)
            else
                RemoveAmmoFromPed(PlayerPed, weapon.hash, GetAmmoInPedWeapon(PlayerPed, weapon.hash), `REMOVE_REASON_USED`)
            end
        end

        if HasPedGotWeapon(PlayerPed, weapon.hash, 0, false) then
            RemoveWeaponFromPed(PlayerPed, weapon.hash, false, `REMOVE_REASON_DEFAULT`)
        end

        SetCurrentPedWeapon(PlayerPed, `weapon_unarmed`, false, 0)

        if m.GetCarriedWeaponChoiceSlot and m.GetCarriedWeaponChoiceSlot(weaponName, weaponUniqueId) then
            m:EmitServer('refreshCarriedWeapons')
        end

        return true
    end

    if m.PlayWeaponAnim and not instantly then
        m.PlayWeaponAnim(weapon.hash, `weapon_unarmed`, physicallyRemoveWeapon, nil)
    else
        physicallyRemoveWeapon()
    end
end

m:OnNet('unequip', m.UnequipWeapon)

function m.PutAwayActiveWeaponNow()
    local activeWeapon = m.activeWeapon

    if not activeWeapon then
        return
    end

    m.UnequipWeapon(activeWeapon.name, activeWeapon.uid, true)
    m:EmitServer('unequipped', activeWeapon.name, activeWeapon.uid, `REASON_UNKNOWN`)
end

function m.ReleaseActiveWeaponNow()
    local activeWeapon = m.activeWeapon

    if not activeWeapon then
        return nil
    end

    m.UnequipWeapon(activeWeapon.name, activeWeapon.uid, true)

    return activeWeapon
end

function m.HolsterActiveWeapon()
    local activeWeapon = m.activeWeapon

    if not activeWeapon or activeWeapon.lock then
        return
    end

    m.UnequipWeapon(activeWeapon.name, activeWeapon.uid)
    m:EmitServer('unequipped', activeWeapon.name, activeWeapon.uid, `REASON_UNKNOWN`)
end

SEED.On('inventory:handTaken', function(by)
    if by == 'clear' then
        m.HolsterActiveWeapon()
    end
end)

do
    local function haveClipInvItem(clipInvItemName)
        local characterInventory <const> = CPlayer.GetCharacterInventory()
        for i = 1, #characterInventory.items do
            local inventoryItem <const> = characterInventory.items[i]
            if inventoryItem.name == clipInvItemName then
                return true
            end
        end

        return false
    end

    local reloadLastKeyPress = 0

    function m.ReloadCurrentWeapon()
        local activeWeapon = m.activeWeapon

        if not activeWeapon or activeWeapon.lock or (m.IsWeaponAnimPlaying and m.IsWeaponAnimPlaying()) then
            return
        end

        local charActiveWeaponInvItem = activeWeapon.item
        if not charActiveWeaponInvItem then
            return
        end

        local reloadDelay = CPlayer().InVehicle and 1750 or 250
        if reloadLastKeyPress + reloadDelay > GetGameTimer() then
            return
        end

        local currentWeapon <const> = m.GetWeapon(charActiveWeaponInvItem.name)
        local clipInvItemName <const> = currentWeapon:GetClipName()
        if not haveClipInvItem(clipInvItemName) then
            return
        end

        local isClipFull, isReloading = m.IsClipFull(charActiveWeaponInvItem.name, charActiveWeaponInvItem.uniqueId)

        if isReloading then
            return
        end

        if isClipFull then
            GAME.Notification(i18n('weapons_clip_full'))
            return
        end

        reloadLastKeyPress = GetGameTimer()
        m:EmitServer('reloadCurrentWeapon', charActiveWeaponInvItem.name, charActiveWeaponInvItem.uniqueId)
    end
end

SEED.On('cinventory:init', function(inventory)
    if inventory:DbGetId() ~= CPlayer.GetCharacterInventoryId() then
        return
    end

    inventory:on('itemRemoved', function(invItem)
        local carriedSlot = m.GetCarriedWeaponChoiceSlot and m.GetCarriedWeaponChoiceSlot(invItem.name, invItem.uniqueId)
        if carriedSlot then
            m.StoreCarriedWeaponChoice(carriedSlot, nil, nil)
        end

        if m.activeWeapon and invItem.name == m.activeWeapon.name and invItem.uniqueId == m.activeWeapon.uid then
            m.UnequipWeapon(invItem.name)
        end
    end)
end)

m:Thread(function()
    while true do
        if m.activeWeapon then
            m.ActiveWeaponTick()
        end

        Wait(m.activeWeapon and 0 or 250)
    end
end)

m:Thread(function()
    local sentToNet = {}

    while true do
        local timeNow = GetGameTimer()

        for weaponId, queued in pairs(m.weaponStateUpdateQueue) do
            if queued.durability == 0 or timeNow >= queued.gt + 1000 then
                m:EmitServer('weaponStateUpdated', queued.name, queued.uid, queued.ammo, queued.durability)
                sentToNet[#sentToNet + 1] = weaponId
            end
        end

        for i = #sentToNet, 1, -1 do
            m.weaponStateUpdateQueue[sentToNet[i]] = nil
            sentToNet[i] = nil
        end

        Wait(100)
    end
end)
