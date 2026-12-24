--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('police-tape-gta5')

local CFG = m:CFG()

local sqrt, sin, min, max, ceil, floor = math.sqrt, math.sin, math.min, math.max, math.ceil, math.floor

local DrawTexturedPoly = DrawTexturedPoly
local IsSphereVisible = IsSphereVisible

local TXD <const> = 'seed_police_tape'

local REPEAT <const> = CFG.Tape.Repeat
local HALF_WIDTH <const> = CFG.Tape.Width / 2

local MIN_WIND <const> = 1.5
local MAX_WIND <const> = 15.0

local STEEP <const> = 0.2

local LIE_HEIGHT <const> = 0.15

local INVALID_TINT <const> = { 255, 70, 60 }

local SELECTED_TINT <const> = { 255, 135, 105 }

local nearTextures = {}
local farTextures = {}

local drawnShapes = {}
local previewShape = nil

local drawing = false

local qx, qy = {}, {}

local ordered = {}

function m.TapeShape(a, b, style)
    local dx <const>, dy <const>, dz <const> = b.x - a.x, b.y - a.y, b.z - a.z
    local length <const> = max(sqrt(dx * dx + dy * dy + dz * dz), 1e-3)
    local sag <const> = CFG.Tape.SagBase + CFG.Tape.SagPerMeter * length
    local tiles <const> = max(1, ceil(length / REPEAT - 1e-4))

    local flat <const> = sqrt(dx * dx + dy * dy)
    local sx, sy = 1.0, 0.0

    if flat > 1e-3 then
        sx, sy = -dy / flat, dx / flat
    end

    local px, py, pz, wx, wy, wz, bow, ts = {}, {}, {}, {}, {}, {}, {}, {}

    for k = 0, tiles do
        local t <const> = min(k * REPEAT, length) / length
        local i <const> = k + 1

        ts[i] = t
        bow[i] = 4.0 * t * (1.0 - t)
        px[i], py[i], pz[i] = a.x + dx * t, a.y + dy * t, a.z + dz * t - sag * bow[i]

        local tx, ty, tz = dx, dy, dz - sag * 4.0 * (1.0 - 2.0 * t)
        local tl <const> = sqrt(tx * tx + ty * ty + tz * tz)
        tx, ty, tz = tx / tl, ty / tl, tz / tl

        local ux, uy, uz = -tz * tx, -tz * ty, 1.0 - tz * tz
        local ul = sqrt(ux * ux + uy * uy + uz * uz)

        if ul < STEEP then
            ux, uy, uz, ul = sx, sy, 0.0, 1.0
        end

        wx[i], wy[i], wz[i] = ux / ul * HALF_WIDTH, uy / ul * HALF_WIDTH, uz / ul * HALF_WIDTH
    end

    return {
        style = style,
        ax = a.x, ay = a.y, az = a.z,
        dx = dx, dy = dy, dz = dz,
        sag = sag,
        tiles = tiles,
        lastU = (length - (tiles - 1) * REPEAT) / REPEAT,
        length = length,
        px = px, py = py, pz = pz,
        wx = wx, wy = wy, wz = wz,
        bow = bow,
        ts = ts,
        sx = sx, sy = sy,
        cx = a.x + dx * 0.5, cy = a.y + dy * 0.5, cz = a.z + dz * 0.5 - sag,
        radius = length * 0.5 + 0.5,
        phase = math.random() * 6.2832,
    }
end

function m.TapeDistance(shape, x, y, z)
    local dx <const>, dy <const>, dz <const> = shape.dx, shape.dy, shape.dz
    local px <const>, py <const>, pz <const> = x - shape.ax, y - shape.ay, z - shape.az
    local t <const> = max(0.0, min(1.0, (px * dx + py * dy + pz * dz) / max(dx * dx + dy * dy + dz * dz, 1e-6)))
    local ox <const>, oy <const>, oz <const> = px - dx * t, py - dy * t, pz - dz * t

    return sqrt(ox * ox + oy * oy + oz * oz)
