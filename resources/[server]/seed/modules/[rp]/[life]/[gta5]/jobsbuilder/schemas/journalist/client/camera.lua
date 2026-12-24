--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('journalist')
local CFG = s:Get('cfg')

local isBusy = false

local ui = Modules.Get('ui')

local target = Modules.Get('target')

local worldEditorMod = Modules.Get('world-editor')

local rageMenu = Modules.Get('rage-menu')

local BUTTONS <const> = {{188, i18nU('heading')}, {187, ""}, {190, ""}, {189, ""}, {14, i18n('zoom_out')}, {15, i18n('zoom_in')}, {323, i18n('hide_or_show')}, {194, i18nU('quit')}}

local camTarget = nil

local function defaultCamConfig()
    return { fov = CFG.MinCamFov }
end

local camBinds <const> = {}
m.journalistIsControllingCam = false

local registeredCamBinds = false

local function playCameraInteractionAnim(cb)
    isBusy = true
    TaskStartScenarioInPlace(CPlayer().Ped, "CODE_HUMAN_MEDIC_TEND_TO_DEAD", -1, true)

    SetTimeout(3000, function()
        ClearPedTasksImmediately(CPlayer().Ped)
        cb()
    end)
end

local function isCameraAvailable(entity)
    if not s:IsActive() then
        return false
    end

    return Entity(entity).state.journalistCam ~= nil
end

local function journalistDeleteCam(entityId)
    local entity <const> = entityId
    if isBusy then
        return
    end

    playCameraInteractionAnim(function()
        m:TriggerServerCallback("journalist:deleteCamera", function(err)
            if err then
                GAME.Notification(i18n('cannot_delete_camera'))
            end

            isBusy = false
        end, NetworkGetNetworkIdFromEntity(entity))
    end)
end

function m.JournalistDeployCam(job)
    if isBusy then
        return
    end

    m.journalistMenu:Show(false)

    playCameraInteractionAnim(function()
        m:TriggerServerCallback("journalist:deployCamera", function(err)
            if err then
                GAME.Notification(i18n('cameras_limit_reached', CFG.MaxCamsPerJob))
            end

            isBusy = false
        end, job.id)
    end)
end

local function journalistBindCamKey(entity)
    local entityNetId <const> = NetworkGetNetworkIdFromEntity(entity)

    local inputBox = SEED.Classes.InputBox(i18n('bind_key'), { maxCharacters = 1, type = 'number' })
    inputBox:on('confirmed', function(result)
        if not result or result <= 0 or result > 9 then
            GAME.Notification(i18n('invalid_bind_key'))
            return
        end

        for _entityNetId, bind in pairs(camBinds) do
            if bind == result then
                camBinds[_entityNetId] = nil
            end
        end

        camBinds[entityNetId] = result
        GAME.Notification(i18n('successful_bind'))
        inputBox:Close()
    end)
end

local currentCam = nil
local camsConfig = {}
local camZoomSoundPlaying = false

local currentCamObjectNetId = nil
local lastCamObjectNetId = nil

local function playCamSoundEffect()
    if camZoomSoundPlaying then
        return
    end

    local soundId = GetSoundId()
    PlaySoundFrontend(soundId, "Zoom", "MP_CCTV_SOUNDSET")
    camZoomSoundPlaying = true

    SetTimeout(200, function()
        StopSound(soundId)
        camZoomSoundPlaying = false
    end)
end

local function setupButtons()
    local instructionalButtonsMgr <const> = rageMenu.InstructionalButton.New()

    for i = #BUTTONS, 1, -1 do
        local button <const> = BUTTONS[i]
        instructionalButtonsMgr:Add(button[2], button[1])
    end

    instructionalButtonsMgr:Refresh()
    instructionalButtonsMgr:Visible(true)

    return instructionalButtonsMgr
end

local function stopCam()
    GAME.DestroyCam(currentCam)
    currentCam = nil

    RenderScriptCams(false, false, 0, false, true, true)

    m.journalistIsControllingCam = false

    DisplayRadar(true)
    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, true)
end

