--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SEED.FreezePlayer = SEED.UnsupportedHelper('SEED.FreezePlayer')

SEED.RevivePlayer = SEED.UnsupportedHelper('SEED.RevivePlayer')

SEED.HealPlayer = SEED.UnsupportedHelper('SEED.HealPlayer')

SEED.SetPlayerHealth = SEED.UnsupportedHelper('SEED.SetPlayerHealth')

SEED.SetPlayerArmour = SEED.UnsupportedHelper('SEED.SetPlayerArmour')

local permanentDamage = 0

function SEED.SetPlayerPermanentDamage(amount)
    if amount == permanentDamage then
        return
    end

    permanentDamage = amount
    SEED.Emit('player:permanentDamageUpdated', amount)
end

function SEED.GetPlayerPermanentDamage()
    return permanentDamage
end
