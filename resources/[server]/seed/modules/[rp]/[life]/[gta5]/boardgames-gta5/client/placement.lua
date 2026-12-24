--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local ui = Modules.Get("ui")

local pauseMenu = Modules.Get("pausemenu")

local inventory = Modules.Get("inventory")

local CONTROLS <const> = rageE.Controls
local INPUT_ATTACK <const> = CONTROLS.INPUT_ATTACK
local INPUT_FRONTEND_CANCEL <const> = CONTROLS.INPUT_FRONTEND_CANCEL
local INPUT_FRONTEND_PAUSE_ALTERNATE <const> = CONTROLS.INPUT_FRONTEND_PAUSE_ALTERNATE
local INPUT_FRONTEND_RRIGHT <const> = CONTROLS.INPUT_FRONTEND_RRIGHT
local INPUT_CURSOR_SCROLL_UP <const> = CONTROLS.INPUT_CURSOR_SCROLL_UP
local INPUT_CURSOR_SCROLL_DOWN <const> = CONTROLS.INPUT_CURSOR_SCROLL_DOWN
local INPUT_WEAPON_WHEEL_NEXT <const> = CONTROLS.INPUT_WEAPON_WHEEL_NEXT
local INPUT_WEAPON_WHEEL_PREV <const> = CONTROLS.INPUT_WEAPON_WHEEL_PREV

local BLOCKED_CONTROLS <const> = {
    INPUT_ATTACK,
    CONTROLS.INPUT_AIM,
    CONTROLS.INPUT_ATTACK2,
    CONTROLS.INPUT_MELEE_ATTACK_LIGHT,
    CONTROLS.INPUT_MELEE_ATTACK_HEAVY,
    CONTROLS.INPUT_MELEE_ATTACK_ALTERNATE,
    CONTROLS.INPUT_MELEE_BLOCK,
    CONTROLS.INPUT_MELEE_ATTACK1,
    CONTROLS.INPUT_MELEE_ATTACK2,
    CONTROLS.INPUT_SELECT_WEAPON,
    INPUT_WEAPON_WHEEL_NEXT,
    INPUT_WEAPON_WHEEL_PREV,
    CONTROLS.INPUT_SELECT_NEXT_WEAPON,
    CONTROLS.INPUT_SELECT_PREV_WEAPON,
    INPUT_FRONTEND_PAUSE_ALTERNATE,
    INPUT_CURSOR_SCROLL_UP,
    INPUT_CURSOR_SCROLL_DOWN,
    INPUT_FRONTEND_RRIGHT,
}

local SHAPE_TEST_FLAGS <const> = rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects
local MIN_FLATNESS <const> = 0.9
local ROTATE_STEP <const> = 15.0
local PREVIEW_ALPHA <const> = 200
local BLOCKED_ALPHA <const> = 90
local ARM_DELAY <const> = 350
local PLACE_ANIM_DICT <const> = "anim@heists@money_grab@briefcase"
local PLACE_ANIM <const> = "put_down_case"

local placing = false
local handTaken = false

SEED.On("inventory:handTaken", function()
    handTaken = placing
end)

local function castRay(from, to, ignore)
    local handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, SHAPE_TEST_FLAGS, ignore, rageE.TraceOptionFlags.OptionDefault)
    local _, hit, point, normal = GetShapeTestResult(handle)

    if hit == true or hit == 1 then
        return point, normal
    end
end

m.CastRay = castRay