local function createCamThread()
    local camIBMgr = setupButtons()

    ui.ChangeHudComponentVisibility(ui.HudComponent.STATUSES, false)
    DisplayRadar(false)

    m:Thread(function()
        while currentCam do
            local currentCamConfig = camsConfig[currentCamObjectNetId]

            DisableControlAction(0, 27 , true)

            if IsControlJustPressed(0, 194) then
                stopCam()
                goto buttonPressed
            end

            if IsControlPressed(0, 15) then
                playCamSoundEffect()

                local newFov = currentCamConfig.fov - 1.5
                if newFov < 1.0 then
                    goto buttonPressed
                end

                SetCamFov(currentCam, newFov)
                currentCamConfig.fov = newFov
                goto buttonPressed
            end

            if IsControlPressed(0, 14) then
                playCamSoundEffect()

                local newFov = currentCamConfig.fov + 1.5
                if newFov > 30.0 then
                    goto buttonPressed
                end

                SetCamFov(currentCam, newFov)
                currentCamConfig.fov = newFov
                goto buttonPressed
            end

            if IsControlJustPressed(0, 323) then
                camIBMgr:Visible(not camIBMgr.display)
                goto buttonPressed
            end

            if IsControlPressed(0, 188) then
                currentCamConfig.target = currentCamConfig.target + vec3(0, 0, 0.002)
                PointCamAtCoord(currentCam, currentCamConfig.target.x, currentCamConfig.target.y, currentCamConfig.target.z)
            end

            if IsControlPressed(0, 187) then
                currentCamConfig.target = currentCamConfig.target - vec3(0, 0, 0.002)
                PointCamAtCoord(currentCam, currentCamConfig.target.x, currentCamConfig.target.y, currentCamConfig.target.z)
            end

            if IsControlPressed(0, 190) then
                currentCamConfig.target = currentCamConfig.target - vec3(0.002, 0.002, 0)
                PointCamAtCoord(currentCam, currentCamConfig.target.x, currentCamConfig.target.y, currentCamConfig.target.z)
            end

            if IsControlPressed(0, 189) then
                currentCamConfig.target = currentCamConfig.target + vec3(0.002, 0.002, 0)
                PointCamAtCoord(currentCam, currentCamConfig.target.x, currentCamConfig.target.y, currentCamConfig.target.z)
            end

            ::buttonPressed::

            camIBMgr:Draw()

            Wait(0)
        end
    end)
end

local function setCam(entity)
    if #(GetEntityCoords(entity) - CPlayer().Coords) > 30.0 then
        GAME.Notification(i18n('too_far_from_camera'))
        return false
    end

    currentCamObjectNetId = NetworkGetNetworkIdFromEntity(entity)
    lastCamObjectNetId = currentCamObjectNetId

    local currentCamConfig = camsConfig[currentCamObjectNetId]
    if not currentCamConfig then
        currentCamConfig = defaultCamConfig()
        camsConfig[currentCamObjectNetId] = currentCamConfig
    end

    if currentCam then
        GAME.DestroyCam(currentCam)
    end

    local targetCoords <const> = currentCamConfig.target or (GetEntityCoords(entity) + (-GetEntityForwardVector(entity))) + vec3(0, 0, 0.95)
    currentCam = GAME.CreateCam("DEFAULT_SCRIPTED_CAMERA")
    SetCamActive(currentCam, true)
    local camCoords = GetEntityCoords(entity) + vec3(0, 0, 1.0)
    SetCamCoord(currentCam, camCoords.x, camCoords.y, camCoords.z)
    SetCamFov(currentCam, currentCamConfig.fov)
    PointCamAtCoord(currentCam, targetCoords.x, targetCoords.y, targetCoords.z)
    currentCamConfig.target = targetCoords
    RenderScriptCams(true, false, 0, false, true, true)

    return true
end

local function journalistUsedBindOnCam(entity)
    local firstInit = currentCam == nil
    if not setCam(entity) then
        return
    end

    if firstInit then
        createCamThread()
    end
end

