--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

if CHECK_SERVER_ID("hurricane") then
    CFG.Bills = {
        ["small_heal"] = 20000,
        ["big_heal"] = 28000,
        ["revive"] = 36000
    }
else
    CFG.Bills = {
        ["small_heal"] = 1200,
        ["big_heal"] = 2500,
        ["revive"] = 3500
    }
end

if CHECK_SERVER_ID("hurricane") then
    CFG.RespawnDelay = 0
else
    CFG.RespawnDelay = 15 * 60 * 1000
end

CFG.AllowRespawn = 5 * 60 * 1000

CFG.ReviveReward = 0

CFG.HealerPrice = 5000
CFG.HealerMedicRange = 100.0

CFG.PharmacyItems = {}
CFG.TimeOfAnimation = 10 * 1000
CFG.WeaponLicensePrice = 200000

CFG.PermanentDamageRatio = 0.1

CFG.BandageAnim = {
    dict = 'emergency1@bandagearm@clip', name = 'bandagearm_clip', flag = 48, duration = 6300,
    prop = { model = 'bandage2', bone = 28252, pos = vector3(-0.23, -0.12, 0.09), rot = vector3(137.97, -34.49, 88.56), delay = 250 },
    sound = { name = 'bandage', volume = 0.6 }
}

CFG.RemoveWeaponsAfterRPDeath = true
if CHECK_SERVER(eServerType.HURRICANE) then
    CFG.DontRemoveWeaponsGroupsWithLicense = {}
else
    CFG.DontRemoveWeaponsGroupsWithLicense = {
        ['group_pistol'] = true
    }
end

CFG.RestockItems = {
    {
        label = i18nU('medikit'),
        value = 'medikit'
    },
    {
        label =  i18nU('bandage'),
        value = 'bandage'
    },
}

CFG.WeaponDisabledAfterReviveDuration = 10 * 60 * 1000
CFG.InjuredWalkStyleAfterReviveDuration = 5 * 60 * 1000
CFG.JumpingDisabledAfterReviveDuration = 5 * 60 * 1000
CFG.ScreenEffectAfterReviveDuration = 30 * 1000
CFG.SprintingDisabledAfterReviveDuration = 30 * 1000

CFG.ScreenEffectAfterRevive = 'DrugsDrivingOut'

CFG.AutoRespawnAfterReconnect = not CHECK_SERVER_ID("hurricane")

SetSchemaCFG('ambulance', CFG)
