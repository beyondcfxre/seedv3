--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('drugs-gta5')
local CFG = m:CFG()

function m.TickCokeSpot(spot, progressUpdatedCb)
    if spot.progress >= 100 then
        return false
    end

    if spot.acidAmount < CFG.AcidPerBottle or spot.etherAmount < CFG.EtherPerBottle then
        return false
    end

    local previousEtherAmount = spot.etherAmount
    local previousAcidAmount = spot.acidAmount
    local previousProgress = spot.progress

    local bonusPercentage = 0

    if spot.etherAmount >= CFG.MinIngredientForBonus then
        bonusPercentage += CFG.HighIngredientBonus
    end

    if spot.acidAmount >= CFG.MinIngredientForBonus then
        bonusPercentage += CFG.HighIngredientBonus
    end

    if spot.etherAmount > 0 then
        spot.etherAmount = Utils.Math.LimitWithinRange(spot.etherAmount - CFG.EtherDecreasePerInterval, 0, 100)
    end

    if spot.acidAmount > 0 then
        spot.acidAmount = Utils.Math.LimitWithinRange(spot.acidAmount - CFG.AcidDecreasePerInterval, 0, 100)
    end

    local progressToAdd = 100 * (m.COKE_CHECK_INTERVAL / CFG.CokeTimeBeforeFinalState)
    local progressBonus <const> = progressToAdd * bonusPercentage / 100
    progressToAdd += progressBonus

    spot.progress = Utils.Math.LimitWithinRange(spot.progress + progressToAdd, 0, 100)

    if previousProgress ~= spot.progress then
        if progressUpdatedCb then
            progressUpdatedCb(spot.progress)
        end
    end

    if spot.progress ~= previousProgress or spot.etherAmount ~= previousEtherAmount or spot.acidAmount ~= previousAcidAmount then
        return true
    end

    return false
end