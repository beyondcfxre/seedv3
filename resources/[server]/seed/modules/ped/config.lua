--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

MinPlayTimeToAttack = DEV and 0 or 30 * 60 * 1000
MinPlayTimeToUseWeapon = DEV and 0 or 1 * 60 * 60 * 1000

BlockHeadShots = not CHECK_SERVER_ID("unity")