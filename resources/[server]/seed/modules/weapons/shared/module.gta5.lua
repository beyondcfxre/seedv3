--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('weapons')

m.WeaponsComponents = {}
m.WeaponsComponentsByHash = {}

m.Ammos = {}

m.MAX_CLIP_AMMO = 1500

function m.GetItemComponentKeys(extra)
    local keys, len = {}, 0

    if extra then
        for k, v in pairs(extra) do
            if v and type(k) == 'string' and k:sub(1, 3) == 'cs:' then
                len = len + 1
                keys[len] = k:sub(4):lower()
            end
        end
    end

    return keys
end

m.WEAPONS_DAT_FILE = "shared/data/gta5/weapons.dat"

---@diagnostic disable-next-line: duplicate-set-field
function m.RegisterWeapon(hashKey, hash, nameGxt, name, descriptionGxt, description, group, modelHashKey, options)
    assert(type(hashKey) == "string", "m.RegisterWeapon expects 'hashKey' as a 'string'")

    if m.Weapons[hashKey] then
        return nil
    end

    local weapon = m.Weapon(hashKey, hash, nameGxt, name, descriptionGxt, description, group, modelHashKey, options)
    m.Weapons[hashKey] = weapon
    m.WeaponsFromHash[hash] = weapon

    m.RegisterWeaponItem(hashKey, weapon)

    return weapon
end

local COMPONENT_KINDS <const> = {
    { "stock", "weapons_component_stock" },
    { "barrel", "weapons_component_barrel" },
    { "varmod", "weapons_component_varmod" },
    { "flsh", "weapons_component_flsh" },
    { "railcover", "weapons_component_railcover" }
}

local CLIP_STYLES_BY_GXT <const> = { WCT_CLIP_DRM = "drum", WCT_CLIP_BOX = "box" }
local CLIP_STYLES_BY_NUMBER <const> = { [3] = "box", [4] = "long", [5] = "drum" }

local function GetClipName(hashKey, record)
    local name = i18n("weapons_component_clip_size", record.clipSize)
    local skin = hashKey:match("clip_%d+_?v(%d+)$") or hashKey:match("_v(%d+)_clip")

    if skin then
        return ("%s V%s"):format(name, skin)
    end

    local tone = hashKey:match("clip_%d+(%a+)$")

    if tone == "gray" or tone == "ice" then
        return ("%s (%s)"):format(name, i18n(("weapons_component_tone_%s"):format(tone)))
    end

    local style = CLIP_STYLES_BY_GXT[record.gxtName] or m.COMPONENT_CLIP_STYLES[hashKey] or CLIP_STYLES_BY_NUMBER[tonumber(hashKey:match("clip_(%d+)"))]

    return style and ("%s (%s)"):format(name, i18n(("weapons_component_clip_style_%s"):format(style))) or name
end

local function GetComponentNameFromRecord(record, hashKey)
    local isClip = hashKey:find("clip_%d") or hashKey:find("_mag%d+$")

    if isClip and (record.clipSize or 0) > 1 then
        return GetClipName(hashKey, record)
    end

    local muzzle = hashKey:match("at_muzzle_0*(%d+)$")

    if muzzle then
        return i18n(("weapons_component_muzzle_%s"):format(muzzle))
    end

    if hashKey:find("_slide$") then
        local camo = hashKey:match("camo_0*(%d+)_slide$")
        local label = SEED.GetLabelText(camo and ("WCT_CAMO_%s"):format(camo) or record.gxtName, true)

        return label and i18n("weapons_component_slide", label)
    end

    local variant = m.COMPONENT_VARIANTS[hashKey]

    if variant then
        return i18n(("weapons_component_%s"):format(variant))
    end

    if SEED.GetLabelText(record.gxtName, true) then
        return nil
    end

    if isClip then
        return SEED.GetLabelText("WCT_CLIP1", true)
    end

    for i = 1, #COMPONENT_KINDS do
        if hashKey:find(COMPONENT_KINDS[i][1], 1, true) then
            return i18n(COMPONENT_KINDS[i][2])
        end
    end

    return nil
end

---@diagnostic disable-next-line: duplicate-set-field
function m.RegisterWeaponComponent(hashKey, hash, nameGxt, name, descriptionGxt, description, _type, modelHashKey)
    assert(type(hashKey) == "string", "m.RegisterWeaponComponent expects 'hashKey' as a 'string'")

    if m.WeaponsComponents[hashKey] then
        return nil
    end

    local weaponComponent = {
        hashKey = hashKey,
        hash = hash,
        nameGxt = nameGxt or "WCT_INVALID",
        name = name or "Undefined",
        descriptionGxt = descriptionGxt or "WCD_INVALID",
        description = description or "Undefined",
        type = _type,
        modelHashKey = modelHashKey
    }

    m.WeaponsComponents[hashKey] = weaponComponent
    if IS_SERVER then
        m.WeaponsComponentsByHash[hash] = weaponComponent
    end

    m.RegisterWeaponComponentItem(hashKey, weaponComponent)

    return weaponComponent