local function aimAtSurface(preview)
    local pedCoords = CPlayer().Coords
    local camCoords = GetGameplayCamCoord()
    local direction = Utils.Math.RotationToDirection(GetGameplayCamRot(2))
    local tip = camCoords + direction * (#(camCoords - pedCoords) + m.PLACE_DISTANCE)
    local point, normal = castRay(camCoords, tip, preview)
    local target = point or tip

    if not point or #(point - pedCoords) > m.PLACE_DISTANCE then
        local flat = vec3(target.x - pedCoords.x, target.y - pedCoords.y, 0.0)
        local length = #flat

        if length < 0.01 then
            return nil
        end

        local edge = pedCoords + flat * (math.min(length, m.PLACE_DISTANCE * 0.9) / length)

        point, normal = castRay(edge + vec3(0.0, 0.0, 1.0), edge - vec3(0.0, 0.0, 3.0), preview)
    end

    if not point then
        return nil
    end

    return point, normal.z >= MIN_FLATNESS, normal
end

local function pickSpot(game)
    local freeModel = GAME.RequestModel(game.board)
    local preview = CreateObjectNoOffset(joaat(game.board), 0.0, 0.0, 0.0, false, false, false)
    local spin = 180.0
    local armedAt = GetGameTimer() + ARM_DELAY
    local hints = ui.Hints.New({ exclusive = true })

    freeModel()
    SetEntityCollision(preview, false, false)
    FreezeEntityPosition(preview, true)

    hints:Add(i18nU("boardgames_place"), INPUT_ATTACK)
    hints:Add(i18nU("boardgames_hint_rotate"), INPUT_CURSOR_SCROLL_UP)
    hints:Add(i18nU("cancel"), INPUT_FRONTEND_CANCEL)
    hints:Show()

    local result

    while true do
        if handTaken or CPlayer().Dead or not CPlayer().OnFoot then
            break
        end

        for i = 1, #BLOCKED_CONTROLS do
            DisableControlAction(0, BLOCKED_CONTROLS[i], true)
        end

        DisablePlayerFiring(CPlayer().ID, true)
        pauseMenu.CaptureEscape()

        if IsDisabledControlJustPressed(0, INPUT_CURSOR_SCROLL_UP) or IsDisabledControlJustPressed(0, INPUT_WEAPON_WHEEL_NEXT) then
            spin += ROTATE_STEP
        elseif IsDisabledControlJustPressed(0, INPUT_CURSOR_SCROLL_DOWN) or IsDisabledControlJustPressed(0, INPUT_WEAPON_WHEEL_PREV) then
            spin -= ROTATE_STEP
        end

        local coords, valid, normal = aimAtSurface(preview)
        local heading = GetGameplayCamRot(2).z + spin

        SetEntityVisible(preview, coords ~= nil, false)

        if coords then
            SetEntityCoordsNoOffset(preview, coords.x, coords.y, coords.z, false, false, false)
            SetEntityHeading(preview, heading)
            GAME.AlignEntityToNormal(preview, normal)

            if game.scale then
                m.ScaleEntity(preview, vec3(game.scale, game.scale, game.scale))
            end

            SetEntityAlpha(preview, valid and PREVIEW_ALPHA or BLOCKED_ALPHA, false)
        end

        if GetGameTimer() >= armedAt and IsDisabledControlJustPressed(0, INPUT_ATTACK) then
            if coords and valid then
                result = { coords = coords, heading = heading % 360.0, normal = normal }
                break
            end

            m.NotifyError(m.Errors.BAD_SURFACE)
        end

        if IsDisabledControlJustPressed(0, INPUT_FRONTEND_PAUSE_ALTERNATE) or IsDisabledControlJustPressed(0, INPUT_FRONTEND_RRIGHT) then
            pauseMenu.SwallowEscape()
            break
        end

        Wait(0)
    end

    hints:Destroy()
    GAME.DeleteEntity(preview)

    return result
end

local function playPlaceAnim(coords)
    local ped = CPlayer().Ped
    local freeDict = GAME.RequestAnimDict(PLACE_ANIM_DICT)

    GAME.TurnTo(ped, coords, { timeout = 600 })
    TaskPlayAnim(ped, PLACE_ANIM_DICT, PLACE_ANIM, 8.0, -8.0, 1200, 48, 0.0, false, false, false)
    freeDict()
    Wait(700)
end

m:OnNet("startPlacement", function(gameType)
    if placing then
        return
    end

    local game = m.GetGames()[gameType]
    if not game then
        return
    end

    placing = true
    handTaken = false
    inventory.CloseInventory()

    local spot = pickSpot(game)

    if spot then
        playPlaceAnim(spot.coords)
        m:EmitServerCb("place", m.NotifyError, spot.coords, spot.heading, spot.normal)
    else
        m:EmitServerCb("place", function() end)
    end

    placing = false
end)
