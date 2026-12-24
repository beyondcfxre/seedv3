local m <const> = iAm("orbis-event-gta5")

local ORBIS_PROP_GROUP <const> = `orbis_prop`
local DIVE_CAM_END_FOV <const> = 20.0
local DIVE_CAM_MS <const> = 2000

local orbisPropHandle = nil
local diveCamera = nil

function m.StopOrbisDiveCamera()
    if not diveCamera then
        return
    end

    RenderScriptCams(false, false, 0, true, false)
    GAME.DestroyCam(diveCamera.cam, false)
    diveCamera = nil
end

function m.StartOrbisDiveCamera()
    m.StopOrbisDiveCamera()

    if not orbisPropHandle or not DoesEntityExist(orbisPropHandle) then
        return
    end

    local startPos = GetFinalRenderedCamCoord()
    local startRot = GetFinalRenderedCamRot(2)
    local targetPos = GetEntityCoords(orbisPropHandle)

    local playerPed = CPlayer().Ped
    local playerPos = CPlayer().Coords

    local playerForward = GetEntityForwardVector(playerPed)
    local playerRightX = -playerForward.y
    local playerRightY = playerForward.x

    local startOffsetX = startPos.x - targetPos.x
    local startOffsetY = startPos.y - targetPos.y
    local startOffsetZ = startPos.z - targetPos.z

    local startDistance = math.sqrt(startOffsetX * startOffsetX + startOffsetY * startOffsetY + startOffsetZ * startOffsetZ)
    if startDistance < 0.01 then
        return
    end

    local cameraOffsetX = startPos.x - playerPos.x
    local cameraOffsetY = startPos.y - playerPos.y

    local cameraForwardOffset = cameraOffsetX * playerForward.x + cameraOffsetY * playerForward.y
    local side = cameraOffsetX * playerRightX + cameraOffsetY * playerRightY >= 0.0 and 1.0 or -1.0
    local sideOffset = 0.0

    if cameraForwardOffset < 0.0 then
        sideOffset = 0.75
    elseif cameraForwardOffset <= 0.2 then
        sideOffset = 0.45
    end

    local heightOffset = sideOffset > 0.0 and 0.25 or 0.0
    local frontOffset = sideOffset > 0.0 and 0.3 or 0.0

    local endDirectionX = startOffsetX / startDistance + playerRightX * side * sideOffset + playerForward.x * frontOffset
    local endDirectionY = startOffsetY / startDistance + playerRightY * side * sideOffset + playerForward.y * frontOffset
    local endDirectionZ = startOffsetZ / startDistance + heightOffset

    local endDirectionDistance = math.sqrt(endDirectionX * endDirectionX + endDirectionY * endDirectionY + endDirectionZ * endDirectionZ)
    local endDistance = math.max(0.28, startDistance * 0.48)

    local endPos = vec3(
        targetPos.x + endDirectionX / endDirectionDistance * endDistance,
        targetPos.y + endDirectionY / endDirectionDistance * endDistance,
        targetPos.z + endDirectionZ / endDirectionDistance * endDistance
    )

    local startFov = GetFinalRenderedCamFov()
    local cam = GAME.CreateCamWithParams("DEFAULT_SCRIPTED_CAMERA", startPos, startRot, startFov, true, 2)

    PointCamAtCoord(cam, targetPos.x, targetPos.y, targetPos.z)
    RenderScriptCams(true, false, 0, true, false)

    local camera = { cam = cam }
    diveCamera = camera

    CreateThread(function()
        local startedAt = GetGameTimer()

        while diveCamera == camera do
            local progress = math.min((GetGameTimer() - startedAt) / DIVE_CAM_MS, 1.0)
            local easedProgress = progress * progress * (3.0 - 2.0 * progress)
            local currentTarget = GetEntityCoords(orbisPropHandle)

            SetCamCoord(
                cam,
                startPos.x + (endPos.x - startPos.x) * easedProgress,
                startPos.y + (endPos.y - startPos.y) * easedProgress,
                startPos.z + (endPos.z - startPos.z) * easedProgress
            )
            SetCamFov(cam, startFov + (DIVE_CAM_END_FOV - startFov) * easedProgress)
            PointCamAtCoord(cam, currentTarget.x, currentTarget.y, currentTarget.z)

            if progress == 1.0 then
                return
            end

            Wait(0)
        end
    end)
end

SEED.On("netAttachedEntityCreated", function(netAttachedEntity)
    if netAttachedEntity.group ~= ORBIS_PROP_GROUP then
        return
    end

    if netAttachedEntity.toPlayerServerId ~= CPlayer().ServerID then
        return
    end

    orbisPropHandle = netAttachedEntity.handle

    GAME.TrackEntityDeletion(orbisPropHandle, function()
        orbisPropHandle = nil
    end)
end)
