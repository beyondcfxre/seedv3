--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_GTA5 then
    E.PlayerResetFlagsNUM = 14
    E.PlayerResetFlags = {
        BlockWeaponEquipment = 0,
        BlockDefaultMoveRateOverride = 1,
        BlockCombatPunches = 2,
        BlockCombatSprint = 3,
        BlockCombatJump = 4,
        BlockCombatJutsus = 5,
        BlockCombatMode = 6,
        BlockToggleCombatMode = 7,
        BlockCombatJutsusFire = 8,
        BlockCombatTools = 9,
        BlockCombatParrying = 10,
        BlockJutsusInRockPrison = 11,
        BlockCombatJutsusDash = 12,
        BlockPostureChanges = 13,
    }
elseif IS_RDR3 then
    E.PlayerResetFlagsNUM = 0
    E.PlayerResetFlags = {}
end