end

local function brightness()
    local hour <const> = GetClockHours() + GetClockMinutes() / 60
    local daylight <const> = max(0.0, min(1.0, min(hour - 5.0, 21.0 - hour) / 3.0))
    local night <const> = CFG.Render.NightBrightness

    return night + (1.0 - night) * daylight
end

local function quad(ax, ay, az, awx, awy, awz, bx, by, bz, bwx, bwy, bwz, u0, u1, txn, r, g, b, a, camX, camY, camZ)
    local tax <const>, tay <const>, taz <const> = ax + awx, ay + awy, az + awz
    local bax <const>, bay <const>, baz <const> = ax - awx, ay - awy, az - awz
    local tbx <const>, tby <const>, tbz <const> = bx + bwx, by + bwy, bz + bwz
    local bbx <const>, bby <const>, bbz <const> = bx - bwx, by - bwy, bz - bwz

    local tx <const>, ty <const>, tz <const> = bx - ax, by - ay, bz - az
    local ux <const>, uy <const>, uz <const> = awx + bwx, awy + bwy, awz + bwz
    local nx <const> = ty * uz - tz * uy
    local ny <const> = tz * ux - tx * uz
    local nz <const> = tx * uy - ty * ux

    if nx * (camX - ax) + ny * (camY - ay) + nz * (camZ - az) >= 0.0 then
        DrawTexturedPoly(tax, tay, taz, bax, bay, baz, bbx, bby, bbz, r, g, b, a, TXD, txn, u0, 0.0, 0.0, u0, 1.0, 0.0, u1, 1.0, 0.0)
        DrawTexturedPoly(tax, tay, taz, bbx, bby, bbz, tbx, tby, tbz, r, g, b, a, TXD, txn, u0, 0.0, 0.0, u1, 1.0, 0.0, u1, 0.0, 0.0)
    else
        local v0 <const>, v1 <const> = 1.0 - u0, 1.0 - u1

        DrawTexturedPoly(tax, tay, taz, bbx, bby, bbz, bax, bay, baz, r, g, b, a, TXD, txn, v0, 0.0, 0.0, v1, 1.0, 0.0, v0, 1.0, 0.0)
        DrawTexturedPoly(tax, tay, taz, tbx, tby, tbz, bbx, bby, bbz, r, g, b, a, TXD, txn, v0, 0.0, 0.0, v1, 0.0, 0.0, v1, 1.0, 0.0)
    end
end

local function drawShape(shape, txn, r, g, b, a, time, sway, camX, camY, camZ)
    local tiles <const> = shape.tiles
    local px <const>, py <const>, pz <const> = shape.px, shape.py, shape.pz
    local wx <const>, wy <const>, wz <const> = shape.wx, shape.wy, shape.wz
    local bow <const> = shape.bow
    local sx <const>, sy <const> = shape.sx, shape.sy
    local phase <const> = shape.phase

    local lean <const> = 0.7 * sin(time * 1.1 + phase)
    local pressed <const> = shape.ox

    for i = 1, tiles + 1 do
        local push <const> = pressed and pressed[i]
        local offset <const> = push or sway * bow[i] * (lean + 0.3 * sin(time * 3.0 - i * 0.9 + phase))
        qx[i], qy[i] = px[i] + sx * offset, py[i] + sy * offset
    end

    for k = 1, tiles do
        local j <const> = k + 1

        quad(qx[k], qy[k], pz[k], wx[k], wy[k], wz[k], qx[j], qy[j], pz[j], wx[j], wy[j], wz[j],
            0.0, k == tiles and shape.lastU or 1.0, txn, r, g, b, a, camX, camY, camZ)
    end
end

local cwx, cwy, cwz = {}, {}, {}

