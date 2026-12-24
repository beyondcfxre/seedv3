--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local Generator = m.Generator

local editorPeds = {}

function Generator.OnEditorSelected(nodeId, fieldValues)
    local positions = fieldValues.positions
    if rawtype(positions) ~= 'table' then
        return
    end

    local peds = {}

    for i = 1, #positions do
        local pos = positions[i]
        local ped = GAME.SpawnPed('a_m_m_skater_01', vector3(pos.x, pos.y, pos.z), pos.w or 0.0, false, true)

        if ped and DoesEntityExist(ped) then
            SetEntityInvincible(ped, true)
            SetEntityCollision(ped, false, false)
            FreezeEntityPosition(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
            SetPedDefaultComponentVariation(ped)
            SetEntityAlpha(ped, 200, false)

            peds[#peds + 1] = ped
        end
    end

    editorPeds[nodeId] = peds
end

function Generator.OnEditorDeselected(nodeId)
    local peds = editorPeds[nodeId]
    if not peds then
        return
    end

    editorPeds[nodeId] = nil

    for i = 1, #peds do
        if DoesEntityExist(peds[i]) then
            DeleteEntity(peds[i])
        end
    end
end