end

function m.RegisterWeaponRecord(record, addonResource, isPatch)
    local weaponHashKey = record.nameHash:lower()

    local existing = m.Weapons[weaponHashKey]
    if existing ~= nil then
        if not isPatch then
            return nil
        end

        m.Weapons[weaponHashKey] = nil
        m.WeaponsFromHash[existing.hash] = nil
    end

    local reload = record.reload

    if not reload and existing and existing.reload
        and existing.animReload == (record.animReload == true)
        and existing.loopedReload == (record.loopedReload == true)
        and existing.animReloadRate == (record.animReloadRate or 1.0)
        and existing.ignoreAnimReloadRateModifiers == (record.ignoreAnimReloadRateModifiers == true)
    then
        reload = existing.reload
    end

    local weapon = m.RegisterWeapon(weaponHashKey, ujoaat(weaponHashKey), record.gxtName, nil, record.gxtDescription, nil, record.group, record.model, {
        ammo = record.ammo,
        defaultClipSize = record.clipSize,
        vehicleWeaponHashKey = record.vehicleWeaponHash,
        carriedInHand = record.carriedInHand,
        meleeBlade = record.meleeBlade,
        butcherBlade = record.butcherBlade,
        canRemove = nil,
        fireRate = record.fireRate,
        damage = record.damage,
        accuracySpread = record.accuracySpread,
        recoilShakeAmplitude = record.recoilShakeAmplitude,
        recoilAccuracyMax = record.recoilAccuracyMax,
        recoilErrorTime = record.recoilErrorTime,
        weaponRange = record.weaponRange,
        lockOnRange = record.lockOnRange,
        damageFallOffRangeMin = record.damageFallOffRangeMin,
        damageFallOffRangeMax = record.damageFallOffRangeMax,
        damageFallOffModifier = record.damageFallOffModifier,
        headShotDamageModifierPlayer = record.headShotDamageModifierPlayer,
        headShotDamageModifierAI = record.headShotDamageModifierAI,
        damageType = record.damageType,
        fireType = record.fireType,
        gun = record.gun,
        networkPlayerDamageModifier = record.networkPlayerDamageModifier,
        networkHitLimbsDamageModifier = record.networkHitLimbsDamageModifier,
        minHeadShotDistancePlayer = record.minHeadShotDistancePlayer,
        maxHeadShotDistancePlayer = record.maxHeadShotDistancePlayer,
        bulletsInBatch = record.bulletsInBatch,
        penetration = record.penetration,
        animReload = record.animReload,
        loopedReload = record.loopedReload,
        bulletsPerAnimLoop = record.bulletsPerAnimLoop,
        animReloadRate = record.animReloadRate,
        ignoreAnimReloadRateModifiers = record.ignoreAnimReloadRateModifiers,
        reload = reload
    })

    weapon.addonResource = addonResource

    m.projectilesDirty = true

    if record.components and #record.components > 0 then
        local _components = record.components
        local components = {}
        local componentsByHash = IS_SERVER and {} or nil

        for j = 1, #_components do
            local _component = _components[j]
            local componentHashKey = _component.nameHash:lower()

            local component = {
                hashKey = componentHashKey,
                hash = ujoaat(componentHashKey),
                isDefault = _component.isDefault or nil,
                attachBone = _component.attachBone,
                index = j
            }

            components[componentHashKey] = component
            if componentsByHash then
                componentsByHash[component.hash] = component
            end
        end

        weapon:SetComponents(components, componentsByHash)
    end

    return weapon
end

function m.RegisterAmmoRecord(record)
    local ammoHash = ujoaat(record.nameHash)
    if m.Ammos[ammoHash] then
        return nil
    end

    local ammo = { type = record.type, max = record.max, specialType = record.specialType, infinite = record.infinite }
    m.Ammos[ammoHash] = ammo
    m.projectilesDirty = true

    return ammo
end

local PROJECTILE_AMMO_TYPES = {
    CAmmoRocketInfo = true,
    CAmmoProjectileInfo = true,
    CAmmoThrownInfo = true
}

function m.GetProjectiles()
    if m.projectiles and not m.projectilesDirty then
        return m.projectiles
    end

    local projectiles = {}

    for _, weapon in pairs(m.Weapons) do
        local ammoHash = ujoaat(weapon.ammo)
        local ammo = m.Ammos[ammoHash]

        if ammo and PROJECTILE_AMMO_TYPES[ammo.type] then
            local entry = projectiles[ammoHash]
            if not entry then
                entry = { weaponHashes = {} }
                projectiles[ammoHash] = entry
            end

            entry.weaponHashes[weapon.hash] = true
        end
    end

    m.projectiles = projectiles
    m.projectilesDirty = false

    return projectiles
