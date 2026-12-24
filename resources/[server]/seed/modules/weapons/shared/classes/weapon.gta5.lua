--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

local Weapon = m.Weapon

local EMPTY_TABLE <const> = {}

Weapon.nameGxt = "WT_UNKNOWN"
Weapon.name = "Undefined"
Weapon.descriptionGxt = "WTD_UNKNOWN"
Weapon.description = "Undefined"
Weapon.group = "group_unknown"
Weapon.ammo = "AMMO_UNKNOWN"
Weapon.defaultClipSize = 0
Weapon.carriedInHand = false
Weapon.meleeBlade = false
Weapon.butcherBlade = false
Weapon.damage = 0
Weapon.fireRate = 0
Weapon.weaponRange = 0
Weapon.fireType = 'NONE'
Weapon.gun = false
Weapon.animReload = false
Weapon.loopedReload = false
Weapon.canRemove = true
Weapon.components = EMPTY_TABLE
Weapon.tints = EMPTY_TABLE
Weapon.liveryColors = EMPTY_TABLE
Weapon.parameters = EMPTY_TABLE

function Weapon.New(hashKey, hash, nameGxt, name, descriptionGxt, description, group, modelHashKey, options)
    local self = Weapon.NewInstance()

    options = options or {}

    self.hashKey = hashKey
    self.hash = hash
    if nameGxt and nameGxt ~= "WT_UNKNOWN" then
        self.nameGxt = nameGxt
    end
    if IS_SERVER and name ~= nil then
        self.name = name
    end
    if descriptionGxt and descriptionGxt ~= "WTD_UNKNOWN" then
        self.descriptionGxt = descriptionGxt
    end
    if IS_SERVER and description ~= nil then
        self.description = description
    end
    if group and group ~= "group_unknown" then
        self.group = group
    end
    if modelHashKey ~= nil then
        self.modelHashKey = modelHashKey
    end

    if options.ammo and options.ammo ~= 'NULL' and options.ammo ~= "AMMO_UNKNOWN" then
        self.ammo = options.ammo
    end
    if options.defaultClipSize and options.defaultClipSize ~= 0 then
        self.defaultClipSize = options.defaultClipSize
    end
    if options.vehicleWeaponHashKey ~= nil then
        self.vehicleWeaponHashKey = options.vehicleWeaponHashKey
    end
    if options.carriedInHand == true then
        self.carriedInHand = true
    end
    if options.meleeBlade == true then
        self.meleeBlade = true
    end
    if options.butcherBlade == true then
        self.butcherBlade = true
    end

    if options.damage and options.damage ~= 0 then
        self.damage = options.damage
    end
    if options.fireRate and options.fireRate ~= 0 then
        self.fireRate = options.fireRate
    end
    if options.weaponRange and options.weaponRange ~= 0 then
        self.weaponRange = options.weaponRange
    end
    if options.fireType and options.fireType ~= 'NONE' then
        self.fireType = options.fireType
    end
    if options.gun == true then
        self.gun = true
    end
    if options.animReload == true then
        self.animReload = true
    end
    if options.loopedReload == true then
        self.loopedReload = true
    end

    if IS_SERVER then
        self.accuracySpread = options.accuracySpread or 0
        self.recoilShakeAmplitude = options.recoilShakeAmplitude or 0
        self.recoilAccuracyMax = options.recoilAccuracyMax or 0
        self.recoilErrorTime = options.recoilErrorTime or 0
        self.lockOnRange = options.lockOnRange or 0
        self.damageFallOffRangeMin = options.damageFallOffRangeMin or 0
        self.damageFallOffRangeMax = options.damageFallOffRangeMax or 0
        self.damageFallOffModifier = options.damageFallOffModifier or 1.0
        self.headShotDamageModifierPlayer = options.headShotDamageModifierPlayer or 3.0
        self.headShotDamageModifierAI = options.headShotDamageModifierAI or 1000.0

        self.damageType = options.damageType or 'UNKNOWN'
        self.networkPlayerDamageModifier = options.networkPlayerDamageModifier or 1.0
        self.networkHitLimbsDamageModifier = options.networkHitLimbsDamageModifier or 0.8
        self.minHeadShotDistancePlayer = options.minHeadShotDistancePlayer or 5.0
        self.maxHeadShotDistancePlayer = options.maxHeadShotDistancePlayer or 40.0

        self.bulletsInBatch = options.bulletsInBatch or 1
        self.penetration = options.penetration or 0
        self.bulletsPerAnimLoop = options.bulletsPerAnimLoop or 0
        self.animReloadRate = options.animReloadRate or 1.0
        self.ignoreAnimReloadRateModifiers = options.ignoreAnimReloadRateModifiers == true
        self.reload = options.reload
    end

    if type(options.canRemove) == 'boolean' and options.canRemove == false then
        self.canRemove = false
    end

    return self
