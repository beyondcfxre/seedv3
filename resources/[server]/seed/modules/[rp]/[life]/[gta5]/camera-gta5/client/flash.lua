--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("camera-gta5")

local CFG = m:CFG()

local FLASH_MS <const> = 120
local BLIND_MS <const> = 300
local LIGHT_RANGE <const> = 15.0
local LIGHT_INTENSITY <const> = 12.0
local BLIND_ALPHA <const> = 120

local function drawFlash(coords, blinding)
    m:Thread(function()
        local start <const> = GetGameTimer()
        local now = start

        while now - start < math.max(FLASH_MS, blinding and BLIND_MS or 0) do
            if now - start < FLASH_MS then
                DrawLightWithRange(
                    coords.x, coords.y, coords.z,
                    255, 255, 255,
                    LIGHT_RANGE, LIGHT_INTENSITY
                )
            end

            if blinding then
                DrawRect(
                    0.5, 0.5,
                    1.0, 1.0,
                    255, 255, 255, math.floor(BLIND_ALPHA * (1.0 - (now - start) / BLIND_MS))
                )
            end

            Wait(0)
            now = GetGameTimer()
        end
    end)
end

function m.Flash(coords)
    drawFlash(coords, false)

    m:EmitServer("flash", m.itemUniqueId, coords)
end

local MAX_AGE <const> = 1
local BLIND_DISTANCE <const> = 20.0

AddStateBagChangeHandler("cameraFlash", nil, function(bagName, _, value)
    local serverId <const> = GAME.GetPlayerServerIdFromStateBagName(bagName)
    local localPlayer <const> = CPlayer()

    if serverId == localPlayer.ServerID or GetCloudTimeAsInt() - value.at > MAX_AGE then
        return
    end

    local coords <const> = value.coords
    local distance <const> = #(localPlayer.Coords - coords)

    if distance > CFG.FlashRange then
        return
    end

    drawFlash(coords, GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z) and distance <= BLIND_DISTANCE)
end)
