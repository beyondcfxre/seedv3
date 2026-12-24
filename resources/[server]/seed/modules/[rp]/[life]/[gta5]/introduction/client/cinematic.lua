--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER(eServerType.HURRICANE) then
    return
end

local m = iAm('introduction')

local ui = Modules.Get('ui')

local LOAD_SCENE_TIMEOUT_MS <const> = 8000

local ISLAND_SWITCH_TIMEOUT_MS <const> = 1000
local LOAD_VIEW_FAR <const> = 600.0
local SETTLED_MS <const> = 500
local SETTLE_TIMEOUT_MS <const> = 1000

local Cinematic = {}
Cinematic.__index = Cinematic

function m.NewCinematic()
    return setmetatable({ cams = {}, entities = {}, cam = nil, lineId = 0, cleanups = {}, over = false }, Cinematic)
end

function Cinematic:Track(entity)
    self.entities[#self.entities + 1] = entity
    return entity
end

function Cinematic:OnCleanup(cleanup)
    self.cleanups[#self.cleanups + 1] = cleanup
end

function Cinematic:Shot(shot)
    local cam = GAME.CreateCam('DEFAULT_SCRIPTED_CAMERA', false)

    if shot.attachTo then
        local offset = shot.offset or vec3(0.0, 0.0, 0.0)
        AttachCamToEntity(cam, shot.attachTo, offset.x, offset.y, offset.z, true)
    else
        SetCamCoord(cam, shot.coords.x, shot.coords.y, shot.coords.z)
    end

    if shot.lookAtEntity then
        local lookOffset = shot.lookOffset or vec3(0.0, 0.0, 0.0)
        PointCamAtEntity(cam, shot.lookAtEntity, lookOffset.x, lookOffset.y, lookOffset.z, true)
    elseif shot.lookAt then
        PointCamAtCoord(cam, shot.lookAt.x, shot.lookAt.y, shot.lookAt.z)
    elseif shot.rot then
        SetCamRot(cam, shot.rot.x, shot.rot.y, shot.rot.z, 2)
    end

    SetCamFov(cam, shot.fov or 50.0)

    if shot.shake then
        ShakeCam(cam, 'HAND_SHAKE', shot.shake)
    end

    local previous = self.cam

    if previous and shot.blendMs and shot.blendMs > 0 then
        SetCamActiveWithInterp(cam, previous, shot.blendMs, 1, 1)
    else
        SetCamActive(cam, true)

        if previous then
            SetCamActive(previous, false)
        end

        RenderScriptCams(true, false, 0, true, true)
    end

    self.cams[#self.cams + 1] = cam
    self.cam = cam

    return cam
end

function Cinematic:LoadArea(coords, radius)
    SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)

    NewLoadSceneStartSphere(coords.x, coords.y, coords.z, radius or 150.0, 0)

    local timeout = GetGameTimer() + LOAD_SCENE_TIMEOUT_MS
    while not IsNewLoadSceneLoaded() and GetGameTimer() < timeout do
        Wait(0)
    end

    NewLoadSceneStop()
end

function Cinematic:PreloadArea(coords, radius)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    NewLoadSceneStartSphere(coords.x, coords.y, coords.z, radius or 150.0, 0)
end

function Cinematic:AreaLoaded()
    if not IsNewLoadSceneActive() then
        return true
    end

    if IsNewLoadSceneLoaded() then
        NewLoadSceneStop()
        return true
    end

    return false
end

function m.WaitForIsland(coords, timeoutMs)
    local cayoPerico = Modules.Get('cayo-perico')
    if not cayoPerico then
        return
    end

    local onIsland <const> = cayoPerico.IsCoordsInIsland(coords)
    m.WaitUntil(function() return cayoPerico.IsIslandLoaded() == onIsland end, math.min(timeoutMs or ISLAND_SWITCH_TIMEOUT_MS, ISLAND_SWITCH_TIMEOUT_MS))
end

function m.LoadView(coords, direction, timeoutMs)
    local deadline <const> = GetGameTimer() + timeoutMs

    local function left(ms)
        return math.max(math.min(ms, deadline - GetGameTimer()), 0)
    end

    m.WaitForIsland(coords, left(ISLAND_SWITCH_TIMEOUT_MS))

    SetFocusPosAndVel(coords.x, coords.y, coords.z, 0.0, 0.0, 0.0)

    NewLoadSceneStart(coords.x, coords.y, coords.z, direction.x, direction.y, direction.z, LOAD_VIEW_FAR, 0)
    m.WaitUntil(function() return IsNewLoadSceneLoaded() end, left(timeoutMs))
    NewLoadSceneStop()

    local quietSince = nil

    m.WaitUntil(function()
        if GetNumberOfStreamingRequests() > 0 then
            quietSince = nil
            return false
        end

        quietSince = quietSince or GetGameTimer()
        return GetGameTimer() - quietSince >= SETTLED_MS
    end, left(SETTLE_TIMEOUT_MS))
end

function Cinematic:GroundZ(x, y, fallbackZ)
    local found, groundZ = GetGroundZFor_3dCoord(x, y, fallbackZ + 50.0, false)
    return found and groundZ or fallbackZ
end

function Cinematic:Bars(caption, logo)
    local cinematic = { logo = logo }

    if caption then
        self.lineId = self.lineId + 1
        cinematic.line = { id = self.lineId, text = caption }
    end

    ui.vueUi:SendMessage({ action = 'hud_setCinematic', cinematic = cinematic })
end

function Cinematic:HideBars()
    ui.vueUi:SendMessage({ action = 'hud_setCinematic', cinematic = nil })
end

function Cinematic:FadeOut(durationMs)
    SEED.DoScreenFadeOut(durationMs)

    while not SEED.IsScreenFadedOut() do
        Wait(0)
    end
end

function Cinematic:FadeIn(durationMs)
    SEED.DoScreenFadeIn(durationMs)

    if self.onStart then
        local onStart = self.onStart
        self.onStart = nil
        self.startedAt = GetGameTimer()
        onStart()
    end
end

function Cinematic:WaitUntilElapsed(ms)
    local startedAt = self.startedAt or GetGameTimer()
    local remaining = startedAt + ms - GetGameTimer()

    if remaining > 0 then
        Wait(remaining)
    end
end

function m.DeleteTrain(train)
    if not DoesEntityExist(train) then
        return
    end

    local carriages = { train }
    local isCarriage = { [train] = true }

    for index = 1, 16 do
        local carriage = GetTrainCarriage(train, index)
        if not carriage or carriage == 0 or not DoesEntityExist(carriage) then
            break
        end

        carriages[#carriages + 1] = carriage
        isCarriage[carriage] = true
    end

    for _, ped in ipairs(GetGamePool('CPed')) do
        if not IsPedAPlayer(ped) and (isCarriage[GetEntityAttachedTo(ped)] or isCarriage[GetVehiclePedIsIn(ped, false)]) then
            GAME.DeleteEntity(ped)
        end
    end

    SetEntityAsMissionEntity(train, true, true)
    DeleteMissionTrain(train)

    for i = 1, #carriages do
        local carriage = carriages[i]
        if DoesEntityExist(carriage) then
            SetEntityAsMissionEntity(carriage, true, true)
            DeleteEntity(carriage)
        end
    end
end

function Cinematic:Cleanup()
    self.over = true

    if self.startedAt then
        print(('[introduction] the scene lasted %.1f s from its first fade in'):format((GetGameTimer() - self.startedAt) / 1000.0))
    end
    self:HideBars()

    for i = 1, #self.cleanups do
        pcall(self.cleanups[i])
    end

    table.wipe(self.cleanups)

    RenderScriptCams(false, false, 0, true, true)

    for i = 1, #self.cams do
        GAME.DestroyCam(self.cams[i], true)
    end

    for i = #self.entities, 1, -1 do
        local entity = self.entities[i]

        if DoesEntityExist(entity) then
            if IsEntityAMissionEntity(entity) and GetEntityModel(entity) ~= 0 and IsThisModelATrain(GetEntityModel(entity)) then
                m.DeleteTrain(entity)
            else
                GAME.DeleteEntity(entity)
            end
        end
    end

    table.wipe(self.cams)
    table.wipe(self.entities)
    self.cam = nil

    ClearFocus()
end

function m.HeadingToDirection(heading)
    local rad = math.rad(heading)
    return vec3(-math.sin(rad), math.cos(rad), 0.0)
end

function m.DirectionToHeading(direction)
    return (math.deg(math.atan(-direction.x, direction.y)) + 360.0) % 360.0
end

function m.RightOf(direction)
    return vec3(direction.y, -direction.x, 0.0)
end

function m.FlatDirection(from, to)
    local delta = vec3(to.x - from.x, to.y - from.y, 0.0)
    return delta / #delta
end

function m.WaitUntil(predicate, timeoutMs)
    local timeout = GetGameTimer() + timeoutMs

    while not predicate() do
        if GetGameTimer() >= timeout then
            return false
        end

        Wait(0)
    end

    return true
end

function m.WalkTo(ped, coords, timeoutMs)
    TaskGoStraightToCoord(ped, coords.x, coords.y, coords.z, 1.0, -1, coords.w, 0.0)

    local function taskStatus()
        return GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`)
    end

    m.WaitUntil(function() return taskStatus() ~= 7 end, 500)
    m.WaitUntil(function() return taskStatus() == 7 end, timeoutMs)
end
