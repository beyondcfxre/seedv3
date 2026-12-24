--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('target-selection')
local target = Modules.Get('target')

local DEFAULT_TARGET_DISTANCE <const> = 5.0
local SELECT_LABEL <const> = 'Sélectionner'
local CONTROL_FLAGS <const> = (1 << 8) + (1 << 9)
local isActive = false
local selectionTarget = nil

local function handleTargets(allowAutoSelect, customTargetDistance, selectCb)
    local distance = customTargetDistance ~= nil and customTargetDistance or DEFAULT_TARGET_DISTANCE

    selectionTarget = target.Player({ distance = distance, includeSelf = allowAutoSelect })

    selectionTarget:AddOption(SELECT_LABEL, 'mouse')
        :SetExclusive()
        :on('select', function(ctx)
            if not isActive then
                return
            end

            local playerId = NetworkGetPlayerIndexFromPed(ctx.entity)
            isActive = false
            selectCb(playerId, GetPlayerServerId(playerId))
        end)
end

local function handleControls(allowAutoSelect, blockControls, selectCb, cancelCb, customHelpText)
    local selfControl <const> = GAME.GetControl('context_secondary')

    m:Thread(function()
        if blockControls then
            SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)
        end

        local helpText = customHelpText or 'Veuillez sélectionner une personne'

        while isActive do
            if allowAutoSelect then
                GAME.HelpText(helpText .. '\n~INPUT_FRONTEND_RRIGHT~ pour annuler\n~INPUT_context_secondary~ pour vous sélectionner')

                if selfControl:JustReleased() then
                    isActive = false
                    local player = CPlayer()
                    selectCb(player.ID, player.ServerID)
                end
            else
                GAME.HelpText(helpText .. '\n~INPUT_FRONTEND_RRIGHT~ pour annuler')
            end

            if IsDisabledControlJustReleased(0, 194) then
                isActive = false
                if cancelCb then
                    cancelCb()
                end
            end

            Wait(0)
        end

        selectionTarget:Destroy()
        selectionTarget = nil

        if blockControls then
            SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)
        end
    end)
end

local function startTargetSelection(allowAutoSelect, blockControls, selectCb, cancelCb, customHelpText, customTargetDistance)
    if isActive then return end
    isActive = true

    handleTargets(allowAutoSelect, customTargetDistance, selectCb)
    handleControls(allowAutoSelect, blockControls, selectCb, cancelCb, customHelpText)
end

m.StartSelection = startTargetSelection