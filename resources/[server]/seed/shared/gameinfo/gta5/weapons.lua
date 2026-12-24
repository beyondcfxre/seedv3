--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local function weaponInfoItems(root)
    local out = {}
    for _, slot in ipairs(lib.children(lib.child(root, 'Infos'), 'Item')) do
        local infos = lib.child(slot, 'Infos')
        if infos then
            for _, item in ipairs(lib.children(infos, 'Item')) do
                out[#out + 1] = item
            end
        end
    end
    return out
end

local componentNameLabels = {
    ['component_knuckle_varmod_base'] = 'WT_KNUCKLE',
    ['component_knuckle_varmod_pimp'] = 'WCT_KNUCK_02',
    ['component_knuckle_varmod_ballas'] = 'WCT_KNUCK_BG',
    ['component_knuckle_varmod_dollar'] = 'WCT_KNUCK_DLR',
    ['component_knuckle_varmod_diamond'] = 'WCT_KNUCK_DMD',
    ['component_knuckle_varmod_hate'] = 'WCT_KNUCK_HT',
    ['component_knuckle_varmod_love'] = 'WCT_KNUCK_LV',
    ['component_knuckle_varmod_player'] = 'WCT_KNUCK_PC',
    ['component_knuckle_varmod_king'] = 'WCT_KNUCK_SLG',
    ['component_knuckle_varmod_vagos'] = 'WCT_KNUCK_VG',
    ['component_at_railcover_01'] = 'WCT_RAIL',
    ['component_at_ar_afgrip'] = 'WCT_GRIP',
    ['component_at_pi_flsh'] = 'WCT_FLASH',
    ['component_at_ar_flsh'] = 'WCT_FLASH',
    ['component_at_scope_macro'] = 'WCT_SCOPE_MAC',
    ['component_at_scope_macro_02'] = 'WCT_SCOPE_MAC',
    ['component_at_scope_small'] = 'WCT_SCOPE_SML',
    ['component_at_scope_small_02'] = 'WCT_SCOPE_SML',
    ['component_at_scope_medium'] = 'WCT_SCOPE_MED',
    ['component_at_scope_large'] = 'WCT_SCOPE_LRG',
    ['component_at_scope_max'] = 'WCT_SCOPE_MAX',
    ['component_at_pi_supp'] = 'WCT_SUPP',
    ['component_at_ar_supp'] = 'WCT_SUPP',
    ['component_at_ar_supp_02'] = 'WCT_SUPP',
    ['component_at_sr_supp'] = 'WCT_SUPP',
    ['component_pistol_clip_01'] = 'WCT_CLIP1',
    ['component_pistol_clip_02'] = 'WCT_CLIP2',
    ['component_combatpistol_clip_01'] = 'WCT_CLIP1',
    ['component_combatpistol_clip_02'] = 'WCT_CLIP2',
    ['component_appistol_clip_01'] = 'WCT_CLIP1',
    ['component_appistol_clip_02'] = 'WCT_CLIP2',
    ['component_microsmg_clip_01'] = 'WCT_CLIP1',
    ['component_microsmg_clip_02'] = 'WCT_CLIP2',
    ['component_smg_clip_01'] = 'WCT_CLIP1',
    ['component_smg_clip_02'] = 'WCT_CLIP2',
    ['component_assaultrifle_clip_01'] = 'WCT_CLIP1',
    ['component_assaultrifle_clip_02'] = 'WCT_CLIP2',
    ['component_carbinerifle_clip_01'] = 'WCT_CLIP1',
    ['component_carbinerifle_clip_02'] = 'WCT_CLIP2',
    ['component_advancedrifle_clip_01'] = 'WCT_CLIP1',
    ['component_advancedrifle_clip_02'] = 'WCT_CLIP2',
    ['component_mg_clip_01'] = 'WCT_CLIP1',
    ['component_mg_clip_02'] = 'WCT_CLIP2',
    ['component_combatmg_clip_01'] = 'WCT_CLIP1',
    ['component_combatmg_clip_02'] = 'WCT_CLIP2',
    ['component_assaultshotgun_clip_01'] = 'WCT_CLIP1',
    ['component_assaultshotgun_clip_02'] = 'WCT_CLIP2',
    ['component_sniperrifle_clip_01'] = 'WCT_CLIP1',
    ['component_heavysniper_clip_01'] = 'WCT_CLIP1',
    ['component_minigun_clip_01'] = 'WCT_CLIP2',
    ['component_assaultsmg_clip_01'] = 'WCT_CLIP1',
    ['component_assaultsmg_clip_02'] = 'WCT_CLIP2',
    ['component_pistol50_clip_01'] = 'WCT_CLIP1',
    ['component_pistol50_clip_02'] = 'WCT_CLIP2',
    ['component_assaultsniper_clip_01'] = 'WCT_CLIP1',
    ['component_assaultmg_clip_01'] = 'WCT_CLIP1',
    ['component_assaultmg_clip_02'] = 'WCT_CLIP2',
    ['component_programmablear_clip_01'] = 'WCT_CLIP1',
    ['component_programmablear_clip_02'] = 'WCT_CLIP2',
    ['component_snspistol_clip_01'] = 'WCT_CLIP1',
    ['component_snspistol_clip_02'] = 'WCT_CLIP2',
    ['component_vintagepistol_clip_01'] = 'WCT_CLIP1',
    ['component_vintagepistol_clip_02'] = 'WCT_CLIP2',
    ['component_heavyshotgun_clip_01'] = 'WCT_CLIP1',
    ['component_marksmanrifle_clip_01'] = 'WCT_CLIP1',
    ['component_heavyshotgun_clip_02'] = 'WCT_CLIP2',
    ['component_marksmanrifle_clip_02'] = 'WCT_CLIP2',
    ['component_combatpdw_clip_01'] = 'WCT_CLIP1',
    ['component_combatpdw_clip_02'] = 'WCT_CLIP2',
    ['component_marksmanpistol_clip_01'] = 'WCT_CLIP1',
    ['component_machinepistol_clip_01'] = 'WCT_CLIP1',
    ['component_machinepistol_clip_02'] = 'WCT_CLIP2',
    ['component_assaultrifle_varmod_luxe'] = 'WCT_VAR_GOLD',
    ['component_advancedrifle_varmod_luxe'] = 'WCT_VAR_METAL',
    ['component_carbinerifle_varmod_luxe'] = 'WCT_VAR_GOLD',
    ['component_appistol_varmod_luxe'] = 'WCT_VAR_METAL',
    ['component_pistol_varmod_luxe'] = 'WCT_VAR_GOLD',
    ['component_pistol50_varmod_luxe'] = 'WCT_VAR_SIL',
    ['component_heavypistol_varmod_luxe'] = 'WCT_VAR_WOOD',
    ['component_smg_varmod_luxe'] = 'WCT_VAR_GOLD',
    ['component_microsmg_varmod_luxe'] = 'WCT_VAR_GOLD',
    ['component_sawnoffshotgun_varmod_luxe'] = 'WCT_VAR_METAL',
    ['component_sniperrifle_varmod_luxe'] = 'WCT_VAR_WOOD',
    ['component_marksmanrifle_varmod_luxe'] = 'WCT_VAR_GOLD',
    ['component_assaultsmg_varmod_lowrider'] = 'WCT_VAR_GOLD',
    ['component_bullpuprifle_varmod_lowrider'] = 'WCT_VAR_METAL',
    ['component_combatmg_varmod_lowrider'] = 'WCT_VAR_ETCHM',
    ['component_combatpistol_varmod_lowrider'] = 'WCT_VAR_GOLD',
    ['component_mg_varmod_lowrider'] = 'WCT_VAR_GOLD',
    ['component_pumpshotgun_varmod_lowrider'] = 'WCT_VAR_GOLD',
    ['component_snspistol_varmod_lowrider'] = 'WCT_VAR_WOOD',
    ['component_specialcarbine_varmod_lowrider'] = 'WCT_VAR_ETCHM',
    ['component_switchblade_varmod_base'] = 'WCT_SB_BASE',
    ['component_switchblade_varmod_var1'] = 'WCT_SB_VAR1',
    ['component_switchblade_varmod_var2'] = 'WCT_SB_VAR2',
    ['component_revolver_clip_01'] = 'WCT_CLIP1',
    ['component_revolver_varmod_boss'] = 'WCT_REV_VARB',
    ['component_revolver_varmod_goon'] = 'WCT_REV_VARG',
    ['component_smg_clip_03'] = 'WCT_CLIP_DRM',
    ['component_carbinerifle_clip_03'] = 'WCT_CLIP_BOX',
    ['component_assaultrifle_clip_03'] = 'WCT_CLIP_DRM',
    ['component_heavyshotgun_clip_03'] = 'WCT_CLIP_DRM',
    ['component_gunrun_mk2_upgrade'] = 'WCT_VAR_GUN',
    ['component_marksmanrifle_mk2_camo_ind_01'] = 'WCT_CAMO_IND',
    ['component_snspistol_mk2_camo_ind_01'] = 'WCT_CAMO_IND',
    ['component_snspistol_mk2_clip_02'] = 'WCT_CLIP2',
    ['component_at_scope_macro_02_mk2'] = 'WCT_SCOPE_MAC2',
    ['component_at_scope_small_mk2'] = 'WCT_SCOPE_SML2',
    ['component_raypistol_varmod_xmas18'] = 'WCT_VAR_RAY18',
    ['component_ceramicpistol_clip_01'] = 'WCT_CLIP1',
    ['component_ceramicpistol_clip_02'] = 'WCT_CLIP2',
    ['component_ceramicpistol_supp'] = 'WCT_SUPP',
    ['component_heavyrifle_camo'] = 'WCT_VAR_FAM',
    ['component_microsmg_varmod_security'] = 'WCT_VAR_WEED',
    ['component_appistol_varmod_security'] = 'WCT_VAR_STUD',
    ['component_pumpshotgun_varmod_security'] = 'WCT_VAR_BONE'
}

local componentDescLabels = {
    ['component_at_railcover_01'] = 'WCD_AT_RAIL',
    ['component_at_ar_afgrip'] = 'WCD_GRIP',
    ['component_at_pi_flsh'] = 'WCD_FLASH',
    ['component_at_ar_flsh'] = 'WCD_FLASH',
    ['component_at_scope_macro'] = 'WCD_SCOPE_MAC',
    ['component_at_scope_macro_02'] = 'WCD_SCOPE_MAC',
    ['component_at_scope_small'] = 'WCD_SCOPE_SML',
    ['component_at_scope_small_02'] = 'WCD_SCOPE_SML',
    ['component_at_scope_medium'] = 'WCD_SCOPE_MED',
    ['component_at_scope_large'] = 'WCD_SCOPE_LRG',
    ['component_at_scope_max'] = 'WCD_SCOPE_MAX',
    ['component_at_pi_supp'] = 'WCD_PI_SUPP',
    ['component_at_pi_supp_02'] = 'WCD_PI_SUPP',
    ['component_at_ar_supp'] = 'WCD_AR_SUPP',
    ['component_at_ar_supp_02'] = 'WCD_AR_SUPP2',
    ['component_at_sr_supp'] = 'WCD_SR_SUPP',
    ['component_pistol_clip_01'] = 'WCD_P_CLIP1',
    ['component_pistol_clip_02'] = 'WCD_P_CLIP2',
    ['component_combatpistol_clip_01'] = 'WCD_CP_CLIP1',
    ['component_combatpistol_clip_02'] = 'WCD_CP_CLIP2',
    ['component_appistol_clip_01'] = 'WCD_AP_CLIP1',
    ['component_appistol_clip_02'] = 'WCD_AP_CLIP2',
    ['component_microsmg_clip_01'] = 'WCDMSMG_CLIP1',
    ['component_microsmg_clip_02'] = 'WCDMSMG_CLIP2',
    ['component_smg_clip_01'] = 'WCD_SMG_CLIP1',
    ['component_smg_clip_02'] = 'WCD_SMG_CLIP2',
    ['component_assaultrifle_clip_01'] = 'WCD_AR_CLIP1',
    ['component_assaultrifle_clip_02'] = 'WCD_AR_CLIP2',
    ['component_carbinerifle_clip_01'] = 'WCD_CR_CLIP1',
    ['component_carbinerifle_clip_02'] = 'WCD_CR_CLIP2',
    ['component_advancedrifle_clip_01'] = 'WCD_ADR_CLIP1',
    ['component_advancedrifle_clip_02'] = 'WCD_ADR_CLIP2',
    ['component_mg_clip_01'] = 'WCD_MG_CLIP1',
    ['component_mg_clip_02'] = 'WCD_MG_CLIP2',
    ['component_combatmg_clip_01'] = 'WCDCMG_CLIP1',
    ['component_combatmg_clip_02'] = 'WCDCMG_CLIP2',
    ['component_assaultshotgun_clip_01'] = 'WCD_AS_CLIP1',
    ['component_assaultshotgun_clip_02'] = 'WCD_AS_CLIP2',
    ['component_sniperrifle_clip_01'] = 'WCD_SR_CLIP1',
    ['component_heavysniper_clip_01'] = 'WCD_HS_CLIP1',
    ['component_minigun_clip_01'] = 'WCD_MIG_CLIP2',
    ['component_assaultsmg_clip_01'] = 'WCD_ASMG_CLIP1',
    ['component_assaultsmg_clip_02'] = 'WCD_ASMG_CLIP2',
    ['component_pistol50_clip_01'] = 'WCD_P50_CLIP1',
    ['component_pistol50_clip_02'] = 'WCD_P50_CLIP2',
    ['component_assaultrifle_varmod_luxe'] = 'WCD_VAR_AR',
    ['component_advancedrifle_varmod_luxe'] = 'WCD_VAR_ADR',
    ['component_carbinerifle_varmod_luxe'] = 'WCD_VAR_CR',
    ['component_appistol_varmod_luxe'] = 'WCD_VAR_AP',
    ['component_pistol_varmod_luxe'] = 'WCD_VAR_P',
    ['component_pistol50_varmod_luxe'] = 'WCD_VAR_P50',
    ['component_heavypistol_varmod_luxe'] = 'WCD_VAR_HPST',
    ['component_smg_varmod_luxe'] = 'WCD_VAR_SMG',
    ['component_microsmg_varmod_luxe'] = 'WCD_VAR_MSMG',
    ['component_sawnoffshotgun_varmod_luxe'] = 'WCD_VAR_SOF',
    ['component_sniperrifle_varmod_luxe'] = 'WCD_VAR_SNP',
    ['component_marksmanrifle_varmod_luxe'] = 'WCD_VAR_MKRF',
    ['component_knuckle_varmod_pimp'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_ballas'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_dollar'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_diamond'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_hate'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_love'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_player'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_king'] = 'WCD_VAR_DESC',
    ['component_knuckle_varmod_vagos'] = 'WCD_VAR_DESC',
    ['component_assaultsmg_varmod_lowrider'] = 'WCD_VAR_ASMG',
    ['component_bullpuprifle_varmod_lowrider'] = 'WCD_VAR_BPR',
    ['component_combatmg_varmod_lowrider'] = 'WCD_VAR_CBMG',
    ['component_combatpistol_varmod_lowrider'] = 'WCD_VAR_CBP',
    ['component_mg_varmod_lowrider'] = 'WCD_VAR_MG',
    ['component_pumpshotgun_varmod_lowrider'] = 'WCD_VAR_PSHT',
    ['component_snspistol_varmod_lowrider'] = 'WCD_VAR_SNS',
    ['component_specialcarbine_varmod_lowrider'] = 'WCD_VAR_SCAR',
    ['component_switchblade_varmod_var1'] = 'WCD_VAR_DESC',
    ['component_switchblade_varmod_var2'] = 'WCD_VAR_DESC',
    ['component_revolver_clip_01'] = 'WCD_P_CLIP1',
    ['component_revolver_varmod_boss'] = 'WCD_REV_VARB',
    ['component_revolver_varmod_goon'] = 'WCD_REV_VARG',
    ['component_smg_clip_03'] = 'WCD_CLIP3',
    ['component_carbinerifle_clip_03'] = 'WCD_CLIP3',
    ['component_assaultrifle_clip_03'] = 'WCD_CLIP3',
    ['component_gunrun_mk2_upgrade'] = 'WCD_VAR_GUN',
    ['component_snspistol_mk2_clip_02'] = 'WCD_CLIP2',
    ['component_at_scope_macro_02_mk2'] = 'WCD_SCOPE_MAC',
    ['component_at_scope_small_mk2'] = 'WCD_SCOPE_SML',
    ['component_raypistol_varmod_xmas18'] = 'WCD_VAR_RAY18',
    ['component_ceramicpistol_clip_02'] = 'WCD_CLIP2',
    ['component_ceramicpistol_supp'] = 'WCD_PI_SUPP',
    ['component_heavyrifle_camo'] = 'WCD_VAR_HRF',
    ['component_microsmg_varmod_security'] = 'WCD_VAR_MSMG',
    ['component_appistol_varmod_security'] = 'WCD_VAR_AP',
    ['component_pumpshotgun_varmod_security'] = 'WCD_VAR_PSHT'
}

local function fireRateMs(seconds)
    if not seconds then return nil end
    return math.floor(seconds * 1000 * 10000 + 0.5) / 10000
end

local function hasWeaponFlag(node, flagName)
    local flags = lib.childText(node, 'WeaponFlags')
    if not flags then return nil end

    for flag in flags:gmatch('%S+') do
        if flag == flagName then return true end
    end

    return nil
end

local function numUnlessDefault(node, tag, default)
    local value = lib.num(node, tag)
    if value == default then return nil end
    return value
end

local NOT_BUTCHER_BLADES = {
    WEAPON_BOTTLE = true
}

local function isButcherBlade(node, name)
    if NOT_BUTCHER_BLADES[name] then return nil end

    if hasWeaponFlag(node, 'MeleeBlade') or hasWeaponFlag(node, 'MeleeMachete') then
        return true
    end

    return nil
end

local function extractComponents(node)
    local components = {}
    for _, point in ipairs(lib.children(lib.child(node, 'AttachPoints'), 'Item')) do
        local bone = lib.childText(point, 'AttachBone')
        for _, comp in ipairs(lib.children(lib.child(point, 'Components'), 'Item')) do
            local name = lib.childText(comp, 'Name')
            if name then
                components[#components + 1] = {
                    nameHash = name,
                    isDefault = lib.boolean(comp, 'Default'),
                    attachBone = bone
                }
            end
        end
    end
    return components
end

local RELOAD_CLIP_TAGS = {
    'PedIdleReloadClipId',
    'PedIdleReloadEmptyClipId',
    'PedAimReloadClipId',
    'PedAimReloadEmptyClipId',
    'PedLowCoverReloadEmptyClipId',
    'PedLowLeftCoverReloadClipId',
    'PedLowRightCoverReloadClipId',
    'WeaponIdleReloadClipId',
    'WeaponIdleReloadEmptyClipId',
    'WeaponAimReloadClipId',
    'WeaponAimReloadEmptyClipId',
    'WeaponLowCoverReloadEmptyClipId',
    'WeaponLowLeftCoverReloadClipId',
    'WeaponLowRightCoverReloadClipId'
}

local function reloadClips(node)
    local clips, seen = {}, {}

    for _, tag in ipairs(RELOAD_CLIP_TAGS) do
        local clip = lib.childText(node, tag)
        if clip and clip ~= '' then
            clip = clip:lower()
            if not seen[clip] then
                seen[clip] = true
                clips[#clips + 1] = clip
            end
        end
    end

    return #clips > 0 and clips or nil
end

local function weaponAnimationItems(root)
    local out = {}

    for _, set in ipairs(lib.children(lib.child(root, 'WeaponAnimationsSets'), 'Item')) do
        local setName = lib.attr(set, 'key')

        for _, item in ipairs(lib.children(lib.child(set, 'WeaponAnimations'), 'Item')) do
            item.setName = setName
            out[#out + 1] = item
        end
    end

    return out
end

local function shortestClip(dicts, clips)
    local best

    for _, dict in ipairs(dicts) do
        local durations = clipDurations(dict)

        if durations then
            for _, clip in ipairs(clips) do
                local seconds = durations[clip]
                if seconds and (not best or seconds < best) then
                    best = seconds
                end
            end
        end
    end

    return best
end

local function ensureTextEntry(textEntry)
    if type(textEntry) ~= 'string' or textEntry == '' or textEntry == 'NULL' or textEntry == 'INVALID' or textEntry == 'UNKNOWN' then
        return nil
    end

    return textEntry
end

return {
    output = 'weapons.dat',

    fileTypes = {
        'WEAPONINFO_FILE',
        'WEAPONINFO_FILE_PATCH',
        'WEAPONCOMPONENTSINFO_FILE',
        'WEAPON_ANIMATIONS_FILE'
    },

    finalize = function(sections)
        if not clipDurations then return end

        local dictsByWeapon = {}
        for _, animation in pairs(sections.weaponAnimations) do
            local key = animation.weapon:upper()
            local dicts = dictsByWeapon[key]

            if not dicts then
                dicts = { list = {}, seen = {} }
                dictsByWeapon[key] = dicts
            end

            for _, dict in ipairs({ animation.streamed or '', animation.clipSet or '' }) do
                dict = dict:lower()
                if dict ~= '' and not dicts.seen[dict] then
                    dicts.seen[dict] = true
                    dicts.list[#dicts.list + 1] = dict
                end
            end
        end

        local components = {}
        for name, component in pairs(sections.components) do
            components[name:lower()] = component
        end

        local reloadData = {}
        for name, data in pairs(sections.reloadData) do
            reloadData[name:lower()] = data
        end

        local resolved, total = 0, 0

        for name, weapon in pairs(sections.weapons) do
            local dicts = dictsByWeapon[name:upper()]

            if dicts and weapon.components and not weapon.loopedReload and weapon.animReload then
                total = total + 1

                local reload = {}

                for _, attached in ipairs(weapon.components) do
                    local clip = components[attached.nameHash:lower()]
                    local dataName = clip and clip.type == 'CWeaponComponentClipInfo' and clip.reloadData

                    if dataName and not reload[dataName] then
                        local data = reloadData[dataName:lower()]
                        local seconds = data and data.clips and shortestClip(dicts.list, data.clips)

                        if seconds then
                            local rate = weapon.animReloadRate or 1.0
                            if not weapon.ignoreAnimReloadRateModifiers then
                                rate = rate * (data.rate or 1.0)
                            end

                            reload[dataName] = math.floor(seconds / rate * 1000 + 0.5) / 1000
                        end
                    end
                end

                if next(reload) then
                    weapon.reload = reload
                    resolved = resolved + 1
                end
            end
        end

        log(('weapon reloads: %d of %d reloadable weapons resolved to a clip length'):format(resolved, total))
    end,

    sections = {
        {
            name = 'weapons',
            roots = { 'CWeaponInfoBlob' },
            select = weaponInfoItems,
            extract = function(node, ctx)
                if lib.attr(node, 'type') ~= 'CWeaponInfo' then return nil end

                local name = lib.childText(node, 'Name')
                if not name then return nil end

                local group = lib.childText(node, 'Group')
                local gxtName = ensureTextEntry(lib.childText(node, 'HumanNameHash'))
                local gxtDescription = gxtName and gxtName:gsub('^WT_', 'WTD_') or nil

                wantLabel(gxtName)
                wantLabel(gxtDescription)

                local record = {
                    nameHash = name,
                    model = lib.childText(node, 'Model'),
                    group = group and group:lower() or nil,
                    ammo = lib.ref(node, 'AmmoInfo'),
                    clipSize = lib.num(node, 'ClipSize'),
                    gxtName = gxtName,
                    gxtDescription = gxtDescription,
                    vehicleWeaponHash = lib.childText(node, 'VehicleWeaponHash'),
                    carriedInHand = hasWeaponFlag(node, 'CarriedInHand'),
                    meleeBlade = hasWeaponFlag(node, 'MeleeBlade'),
                    butcherBlade = isButcherBlade(node, name),

                    damage = lib.num(node, 'Damage'),
                    fireRate = fireRateMs(lib.num(node, 'TimeBetweenShots')),
                    accuracySpread = lib.num(node, 'AccuracySpread'),
                    recoilShakeAmplitude = lib.num(node, 'RecoilShakeAmplitude'),
                    recoilAccuracyMax = lib.num(node, 'RecoilAccuracyMax'),
                    recoilErrorTime = lib.num(node, 'RecoilErrorTime'),
                    weaponRange = lib.num(node, 'WeaponRange'),
                    lockOnRange = lib.num(node, 'LockOnRange'),
                    damageFallOffRangeMin = lib.num(node, 'DamageFallOffRangeMin'),
                    damageFallOffRangeMax = lib.num(node, 'DamageFallOffRangeMax'),
                    damageFallOffModifier = lib.num(node, 'DamageFallOffModifier'),
                    headShotDamageModifierPlayer = lib.num(node, 'HeadShotDamageModifierPlayer'),
                    headShotDamageModifierAI = lib.num(node, 'HeadShotDamageModifierAI'),

                    damageType = lib.childText(node, 'DamageType'),
                    fireType = lib.childText(node, 'FireType'),
                    gun = hasWeaponFlag(node, 'Gun'),
                    networkPlayerDamageModifier = numUnlessDefault(node, 'NetworkPlayerDamageModifier', 1.0),
                    networkHitLimbsDamageModifier = numUnlessDefault(node, 'NetworkHitLimbsDamageModifier', 0.8),
                    minHeadShotDistancePlayer = numUnlessDefault(node, 'MinHeadShotDistancePlayer', 5.0),
                    maxHeadShotDistancePlayer = numUnlessDefault(node, 'MaxHeadShotDistancePlayer', 40.0),

                    bulletsInBatch = lib.num(node, 'BulletsInBatch'),
                    penetration = lib.num(node, 'Penetration'),
                    animReload = hasWeaponFlag(node, 'AnimReload'),
                    loopedReload = hasWeaponFlag(node, 'UseLoopedReloadAnim'),
                    bulletsPerAnimLoop = lib.num(node, 'BulletsPerAnimLoop'),
                    animReloadRate = lib.num(node, 'AnimReloadRate'),
                    ignoreAnimReloadRateModifiers = hasWeaponFlag(node, 'IgnoreAnimReloadRateModifiers')
                }

                local components = extractComponents(node)
                if #components > 0 then record.components = components end

                return name, record
            end
        },
        {
            name = 'ammo',
            roots = { 'CWeaponInfoBlob' },
            select = weaponInfoItems,
            extract = function(node, ctx)
                local itemType = lib.attr(node, 'type') or ''
                if not itemType:find('CAmmo', 1, true) then return nil end

                local name = lib.childText(node, 'Name')
                if not name then return nil end

                local specialType = lib.childText(node, 'AmmoSpecialType')
                if specialType == 'None' then specialType = nil end

                local infinite = nil
                for flag in (lib.childText(node, 'AmmoFlags') or ''):gmatch('%S+') do
                    if flag == 'InfiniteAmmo' then infinite = true end
                end

                return name, {
                    nameHash = name,
                    type = itemType,
                    max = lib.num(node, 'AmmoMax'),
                    specialType = specialType,
                    infinite = infinite
                }
            end
        },
        {
            name = 'components',
            roots = { 'CWeaponComponentInfoBlob' },
            select = function(root)
                return lib.children(lib.child(root, 'Infos'), 'Item')
            end,
            extract = function(node, ctx)
                local name = lib.childText(node, 'Name')
                if not name then return nil end

                local itemType = lib.attr(node, 'type')

                local record = {
                    nameHash = name,
                    type = itemType
                }

                if itemType ~= 'CWeaponComponentReloadData' then
                    local nameKey = name:lower()

                    local gxtName = ensureTextEntry(lib.childText(node, 'LocName'))
                    if not gxtName or gxtName == 'WCT_INVALID' then
                        gxtName = componentNameLabels[nameKey]
                    end

                    local gxtDescription = ensureTextEntry(lib.childText(node, 'LocDesc'))
                    if not gxtDescription or gxtDescription == 'WCD_INVALID' then
                        gxtDescription = componentDescLabels[nameKey]
                    end

                    wantLabel(gxtName)
                    wantLabel(gxtDescription)

                    record.model = lib.childText(node, 'Model')
                    record.gxtName = gxtName
                    record.gxtDescription = gxtDescription

                    record.damageModifier = lib.num(lib.child(node, 'DamageModifier'), 'DamageModifier')
                    local fallOff = lib.child(node, 'FallOffModifier')
                    record.fallOffRangeModifier = lib.num(fallOff, 'RangeModifier')
                    record.fallOffDamageModifier = lib.num(fallOff, 'DamageModifier')

                    record.ammo = lib.childText(node, 'AmmoInfo')

                    if itemType == 'CWeaponComponentClipInfo' then
                        record.clipSize = lib.num(node, 'ClipSize')
                        record.bulletsInBatch = lib.num(node, 'BulletsInBatch')
                        record.reloadData = lib.ref(node, 'ReloadData')
                    end
                end

                return name, record
            end
        },
        {
            name = 'reloadData',
            internal = true,
            roots = { 'CWeaponComponentInfoBlob' },
            select = function(root)
                return lib.children(lib.child(root, 'Data'), 'Item')
            end,
            extract = function(node, ctx)
                local name = lib.childText(node, 'Name')
                if not name or lib.attr(node, 'type') ~= 'CWeaponComponentReloadData' then return nil end

                return name, {
                    clips = reloadClips(node),
                    rate = lib.num(node, 'AnimRateModifier')
                }
            end
        },
        {
            name = 'weaponAnimations',
            internal = true,
            roots = { 'CWeaponAnimationsSets' },
            select = weaponAnimationItems,
            extract = function(node, ctx)
                local weapon = lib.attr(node, 'key')
                local setName = node.setName
                if not weapon or not setName then return nil end

                local clipSet = lib.childText(node, 'WeaponClipSetHash')
                local streamed = lib.childText(node, 'WeaponClipSetStreamedHash')
                if not clipSet and not streamed then return nil end

                return setName .. ':' .. weapon, {
                    set = setName,
                    weapon = weapon,
                    clipSet = clipSet,
                    streamed = streamed
                }
            end
        }
    }
}
