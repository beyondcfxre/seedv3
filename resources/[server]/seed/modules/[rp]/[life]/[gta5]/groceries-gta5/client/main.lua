--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local function canRobEntity()
    local typeFlags = 4

    if IS_PROJECT_ATTRIBUTE('wl') then
        typeFlags = typeFlags | 1
    end

    return IsPedArmed(CPlayer().Ped, typeFlags)
end

function m.GetGroceryInteractions(grocery)
    return {
        {
            icon = 'crosshair',
            label = i18nU('rob'),
            onSelect = function()
                m.StartRob(grocery.id)
            end,
            showWhen = function()
                return grocery.clerkState == m.ClerkStates.IDLE and canRobEntity()
            end
        },
        {
            icon = 'dollar-sign',
            label = i18nU('buy'),
            onSelect = function()
                m.OpenGroceryUI(grocery)
            end,
            showWhen = function()
                return not grocery:IsClerkAway() and not canRobEntity()
            end,
            unlockWhen = function()
                if m.currentRobbingGroceryId == grocery.id then
                    return false, i18n('robbery_in_progress')
                end

                if grocery.clerkState == m.ClerkStates.HELD_UP then
                    return false, i18n('robbery_in_progress')
                end

                return true
            end
        },
    }
end