end

function m.RegisterWeaponComponentRecord(record)
    local componentHashKey = record.nameHash:lower()

    if m.WeaponsComponents[componentHashKey] ~= nil then
        return nil
    end

    local component = m.RegisterWeaponComponent(componentHashKey, ujoaat(componentHashKey), record.gxtName, GetComponentNameFromRecord(record, componentHashKey), record.gxtDescription, nil, record.type, record.model)

    if component then
        if IS_SERVER then
            component.damageModifier = record.damageModifier
            component.fallOffRangeModifier = record.fallOffRangeModifier
            component.fallOffDamageModifier = record.fallOffDamageModifier
            component.bulletsInBatch = record.bulletsInBatch
        end

        component.ammo = record.ammo

        component.clipSize = record.clipSize
        component.reloadData = record.reloadData
    end

    return component
end

---@diagnostic disable-next-line: duplicate-set-field
function m.LoadWeaponFile()
    local packed = Utils.LoadBinaryFile(CURRENT_RESOURCE, m.WEAPONS_DAT_FILE)

    if not packed or #packed == 0 then
        IO.Warn(("weapons: %s missing — run `breakout bake-game-info +set gamename gta5` to generate it"):format(m.WEAPONS_DAT_FILE))
        return
    end

    local ok, data = pcall(msgpack.unpack, packed)
    if not ok or type(data) ~= "table" or data.v ~= 1 then
        IO.Warn(("weapons: %s is invalid or has an unsupported version — re-run `breakout bake-game-info`"):format(m.WEAPONS_DAT_FILE))
        return
    end

    local weaponsComponents = data.components

    for i = 1, #weaponsComponents do
        m.RegisterWeaponComponentRecord(weaponsComponents[i])
    end

    local ammos = data.ammo or {}

    if #ammos == 0 then
        IO.Warn(("weapons: %s has no ammo section — re-run `breakout bake-game-info` (projectile validation disabled)"):format(m.WEAPONS_DAT_FILE))
    end

    for i = 1, #ammos do
        m.RegisterAmmoRecord(ammos[i])
    end

    local weapons = data.weapons

    for i = 1, #weapons do
        m.RegisterWeaponRecord(weapons[i], nil)
    end

    IO.Info(("weapons: loaded %d weapons, %d ammo, %d components from %s (dlc %s)"):format(#weapons, #ammos, #weaponsComponents, m.WEAPONS_DAT_FILE, tostring(data.dlc)))

    m:Emit("weaponsLoaded")
end

m.WEAPON_CARRY_SLOTS = { 'back', 'hip', 'belt' }

local BACK_GROUPS <const> = {
    group_smg = true,
    group_rifle = true,
    group_shotgun = true,
    group_sniper = true,
    group_mg = true
}

local HIP_GROUPS <const> = {
    group_pistol = true,
    group_stungun = true
}

local BELT_MELEE <const> = {
    weapon_knife = true,
    weapon_dagger = true,
    weapon_switchblade = true,
    weapon_knuckle = true,
    weapon_flashlight = true
}

local CARRY_GAP <const> = 0.002

local CARRY_BODY <const> = {
    backDepth = { male = 0.125, female = 0.09 },
    armorDepth = 0.015,
    sideDepth = 0.205
}

m.WEAPON_CARRY_PLACEMENTS = {
    back = {
        group = `weapons_on_back`,
        boneTag = rageE.PedBoneTag.SKEL_Spine1,
        rotations = {
            x = vec3(0.0, 180.0, 0.0),
            z = vec3(0.0, 90.0, 0.0)
        },
        tilt = { sign = -1, base = 15.0, maxSpan = 0.85 },
        contact = { axis = 'y', face = 'max', sign = -1, surface = 'backDepth' },
        along = { axis = 'x', face = 'max', at = 0.45 },
        across = { axis = 'z', at = 0.0 }
    },
    hip = {
        group = `weapons_on_hip`,
        boneTag = rageE.PedBoneTag.SKEL_Pelvis,
        rotations = { x = vec3(-90.0, 0.0, 0.0) },
        contact = { axis = 'z', face = 'min', sign = 1, surface = 'sideDepth', inset = 0.02 },
        along = { axis = 'x', face = 'min', at = -0.08 },
        across = { axis = 'y', at = -0.02 }
    },
    belt = {
        group = `weapons_on_belt`,
        boneTag = rageE.PedBoneTag.SKEL_Pelvis,
        rotations = { z = vec3(90.0, 90.0, 0.0) },
        contact = { axis = 'z', face = 'max', sign = -1, surface = 'sideDepth', inset = 0.015 },
        along = { axis = 'x', face = 'min', at = -0.08 },
        across = { axis = 'y', at = 0.0 }
    }
}

local DEFAULT_CARRY_BOUNDS <const> = {
    back = { min = vec3(-0.32, -0.03, -0.1), max = vec3(0.5, 0.03, 0.09) },
    hip = { min = vec3(-0.11, -0.02, -0.08), max = vec3(0.11, 0.02, 0.06) },
    belt = { min = vec3(-0.03, -0.015, -0.04), max = vec3(0.03, 0.015, 0.3) }
}

function m.GetWeaponCarrySlot(weapon)
    local group = weapon.group

    if HIP_GROUPS[group] then
        return 'hip', 'x'
    end

    if BACK_GROUPS[group] then
        return 'back', 'x'
    end

    if group ~= 'group_melee' then
        return nil
    end

    local weaponName = weapon.hashKey:lower()

    if BELT_MELEE[weaponName] then
        return 'belt', 'z'
    end

    if weaponName == 'weapon_bottle' then
        return nil
    end

    return 'back', 'z'
end

function m.GetDefaultWeaponCarryBounds(slot)
    return DEFAULT_CARRY_BOUNDS[slot]
end

function m.GetWeaponCarryBody(isMale, scale, hasArmor)
    local backDepth = (isMale and CARRY_BODY.backDepth.male or CARRY_BODY.backDepth.female) * scale

    if hasArmor then
        backDepth = backDepth + CARRY_BODY.armorDepth
    end

    return { backDepth = backDepth, sideDepth = CARRY_BODY.sideDepth * scale }
end

local function getRotatedBounds(rotation, bounds)
    local sx, cx = math.sin(math.rad(rotation.x)), math.cos(math.rad(rotation.x))
    local sy, cy = math.sin(math.rad(rotation.y)), math.cos(math.rad(rotation.y))
    local sz, cz = math.sin(math.rad(rotation.z)), math.cos(math.rad(rotation.z))

    local r11, r12, r13 = cz * cy - sz * sx * sy, -sz * cx, cz * sy + sz * sx * cy
    local r21, r22, r23 = sz * cy + cz * sx * sy, cz * cx, sz * sy - cz * sx * cy
    local r31, r32, r33 = -cx * sy, sx, cx * cy

    local min = { x = math.huge, y = math.huge, z = math.huge }
    local max = { x = -math.huge, y = -math.huge, z = -math.huge }

    for cornerIdx = 0, 7 do
        local px = (cornerIdx & 1) == 0 and bounds.min.x or bounds.max.x
        local py = (cornerIdx & 2) == 0 and bounds.min.y or bounds.max.y
        local pz = (cornerIdx & 4) == 0 and bounds.min.z or bounds.max.z

        local x = r11 * px + r12 * py + r13 * pz
        local y = r21 * px + r22 * py + r23 * pz
        local z = r31 * px + r32 * py + r33 * pz

        min.x, min.y, min.z = math.min(min.x, x), math.min(min.y, y), math.min(min.z, z)
        max.x, max.y, max.z = math.max(max.x, x), math.max(max.y, y), math.max(max.z, z)
    end

    return min, max
end

function m.GetWeaponCarryPlacement(slot, modelAxis, bounds, body)
    local placement = m.WEAPON_CARRY_PLACEMENTS[slot]
    local rotation = placement.rotations[modelAxis]

    if placement.tilt then
        local length = modelAxis == 'x' and bounds.max.x - bounds.min.x or bounds.max.z - bounds.min.z
        local tilt = placement.tilt.base

        if length > placement.tilt.maxSpan then
            tilt = math.max(tilt, math.deg(math.acos(placement.tilt.maxSpan / length)))
        end

        rotation = vec3(rotation.x, rotation.y + placement.tilt.sign * tilt, rotation.z)
    end

    local min, max = getRotatedBounds(rotation, bounds)
    local contact, along, across = placement.contact, placement.along, placement.across
    local offset = {}

    offset[contact.axis] = contact.sign * (body[contact.surface] - (contact.inset or 0.0) + CARRY_GAP) - (contact.face == 'max' and max or min)[contact.axis]
    offset[along.axis] = along.at - (along.face == 'max' and max or min)[along.axis]
    offset[across.axis] = across.at - (min[across.axis] + max[across.axis]) * 0.5

    return vec3(offset.x, offset.y, offset.z), rotation
end

m.WEAPON_CARRY_REFERENCE_BODY = m.GetWeaponCarryBody(true, 1.0, false)
