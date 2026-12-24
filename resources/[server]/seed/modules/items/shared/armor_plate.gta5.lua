--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

function m.PlanArmorPlate(extra, cfg)
    cfg = cfg or m:CFG().ArmorPlate

    if extra.cos then
        return false, 'spent'
    end

    local armour, recharges = extra.dur or 0, extra.rc or 0

    if armour >= cfg.MaxArmour then
        return false, 'full'
    end

    if recharges >= cfg.MaxRecharges then
        return false, 'spent'
    end

    return true, math.min(cfg.MaxArmour, armour + math.ceil(cfg.MaxArmour / cfg.PlatesToFull)), recharges + 1
end

function m.IsKevlarBroken(extra, cfg)
    cfg = cfg or m:CFG().ArmorPlate

    return (extra.dur or 0) <= 0 and (extra.rc or 0) >= cfg.MaxRecharges
end
