--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('head-displays')

local ROLL_TUMBLE_MS <const> = 1200
local ROLL_FACE_MS <const> = 90
local ROLL_POP_MS <const> = 220
local ROLL_SHOW_MS <const> = 7000
local ROLL_OUT_MS <const> = 400
local ROLL_REACH <const> = 25.0
local ROLL_ABOVE_HEAD <const> = 0.35
local SKEL_HEAD <const> = 0x796E

local DIE_HEIGHT <const> = 0.05
local DIE_RADIUS <const> = 0.2
local DIE_BORDER <const> = 0.045
local PIP_SIZE <const> = 0.2
local PIP_STEP <const> = 0.26

local DICE_FONT <const> = 4

local FACES <const> = {
    { { 0, 0 } },
    { { -1, -1 }, { 1, 1 } },
    { { -1, -1 }, { 0, 0 }, { 1, 1 } },
    { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } },
    { { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } },
    { { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } }
}

local activeRolls = {}

m:OnNet('narration', function(text)
    if type(text) ~= 'string' then
        return
    end

    TriggerEvent('chat:addMessage', {
        color = { 255, 255, 255 },
        multiline = true,
        args = { '^*Narration', '^*' .. text }
    })
end)

m:OnNet('roll', function(serverId, name, value)
    if math.type(serverId) ~= 'integer' or type(name) ~= 'string' or math.type(value) ~= 'integer' then
        return
    end

    activeRolls[serverId] = { value = value, startedAt = GetGameTimer() }

    SetTimeout(ROLL_TUMBLE_MS, function()
        TriggerEvent('chat:addMessage', {
            color = { 255, 226, 120 },
            multiline = true,
            args = { ('%s a lancé les dés'):format(name), ('%d (de 0 à 100)'):format(value) }
        })
    end)
end)

local function drawRoundedSquare(height, radius, r, g, b)
    local aspect <const> = GetAspectRatio(false)
    local width <const> = height / aspect
    local radiusX <const> = radius / aspect
    local cornerX <const> = (width - radiusX) / 2.0
    local cornerY <const> = (height - radius) / 2.0

    DrawRect(0.0, 0.0, width - radiusX * 2.0, height, r, g, b, 255)
    DrawRect(-cornerX, 0.0, radiusX, height - radius * 2.0, r, g, b, 255)
    DrawRect(cornerX, 0.0, radiusX, height - radius * 2.0, r, g, b, 255)

    DrawSpriteUv('prompt_ui', 'key', -cornerX, -cornerY, radiusX, radius, 0.0, 0.0, 0.5, 0.5, 0.0, r, g, b, 255)
    DrawSpriteUv('prompt_ui', 'key', cornerX, -cornerY, radiusX, radius, 0.5, 0.0, 1.0, 0.5, 0.0, r, g, b, 255)
    DrawSpriteUv('prompt_ui', 'key', -cornerX, cornerY, radiusX, radius, 0.0, 0.5, 0.5, 1.0, 0.0, r, g, b, 255)
    DrawSpriteUv('prompt_ui', 'key', cornerX, cornerY, radiusX, radius, 0.5, 0.5, 1.0, 1.0, 0.0, r, g, b, 255)
end

local function drawPips(height, face)
    local aspect <const> = GetAspectRatio(false)
    local pip <const> = height * PIP_SIZE
    local step <const> = height * PIP_STEP
    local pips <const> = FACES[face]

    for i = 1, #pips do
        DrawSprite('prompt_ui', 'key', pips[i][1] * step / aspect, pips[i][2] * step, pip / aspect, pip, 0.0, 25, 25, 25, 255)
    end
end

local function drawNumber(height, value)
    local text <const> = tostring(value)
    local scale <const> = height * (#text >= 3 and 7.0 or 10.0)
    local textHeight <const> = GetRenderedCharacterHeight(scale, DICE_FONT)

    SetTextFont(DICE_FONT)
    SetTextScale(0.0, scale)
    SetTextColour(25, 25, 25, 255)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, -textHeight * 0.6)
end

local function drawDie(roll, elapsed, scale)
    local height = DIE_HEIGHT * scale

    if elapsed >= ROLL_SHOW_MS - ROLL_OUT_MS then
        height = height * math.max(0.0, (ROLL_SHOW_MS - elapsed) / ROLL_OUT_MS)
    elseif elapsed >= ROLL_TUMBLE_MS then
        local pop <const> = math.min(1.0, (elapsed - ROLL_TUMBLE_MS) / ROLL_POP_MS)
        height = height * (1.0 + 0.3 * (1.0 - pop))
    end

    if height <= 0.001 then
        return
    end

    local border <const> = height * DIE_BORDER
    local radius <const> = height * DIE_RADIUS

    drawRoundedSquare(height + border * 2.0, radius + border, 20, 20, 20)
    drawRoundedSquare(height, radius, 245, 245, 245)

    if elapsed < ROLL_TUMBLE_MS then
        drawPips(height, (math.floor(elapsed / ROLL_FACE_MS) * 5) % 6 + 1)
    else
        drawNumber(height, roll.value)
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            if next(activeRolls) == nil then
                Wait(250)
            else
                Wait(0)

                local now <const> = GetGameTimer()
                local camCoords <const> = GetFinalRenderedCamCoord()

                for serverId, roll in pairs(activeRolls) do
                    local elapsed <const> = now - roll.startedAt
                    local player <const> = GetPlayerFromServerId(serverId)

                    if elapsed >= ROLL_SHOW_MS or player == -1 then
                        activeRolls[serverId] = nil
                    else
                        local ped <const> = GetPlayerPed(player)
                        local head <const> = GetPedBoneCoords(ped, SKEL_HEAD, 0.0, 0.0, 0.0)
                        local coords <const> = vec3(head.x, head.y, head.z + ROLL_ABOVE_HEAD)
                        local distance <const> = #(coords - camCoords)

                        if distance < ROLL_REACH and IsEntityVisible(ped) then
                            SetDrawOrigin(coords.x, coords.y, coords.z, 0)
                            drawDie(roll, elapsed, math.max(0.35, math.min(1.0, 3.0 / distance)))
                            ClearDrawOrigin()
                        end
                    end
                end
            end
        end
    end)
end)