function m.EnterInCamMode(job)
    m.journalistMenu:Show(false)

    local camEntity = -1

    if lastCamObjectNetId then
        if NetworkDoesEntityExistWithNetworkId(lastCamObjectNetId) then
            camEntity = NetworkGetEntityFromNetworkId(lastCamObjectNetId)
        end
    end

    if camEntity == -1 then
        local camModel = CFG.CamObjectModel
        camModel = type(camModel) == 'string' and GetHashKey(camModel) or camModel
        local coords = CPlayer().Coords
        local closest = GetClosestObjectOfType(coords.x, coords.y, coords.z, 250.0, camModel, false, false, false)

        if closest ~= 0 then
            if Entity(closest).state.journalistCam == job.id then
                camEntity = closest
            else
                local bestDist = math.huge
                local handle, obj = FindFirstObject()
                if handle ~= -1 then
                    local ok = true
                    repeat
                        if obj ~= 0 and obj ~= closest and GetEntityModel(obj) == camModel and Entity(obj).state.journalistCam == job.id then
                            local dist = #(coords - GetEntityCoords(obj))
                            if dist < bestDist then
                                bestDist = dist
                                camEntity = obj
                            end
                        end
                        ok, obj = FindNextObject(handle)
                    until not ok
                    EndFindObject(handle)
                end
            end
        end
    end

    if camEntity == -1 then
        GAME.Notification(i18n('no_close_camera'))
        return
    end

    m.journalistIsControllingCam = true
    GAME.Notification(i18n('now_controlling_cameras'))
    journalistUsedBindOnCam(camEntity)
end

s:on('activatedJob', function(job)
    if registeredCamBinds then
        return
    end

    registeredCamBinds = true

    local BINDS_KEYS = {
        { 'keyboard', 'NUMPAD1' },
        { 'keyboard', 'NUMPAD2' },
        { 'keyboard', 'NUMPAD3' },
        { 'keyboard', 'NUMPAD4' },
        { 'keyboard', 'NUMPAD5' },
        { 'keyboard', 'NUMPAD6' },
        { 'keyboard', 'NUMPAD7' },
        { 'keyboard', 'NUMPAD8' },
        { 'keyboard', 'NUMPAD9' }
    }

    for i = 1, #BINDS_KEYS do
        local bind = BINDS_KEYS[i]
        local id = ('shortcut_cam_%i'):format(i)

        GAME.RegisterControl(id, i18n('camera_shortcut', i), bind):on('pressed', function()
            if not s:IsActive() then
                return
            end

            if not m.journalistIsControllingCam then
                return
            end

            local associatedEntityNetId = nil
            for entityNetId, bindIdx in pairs(camBinds) do
                if bindIdx == i then
                    associatedEntityNetId = entityNetId
                    break
                end
            end

            if not associatedEntityNetId then
                return
            end

            if not NetworkDoesEntityExistWithNetworkId(associatedEntityNetId) then
                return
            end

            local entity = NetworkGetEntityFromNetworkId(associatedEntityNetId)
            journalistUsedBindOnCam(entity)
        end)
    end
end)

local function refreshCamTargets()
    if camTarget then
        camTarget:Destroy()
        camTarget = nil
    end

    if not CFG.CamObjectModel then
        return
    end

    camTarget = target.Model(CFG.CamObjectModel, { distance = 10.0 })

    local deleteCam = camTarget:AddOption(i18n('delete_camera'), 'trash')

    deleteCam:on('select', function(ctx)
        journalistDeleteCam(ctx.entity)
    end)

    deleteCam:ShowWhen(function(ctx)
        return isCameraAvailable(ctx.entity)
    end)

    local bindCam = camTarget:AddOption(i18n('bind_cam_key'), 'video')

    bindCam:on('select', function(ctx)
        journalistBindCamKey(ctx.entity)
    end)

    bindCam:ShowWhen(function(ctx)
        return isCameraAvailable(ctx.entity)
    end)
end

m:OnStart(refreshCamTargets)

s:on('settingsInit', refreshCamTargets)

s:on('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'CamObjectModel') then
        refreshCamTargets()
    end
end)

if DEV then
    RegisterCommand("deployCam", function()
        m.JournalistDeployCam()
    end, false)

    RegisterCommand("enterInCamMode", function()
        m.EnterInCamMode()
    end, false)
end