--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local m = iAm('target')

local PREVIEW_MODEL <const> = `prop_mp_cone_04`
local VALIDATE_CONTROL <const> = 191
local CANCEL_CONTROL <const> = 194

local measuring = false

local function normalizeMat(mat)
    mat[3] = glm.normalize(mat[3])
    mat[1] = glm.normalize(glm.cross(mat[2], mat[3]))
    mat[2] = glm.cross(mat[3], mat[1])
end

local function asinSafe(sine)
    if sine <= -1.0 then
        return -0.5 * glm.pi
    end

    if sine >= 1.0 then
        return 0.5 * glm.pi
    end

    return glm.asin(sine)
end

local function isNearZero(number, tolerance)
    return glm.abs(number) < tolerance
end

local function toEulersYXZ(mat)
    local SMALL_FLOAT <const> = 1e-6

    normalizeMat(mat)

    if ((isNearZero(mat[2].x, SMALL_FLOAT) and isNearZero(mat[2].y, SMALL_FLOAT)) or
            (isNearZero(mat[1].z, SMALL_FLOAT) and isNearZero(mat[3].z, SMALL_FLOAT)) or
            (glm.abs(mat[2].z) > (1.0 - SMALL_FLOAT))) then
        return vec3(asinSafe(mat[2].z), glm.atan2(mat[3].x, mat[1].x), 0)
    end

    return vec3(
        asinSafe(mat[2].z),
        glm.atan2(-mat[1].z, mat[3].z),
        glm.atan2(-mat[2].x, mat[2].y)
    )
end

local function mat34toMat44(ma)
    return mat4x4(vec4(ma[1].xyz, 0), vec4(ma[2].xyz, 0), vec4(ma[3].xyz, 0), vec4(ma[4].xyz, 1))
end

local function getEntityWorldMatrix(entity)
    local forward, right, up, at = GetEntityMatrix(entity)

    return mat4x3(right.xyz, forward.xyz, up.xyz, at.xyz)
end

local function getRelativeTransform(parent, entity)
    local parentInverse = glm.inverse(mat34toMat44(getEntityWorldMatrix(parent)))
    local relative = mat4x3(parentInverse * mat34toMat44(getEntityWorldMatrix(entity)))

    return relative[4], glm.degrees(toEulersYXZ(mat3x3(relative[1], relative[2], relative[3])))
end

local function measure(entity)
    if measuring or not DoesEntityExist(entity) then
        return
    end

    measuring = true

    local rageMenu <const> = Modules.Get('rage-menu')
    local pauseMenu <const> = Modules.Get('pausemenu')
    local model <const> = GetEntityModel(entity)

    local preview <const> = GAME.SpawnObject(PREVIEW_MODEL, GetOffsetFromEntityInWorldCoords(entity, 0.0, 0.0, 1.0), false, false, true, true)

    SetEntityHeading(preview, GetEntityHeading(entity))
    FreezeEntityPosition(preview, true)
    SetEntityCollision(preview, false, false)

    local stopGizmo <const> = GAME.StartGizmo(preview, function(rt, fw, up, at)
        SetEntityMatrix(preview, fw.x, fw.y, fw.z, rt.x, rt.y, rt.z, up.x, up.y, up.z, at.x, at.y, at.z)
    end)

    local instructional <const> = rageMenu.InstructionalButton.New()
    instructional:Add('Copier la position relative', VALIDATE_CONTROL)
    instructional:Add('Annuler', CANCEL_CONTROL)
    instructional:Refresh()
    instructional:Visible(true)

    m:Thread(function()
        while true do
            Wait(0)

            if not DoesEntityExist(entity) or not DoesEntityExist(preview) then
                break
            end

            pauseMenu.CaptureMenuKeys()
            instructional:Draw()

            if IsControlJustReleased(0, VALIDATE_CONTROL) then
                local offset <const>, rotation <const> = getRelativeTransform(entity, preview)

                local line <const> = ('vec3(%.3f, %.3f, %.3f) -- rotation vec3(%.2f, %.2f, %.2f), heading %.2f, model 0x%X'):format(offset.x, offset.y, offset.z, rotation.x, rotation.y, rotation.z, rotation.z, model)

                SEED.CopyToClipboard(line)
                print(('target: position relative copiée: %s'):format(line))
                GAME.Notification('~g~Position relative copiée.')

                break
            elseif IsControlJustReleased(0, CANCEL_CONTROL) or IsDisabledControlJustReleased(0, rageE.Controls.INPUT_FRONTEND_PAUSE_ALTERNATE) then
                break
            end
        end

        stopGizmo()
        instructional:Destroy()

        if DoesEntityExist(preview) then
            GAME.DeleteEntity(preview)
        end

        measuring = false
    end)
end

local function getModelName(entity)
    local model <const> = GetEntityModel(entity)
    local admin <const> = Modules.Get('admin')
    local name

    if IsEntityAVehicle(entity) then
        name = GetDisplayNameFromVehicleModel(model)
        name = name ~= 'CARNOTFOUND' and name:lower() or nil
    elseif admin and IsEntityAPed(entity) then
        name = admin.GetPedNameFromHash(model)
    elseif admin then
        name = admin.GetObjectNameFromHash(model)
    end

    return name or ('0x%X'):format(model)
end

local function copy(what, text)
    SEED.CopyToClipboard(text)
    print(('target: %s copié: %s'):format(what, text))
    GAME.Notification(('~g~%s copié~s~: %s'):format(what, text))
end

local function addCopyOptions(entityTarget)
    local folder <const> = entityTarget:AddOption('Copier', 'clipboard-copy')

    folder:AddOption('ID de l\'entité', 'hash'):on('select', function(ctx)
        copy('ID', tostring(ctx.entity))
    end)

    folder:AddOption('Nom du modèle', 'box'):on('select', function(ctx)
        copy('Modèle', getModelName(ctx.entity))
    end)

    folder:AddOption('Position', 'map-pin'):on('select', function(ctx)
        local coords <const> = GetEntityCoords(ctx.entity)

        copy('Position', ('vec3(%.3f, %.3f, %.3f)'):format(coords.x, coords.y, coords.z))
    end)

    folder:AddOption('Rotation', 'rotate-3d'):on('select', function(ctx)
        local rotation <const> = GetEntityRotation(ctx.entity, 2)

        copy('Rotation', ('vec3(%.3f, %.3f, %.3f)'):format(rotation.x, rotation.y, rotation.z))
    end)
end

local function addOption(entityTarget)
    entityTarget:AddOption('Récupérer position relative', 'move-3d'):on('select', function(ctx)
        measure(ctx.entity)
    end)

    addCopyOptions(entityTarget)
end

addOption(m.Object({ distance = 10.0 }))
addOption(m.Vehicle({ distance = 10.0 }))
addOption(m.Ped({ distance = 10.0 }))