local function chainWidths(c)
    local n <const> = c.n
    local x <const>, y <const>, z <const>, ground <const> = c.x, c.y, c.z, c.ground
    local wx, wy, wz = 0.0, 0.0, 1.0

    for i = 1, n do
        local a <const>, b <const> = i > 1 and i - 1 or 1, i < n and i + 1 or n
        local tx, ty, tz = x[b] - x[a], y[b] - y[a], z[b] - z[a]
        local tl = sqrt(tx * tx + ty * ty + tz * tz)

        if tl < 1e-6 then
            tx, ty, tz, tl = c.hx, c.hy, 0.0, 1.0
        end

        tx, ty, tz = tx / tl, ty / tl, tz / tl

        local d <const> = wx * tx + wy * ty + wz * tz
        local ux, uy, uz = wx - tx * d, wy - ty * d, wz - tz * d
        local ul = sqrt(ux * ux + uy * uy + uz * uz)

        if ul < STEEP then
            local e <const> = c.hx * tx + c.hy * ty
            ux, uy, uz = c.hx - tx * e, c.hy - ty * e, -tz * e
            ul = sqrt(ux * ux + uy * uy + uz * uz)

            if ul < 1e-6 then
                ux, uy, uz, ul = -ty, tx, 0.0, max(sqrt(tx * tx + ty * ty), 1e-6)
            end
        end

        ux, uy, uz = ux / ul, uy / ul, uz / ul

        local lie <const> = i > 1 and min(1.0, max(0.0, 1.0 - (z[i] - ground[i] - 0.006) / LIE_HEIGHT)) or 0.0

        if lie > 0.0 then
            local fx, fy = -ty, tx
            local fl <const> = sqrt(fx * fx + fy * fy)

            if fl > 1e-4 then
                fx, fy = fx / fl, fy / fl

                if fx * ux + fy * uy < 0.0 then
                    fx, fy = -fx, -fy
                end

                ux, uy, uz = ux + (fx - ux) * lie, uy + (fy - uy) * lie, uz * (1.0 - lie)
                ul = sqrt(ux * ux + uy * uy + uz * uz)
                ux, uy, uz = ux / ul, uy / ul, uz / ul
            end
        end

        wx, wy, wz = ux, uy, uz
        cwx[i], cwy[i], cwz[i] = ux * HALF_WIDTH, uy * HALF_WIDTH, uz * HALF_WIDTH
    end
end

local function drawChain(c, txn, r, g, b, a, camX, camY, camZ)
    chainWidths(c)

    local x <const>, y <const>, z <const>, s <const> = c.x, c.y, c.z, c.s

    for i = 1, c.n - 1 do
        local j = i + 1
        local i0 = i

        if s[j] < s[i] then
            i0, j = j, i
        end

        local s0, s1 = s[i0], s[j]
        local ax, ay, az, awx, awy, awz = x[i0], y[i0], z[i0], cwx[i0], cwy[i0], cwz[i0]
        local tile = floor(s0 / REPEAT)

        while true do
            local seam <const> = (tile + 1) * REPEAT
            local last <const> = seam >= s1 - 1e-6
            local bx, by, bz, bwx, bwy, bwz, sb

            if last then
                bx, by, bz, bwx, bwy, bwz, sb = x[j], y[j], z[j], cwx[j], cwy[j], cwz[j], s1
            else
                local u <const> = (seam - s0) / (s1 - s0)

                bx, by, bz = ax + (x[j] - ax) * u, ay + (y[j] - ay) * u, az + (z[j] - az) * u
                bwx, bwy, bwz = awx + (cwx[j] - awx) * u, awy + (cwy[j] - awy) * u, awz + (cwz[j] - awz) * u
                sb = seam
            end

            quad(ax, ay, az, awx, awy, awz, bx, by, bz, bwx, bwy, bwz, s0 / REPEAT - tile, sb / REPEAT - tile, txn, r, g, b, a, camX, camY, camZ)

            if last then
                break
            end

            ax, ay, az, awx, awy, awz, s0 = bx, by, bz, bwx, bwy, bwz, sb
            tile = tile + 1
        end
    end
end

