--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("admin")
local entityStreamer = Modules.Get('entity-streamer')

m.isShadowActive = false

local ghosts <const> = {}

local function addGhost(ghost)
    ghosts[ghost.playerServerId] = ghost
    local ghostPed = entityStreamer.StreamableEntity(rageE.EntityType.Ped, ghost.skin?.model or `mp_m_freemode_01`, vec4(ghost.position - vec3(0.0, 0.0, 1.0), ghost.heading))

    ghostPed:on('streamedIn', function(pedHandle)
        ghost.handle = pedHandle

        FreezeEntityPosition(pedHandle, true)
        SetEntityInvincible(pedHandle, true)
        SetBlockingOfNonTemporaryEvents(pedHandle, true)

        if ghost.skin then
            GTA5.ApplyPedSkin(pedHandle, ghost.skin)
        else
            SetPedDefaultComponentVariation(pedHandle)
        end

        SetEntityAlpha(pedHandle, 150, false)
        SetEntityCollision(pedHandle, false, true)

        m:Thread(function()
            local r, g, b = GetHudColour(4)
            local color <const> = { r, g, b, 150 }
            local nameText <const> = ("[%i] %s (%s)"):format(ghost.playerServerId, ghost.name, ghost.timeStr)
            local _, modelMax = GetModelDimensions(GetEntityModel(pedHandle))
            local nameCoords <const> = GetEntityCoords(pedHandle) + vec3(0.0, 0.0, modelMax.z + 0.3)
            local dropLabelCoords <const> = nameCoords + vec3(0.0, 0.0, 0.08)

            while ghost.handle == pedHandle do
                GAME.DrawText3D(nameText, nameCoords, 0.8, 0, color)
                GAME.DrawText3D(ghost.dropLabel, dropLabelCoords, 0.6, 0, color)
                Wait(0)
            end
        end)
    end)

    ghostPed:on('streamedOut', function(pedHandle)
        ghost.handle = nil
    end)

    ghost.streamablePed = ghostPed
end

local function removeGhost(ghost)
    if ghost.streamablePed then
        ghost.streamablePed:Delete()
        ghost.streamablePed = nil
    end

    ghost.handle = nil

    ghosts[ghost.playerServerId] = nil
end

m:OnNet("addGhost", function(ghost)
    addGhost(ghost)
end)

m:OnNet("removeGhosts", function(ghostsServerIdsToRemove)
    for i = 1, #ghostsServerIdsToRemove do
        local ghostPlayerServerId <const> = ghostsServerIdsToRemove[i]
        local ghost <const> = ghosts[ghostPlayerServerId]

        if ghost then
            removeGhost(ghost)
        end
    end
end)

m:OnNet("toggleShadowTrace", function(isSubscribed, incomingGhosts)
    m.isShadowActive = isSubscribed

    m.shadowTraceBtn:SetChecked(isSubscribed)

    if m.isShadowActive then
        for i = 1, #incomingGhosts do
            addGhost(incomingGhosts[i])
        end
    else
        for ghostPlayerServerId, ghost in pairs(ghosts) do
            removeGhost(ghost)
        end
    end
end)
