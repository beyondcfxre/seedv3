--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.GetLowestGroundZForCoords(coords)
    local zCoords = -500.0
    while true do
        zCoords += 10.0
        RequestCollisionAtCoord(coords.x, coords.y, zCoords)
        Wait(0)
        local foundGround, _zCoords = GetGroundZFor_3dCoord(coords.x, coords.y, zCoords, false)
        if foundGround then
            zCoords = _zCoords
            break
        else
            if zCoords >= 1000.0 then
                zCoords = 0.0
                break
            end
        end
    end

    return zCoords
end

do
    local glm = require("glm")

    local glm_abs = glm.abs
    local glm_deg = glm.deg
    local glm_rad = glm.rad
    local glm_sign = glm.sign
    local glm_approx = glm.approx

    local glm_up = glm.up()
    local glm_right = glm.right()
    local glm_forward = glm.forward()

    function SEED.ScreenPositionToCameraRay(screenX, screenY)
        local coords = GetFinalRenderedCamCoord()
        local rot = glm_rad(GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ))

        local q = glm.quatEulerAngleZYX(rot.z, rot.y, rot.x)
        return coords, glm.rayPicking(
            q * glm_forward,
            q * glm_up,
            glm_rad(GetFinalRenderedCamFov()),
            GetAspectRatio(true),
            0.1,
            10000.0,
            screenX * 2 - 1,
            screenY * 2 - 1
        )
    end

    function SEED.SurfaceNormalToMarkerRotation(normal)
        local quatEps = 1e-2
        local surfaceFlip = quat(180.0, glm_forward)

        local q
        if glm_approx(glm_abs(normal.z), 1.0, quatEps) then
            local camRot = GetFinalRenderedCamRot(rageE.EulerRotOrder.YXZ)
            local counterRotation = (glm_sign(normal.z) * -camRot.z) - 90.0

            q = glm.quatlookRotation(normal, glm_right)
            q = q * quat(counterRotation, glm_up)
        elseif glm_approx(normal.y, 1.0, quatEps) then
            q = glm.quatlookRotation(normal, -glm_up)
            surfaceFlip = quat(180.0, glm_right)
        else
            q = glm.quatlookRotation(normal, glm_up)
        end

        local euler = vec3(glm.extractEulerAngleYXZ(q * surfaceFlip))
        return q, glm_deg(vec3(euler[2], euler[1], euler[3]))
    end
end

function SEED.KeyboardInput(entryTitle, textEntry, inputText, maxLength)
    AddTextEntry(entryTitle, textEntry)
    DisplayOnscreenKeyboard(IS_GTA5 and 1 or 0, entryTitle, '', inputText or '', '', '', '', maxLength or 50)

    while UpdateOnscreenKeyboard() ~= 1 and UpdateOnscreenKeyboard() ~= 2 do
        Wait(0)
    end

    if UpdateOnscreenKeyboard() ~= 2 then
        local result = GetOnscreenKeyboardResult()
        Wait(100)
        return result, false
    end

    Wait(100)
    return '', true
end

function SEED.IsKeyboardInputVisible()
    return UpdateOnscreenKeyboard() == 0 or (not SEED.IsUsingInputBox or SEED.IsUsingInputBox())
end
