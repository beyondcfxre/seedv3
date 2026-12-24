--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if IS_GTA5 then
    E.PlayerFlagsNUM = 7
    E.PlayerFlags = {
        BlockAnimations = 0,
        BlockAttachedAnimations = 1,
        BlockMovementClipsetChanges = 2,
        DisableClothesChanges = 3,
        IsUsingVendingMachine = 4,
        SeatSwapInProgress = 5,
        AllowViolentActions = 6,
    }
elseif IS_RDR3 then
    E.PlayerFlagsNUM = 1
    E.PlayerFlags = {
        StopWalkingStyleChanges = 0,
    }
end