local function tinted(tint, light)
    if not tint then
        return light, light, light
    end

    return floor(tint[1] * light / 255), floor(tint[2] * light / 255), floor(tint[3] * light / 255)
end

local function drawPreview(preview, light, time, sway, camX, camY, camZ)
    local r <const>, g <const>, b <const> = tinted(preview.invalid and INVALID_TINT, light)

    drawShape(preview, nearTextures[preview.style], r, g, b, preview.alpha or 200, time, sway, camX, camY, camZ)
end

local function startDrawing()
    if drawing then
        return
    end

    drawing = true

    m:Thread(function()
        local farDistance <const> = CFG.Render.FarDistance

        while drawnShapes[1] or previewShape do
            local cam <const> = GetFinalRenderedCamCoord()
            local camX <const>, camY <const>, camZ <const> = cam.x, cam.y, cam.z
            local time <const> = GetGameTimer() / 1000
            local sway <const> = min(max(GetWindSpeed(), MIN_WIND), MAX_WIND) * CFG.Render.WindSway
            local light <const> = math.floor(brightness() * 255)
            local left = CFG.Render.MaxTriangles

            local preview = previewShape
            local count = 0
            local myPed <const> = PlayerPedId()
            local frameTime <const> = GetFrameTime()

            for i = 1, #drawnShapes do
                local shape <const> = drawnShapes[i]

                if shape.chain then
                    if shape.awake and not shape.removed then
                        m.StepChain(shape, frameTime)
                    end
                elseif not shape.removed and (shape.peds or shape.vehicles) then
                    m.PressTape(shape, myPed)
                elseif shape.ox then
                    shape.ox = nil
                end
            end

            if preview then
                left = left - preview.tiles * 2
            end

            for i = 1, #drawnShapes do
                local shape <const> = drawnShapes[i]
                local cost <const> = shape.tiles * 2

                if not shape.removed and cost <= left and IsSphereVisible(shape.cx, shape.cy, shape.cz, shape.radius) then
                    shape.distance = m.TapeDistance(shape, camX, camY, camZ)
                    left = left - cost

                    local j = count

                    while j > 0 and ordered[j].distance < shape.distance do
                        ordered[j + 1] = ordered[j]
                        j = j - 1
                    end

                    ordered[j + 1] = shape
                    count = count + 1
                end
            end

            local previewDistance <const> = preview and m.TapeDistance(preview, camX, camY, camZ)

            for i = 1, count do
                local shape <const> = ordered[i]
                ordered[i] = nil

                if preview and previewDistance >= shape.distance then
                    drawPreview(preview, light, time, sway, camX, camY, camZ)
                    preview = nil
                end

                local far <const> = shape.distance > farDistance
                local txn <const> = far and farTextures[shape.style] or nearTextures[shape.style]
                local r <const>, g <const>, b <const> = tinted(shape.selected and SELECTED_TINT, light)

                if shape.chain then
                    drawChain(shape, txn, r, g, b, 255, camX, camY, camZ)
                else
                    drawShape(shape, txn, r, g, b, 255, time, sway, camX, camY, camZ)
                end
            end

            if preview then
                drawPreview(preview, light, time, sway, camX, camY, camZ)
            end

            Wait(0)
        end

        drawing = false
    end)
end

function m.SetDrawnTapes(shapes)
    drawnShapes = shapes

    if shapes[1] then
        startDrawing()
    end
end

function m.SetPreviewTape(shape)
    previewShape = shape

    if shape then
        startDrawing()
    end
end

m:OnStart(function()
    local txd <const> = CreateRuntimeTxd(TXD)
    local path <const> = m:GetPath()

    for i = 1, #CFG.Styles do
        local id <const> = CFG.Styles[i].id

        nearTextures[i] = id
        farTextures[i] = id .. '_far'

        CreateRuntimeTextureFromImage(txd, nearTextures[i], ('%s/assets/%s.png'):format(path, id))
        CreateRuntimeTextureFromImage(txd, farTextures[i], ('%s/assets/%s_far.png'):format(path, id))
    end
end)
