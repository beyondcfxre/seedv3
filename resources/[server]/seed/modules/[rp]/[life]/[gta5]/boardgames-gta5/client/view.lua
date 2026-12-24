--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("boardgames-gta5")

local View = {}

local CAM_FOV <const> = 45.0
local ZOOM_MIN <const> = 0.35
local ZOOM_MAX <const> = 1.4
local DEFAULT_PITCH <const> = 70.0
local MIN_PITCH <const> = 35.0
local FOCUS_SPEED <const> = 9.0

local cam
local camState

local function dot(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

local function applyCam()
    local s = camState
    local yaw = math.rad(s.yaw)
    local pitch = math.rad(s.pitch)
    local distance = s.distance * s.zoom
    local flat = distance * math.cos(pitch)
    local position = GetOffsetFromEntityInWorldCoords(s.board, s.center.x - math.sin(yaw) * flat, s.center.y - math.cos(yaw) * flat, s.height + distance * math.sin(pitch))
    local center = GetOffsetFromEntityInWorldCoords(s.board, s.center.x, s.center.y, s.height)
    local direction = center - position
    local heading = math.deg(math.atan(-direction.x, direction.y))
    local tilt = math.deg(math.asin(direction.z / #direction))

    SetCamCoord(cam, position.x, position.y, position.z)
    SetCamRot(cam, tilt, 0.0, heading, 2)
end

function View.Open(board, side, distance, pitch, height)
    View.Close()

    camState = {
        board = board,
        height = height or 0.03,
        yaw = side,
        pitch = pitch or DEFAULT_PITCH,
        minPitch = math.min(MIN_PITCH, pitch or DEFAULT_PITCH),
        distance = distance or 0.8,
        center = vec2(0.0, 0.0),
        zoom = 1.0,
        focus = vec2(0.0, 0.0),
        focusZoom = 1.0,
    }
    cam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamFov(cam, CAM_FOV)
    applyCam()
    RenderScriptCams(true, true, 600, true, true)
end

function View.Focus(x, y, zoom, yaw)
    if not cam then
        return
    end

    camState.focus = vec2(x or 0.0, y or 0.0)
    camState.focusZoom = x and zoom or 1.0
    camState.focusYaw = yaw or camState.focusYaw
end

function View.Close()
    if not cam then
        return
    end

    RenderScriptCams(false, true, 500, true, true)
    GAME.DestroyCam(cam, false)
    cam = nil
    camState = nil
end

function View.UpdateControls()
    if not cam then
        return
    end

    local s = camState

    if IsDisabledControlPressed(0, rageE.Controls.INPUT_CURSOR_CANCEL) then
        s.focusYaw = nil
        s.yaw += GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_LR) * 6.0
        s.pitch = math.max(s.minPitch, math.min(89.0, s.pitch - GetDisabledControlNormal(0, rageE.Controls.INPUT_LOOK_UD) * 4.0))
    end

    local blend = math.min(1.0, GetFrameTime() * FOCUS_SPEED)

    s.center += (s.focus - s.center) * blend
    s.zoom += (s.focusZoom - s.zoom) * blend

    if s.focusYaw then
        s.yaw += ((s.focusYaw - s.yaw + 180.0) % 360.0 - 180.0) * blend
    end

    if IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_SCROLL_UP) then
        s.distance = math.max(ZOOM_MIN, s.distance - 0.08)
    elseif IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_SCROLL_DOWN) then
        s.distance = math.min(ZOOM_MAX, s.distance + 0.08)
    end

    applyCam()
end

function View.CursorOnBoard(planeZ)
    if not cam then
        return nil
    end

    local board = camState.board
    local cursorX, cursorY = GetNuiCursorPosition()
    local width, height = GetActiveScreenResolution()
    local origin, ray = GAME.ScreenPositionToCameraRay(cursorX / width, cursorY / height)
    local planePoint = GetOffsetFromEntityInWorldCoords(board, 0.0, 0.0, planeZ)
    local normal = GetOffsetFromEntityInWorldCoords(board, 0.0, 0.0, 1.0) - GetEntityCoords(board)
    local denom = dot(ray, normal)

    if math.abs(denom) < 1e-4 then
        return nil
    end

    local t = dot(planePoint - origin, normal) / denom
    if t <= 0 then
        return nil
    end

    local hit = origin + ray * t

    return m.BoardOffset(board, hit)
end

function View.DrawCell(board, center, sizeX, sizeY, color)
    local hx, hy = sizeX / 2, sizeY / 2
    local z = center.z + 0.0015
    local a = GetOffsetFromEntityInWorldCoords(board, center.x - hx, center.y - hy, z)
    local b = GetOffsetFromEntityInWorldCoords(board, center.x + hx, center.y - hy, z)
    local c = GetOffsetFromEntityInWorldCoords(board, center.x + hx, center.y + hy, z)
    local d = GetOffsetFromEntityInWorldCoords(board, center.x - hx, center.y + hy, z)
    local r, g, bl, al = color[1], color[2], color[3], color[4]

    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, r, g, bl, al)
    DrawPoly(a.x, a.y, a.z, c.x, c.y, c.z, d.x, d.y, d.z, r, g, bl, al)
    DrawPoly(a.x, a.y, a.z, c.x, c.y, c.z, b.x, b.y, b.z, r, g, bl, al)
    DrawPoly(a.x, a.y, a.z, d.x, d.y, d.z, c.x, c.y, c.z, r, g, bl, al)
end

function View.DrawDot(board, center, radius, color)
    local segments = 16
    local z = center.z + 0.0016
    local mid = GetOffsetFromEntityInWorldCoords(board, center.x, center.y, z)
    local r, g, b, a = color[1], color[2], color[3], color[4]
    local last = GetOffsetFromEntityInWorldCoords(board, center.x + radius, center.y, z)

    for i = 1, segments do
        local angle = i / segments * 2 * math.pi
        local point = GetOffsetFromEntityInWorldCoords(board, center.x + math.cos(angle) * radius, center.y + math.sin(angle) * radius, z)

        DrawPoly(mid.x, mid.y, mid.z, last.x, last.y, last.z, point.x, point.y, point.z, r, g, b, a)
        DrawPoly(mid.x, mid.y, mid.z, point.x, point.y, point.z, last.x, last.y, last.z, r, g, b, a)
        last = point
    end
end

function View.DisableControls()
    DisableAllControlActions(0)
    EnableControlAction(0, rageE.Controls.INPUT_MP_TEXT_CHAT_ALL, true)
    EnableControlAction(0, rageE.Controls.INPUT_PUSH_TO_TALK, true)
end

function View.BoardClicked()
    return not m.hudHovered and IsDisabledControlJustPressed(0, rageE.Controls.INPUT_CURSOR_ACCEPT)
end

function View.BoardHeld()
    return IsDisabledControlPressed(0, rageE.Controls.INPUT_CURSOR_ACCEPT)
end

m.View = View
