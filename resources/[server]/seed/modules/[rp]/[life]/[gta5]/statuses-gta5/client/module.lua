--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')
local CFG = m:CFG()

local isConsumptionPaused = false

m:OnNet('setStatusConsumptionPaused', function(paused)
    isConsumptionPaused = paused
end)

function m.IsStatusConsumptionPaused()
    return isConsumptionPaused
end

local function getCharacterStatuses()
    local character = CPlayer.Get('GM').character
    return character and character.statuses or nil
end

function m.GetStatusesMaximum(statusType)
    local characterStatuses = getCharacterStatuses()
    return characterStatuses and characterStatuses[statusType] and characterStatuses[statusType].maximum or nil
end

local function startStatusesTick()
    while true do
        Wait(2 * 60 * 1000)

        if isConsumptionPaused then
            goto continue
        end

        local characterStatuses = getCharacterStatuses()

        if characterStatuses then
            for statusType, status in pairs(characterStatuses) do
                if status.amount <= 0 then
                    goto ignore
                end

                if not CFG.StatusesConsumption[statusType] then
                    goto ignore
                end

                local predicted = not status.isBoostActivated

                m:EmitServer('consumeStatus', statusType, predicted)

                if predicted then
                    local newAmount = status.amount - CFG.StatusesConsumption[statusType]
                    status.amount = Utils.Math.LimitWithinRange(newAmount, 0, status.maximum)

                    if m.statusesEffects[statusType] then
                        m.statusesEffects[statusType](status.amount)
                    end

                    SEED.Emit('status:clientAmountUpdated', statusType, status.amount)
                end

                ::ignore::
            end
        end

        ::continue::
    end
end

m.GetCharacterStatuses = getCharacterStatuses
m.StartStatusesTick = startStatusesTick