end

function Weapon:SetTints(tints)
    self.tints = tints
end

function Weapon:SetLiveryColors(liveryColors)
    self.liveryColors = liveryColors
end

local CLIP_COMPONENT_TYPE <const> = 'CWeaponComponentClipInfo'

local function getClips(self, componentKeys)
    local clips, len = {}, 0

    for i = 1, #(componentKeys or {}) do
        local component = m.WeaponsComponents[componentKeys[i]]

        if component and component.type == CLIP_COMPONENT_TYPE then
            len = len + 1
            clips[len] = component
        end
    end

    if len == 0 then
        for componentHashKey, weaponComponent in pairs(self.components) do
            local component = weaponComponent.isDefault and m.WeaponsComponents[componentHashKey]

            if component and component.type == CLIP_COMPONENT_TYPE then
                len = len + 1
                clips[len] = component
            end
        end
    end

    return clips
end

function Weapon:GetClipCapacity(componentKeys)
    local capacity = 0
    local clips = getClips(self, componentKeys)

    for i = 1, #clips do
        local clipSize = clips[i].clipSize or 0

        if clipSize > capacity then
            capacity = clipSize
        end
    end

    if capacity == 0 then
        capacity = self.defaultClipSize
    end

    return capacity > 0 and capacity or m.MAX_CLIP_AMMO
end

function Weapon:GetBulletsInBatch(componentKeys)
    local batch = 0
    local clips = getClips(self, componentKeys)

    for i = 1, #clips do
        local clipBatch = clips[i].bulletsInBatch or 0

        if clipBatch > batch then
            batch = clipBatch
        end
    end

    if batch == 0 then
        batch = self.bulletsInBatch or 1
    end

    return batch >= 1 and batch or 1
end

local PENETRATION_CROSSES_PED <const> = 0.1

local MAX_ENTITIES_PER_BATCH <const> = 2

function Weapon:GetMaxHitsPerShot(componentKeys)
    local entities = math.min(self:GetBulletsInBatch(componentKeys), MAX_ENTITIES_PER_BATCH)

    return entities * (self.penetration >= PENETRATION_CROSSES_PED and 2 or 1)
end

function Weapon:GetReloadDataNames(componentKeys)
    local names, len = {}, 0
    local clips = getClips(self, componentKeys)

    for i = 1, #clips do
        if clips[i].reloadData then
            len = len + 1
            names[len] = clips[i].reloadData
        end
    end

    return names
end

function Weapon:IsAmmoInfinite()
    local ammo = m.Ammos[ujoaat(self.ammo)]

    return ammo ~= nil and ammo.infinite == true
end

function Weapon:GetDefaultName(forceRefresh)
    if self.name == nil or self.name == "Undefined" or forceRefresh then
        self.name = SEED.GetLabelText(self.nameGxt, true)
    end

    if self.name == 'NULL' then
        return nil
    end

    return self.name
end

function Weapon:GetDescription(forceRefresh)
    if self.description == nil or self.description == "Undefined" or forceRefresh then
        self.description = SEED.GetLabelText(self.descriptionGxt, true)
    end

    if self.description == 'NULL' then
        return nil
    end

    return self.description
end

function Weapon:GetComponentName(componentHashKey, forceRefresh)
    local component = m.WeaponsComponents[componentHashKey]
    if component == nil then
        return nil
    end

    if component.name == nil or component.name == "Undefined" or forceRefresh then
        component.name = SEED.GetLabelText(component.nameGxt, true)
    end

    if component.name == 'NULL' then
        return nil
    end

    return component.name
end

function Weapon:GetComponentDescription(componentHashKey, forceRefresh)
    local component = m.WeaponsComponents[componentHashKey]
    if component == nil then
        return nil
    end

    if component.description == nil or component.description == "Undefined" or forceRefresh then
        component.description = SEED.GetLabelText(component.descriptionGxt, true)
    end

    if component.description == 'NULL' then
        return nil
    end

    return component.description
end

function Weapon:GetTintName(tintIndex, forceRefresh)
    local tint = self.tints[tintIndex]
    if tint == nil then
        return nil
    end

    if tint.name == nil or tint.name == "Undefined" or forceRefresh then
        tint.name = SEED.GetLabelText(tint.nameGxt, true)
    end

    if tint.name == 'NULL' then
        return nil
    end

    return tint.name
end

function Weapon:GetLiveryName(liveryIndex, forceRefresh)
    local livery = self.liveryColors[liveryIndex]
    if livery == nil then
        return nil
    end

    if livery.name == nil or livery.name == "Undefined" or forceRefresh then
        livery.name = SEED.GetLabelText(livery.nameGxt, true)
    end

    if livery.name == 'NULL' then
        return nil
    end

    return livery.name
end
