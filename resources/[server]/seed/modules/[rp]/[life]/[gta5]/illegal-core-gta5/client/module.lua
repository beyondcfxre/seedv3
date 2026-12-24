--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm("illegal-core-gta5")
local CFG <const> = m:CFG()

local CFG = m:CFG()

m.currentCrew = nil

function m.GetCurrentCrew()
    return m.currentCrew
end

function m.LocalizeCrewInvitationPolicy(invitationPolicy)
    return m.CrewInvitationPolicy.PUBLIC == invitationPolicy and i18n("illegal_core_policy_public") or i18n("by_invitation")
end

function m.ShowCrewNameInput()
    local inputBox = SEED.Classes.InputBox(i18n("crew_name"), { maxCharacters = CFG.CrewMaxNameLength })
    local p = promise.new()

    inputBox:on('confirmed', function(result)
        p:resolve(result)
        inputBox:Close()
    end)

    local result = Citizen.Await(p)

    if not result or result == "" then
        return false, m.GetErrorMessage(0x1)
    end

    if not m.IsLabelValid(result) then
        return false, m.GetErrorMessage(0x3)
    end

    if #result > CFG.CrewMaxNameLength then
        return false, m.GetErrorMessage(0x4)
    end

    return true, result
end

function m.GetRequiredXp(crew)
    for i = 1, #CFG.XpThresholds do
        local requiredXp = CFG.XpThresholds[i]
        if requiredXp > crew.xp then
            return requiredXp
        end
    end
end
