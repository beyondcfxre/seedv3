local m <const> = iAm("orbis-event-gta5")
local CFG <const> = m:CFG()

local SCALEFORM_NAME <const> = "generic_texture_renderer"
local DUI_TEXTURE_DICT <const> = "orbis_event_tv"
local DUI_TEXTURE_NAME <const> = "screen"
local DUI_WIDTH <const> = 1280
local DUI_HEIGHT <const> = 720
local SEARCH_RADIUS <const> = 20.0

local dui = nil
local renderTargetId = nil
local isTvVideoVisible = false
local creepyLightId = 0
local creepyLight = nil
local videoPlayRequestId = 0

local function getNearbyTv()
    local pos = CPlayer().Coords
    local tv = GetClosestObjectOfType(pos.x, pos.y, pos.z, SEARCH_RADIUS, CFG.room.tvModel, false, false, false)

    return DoesEntityExist(tv) and tv or nil
end

local function startCreepyLight()
    creepyLightId = creepyLightId + 1
    local currentLightId = creepyLightId
    local pos = CPlayer().Coords
    local light = GetClosestObjectOfType(pos.x, pos.y, pos.z, SEARCH_RADIUS, CFG.room.lightModel, false, false, false)

    if not DoesEntityExist(light) then
        return
    end

    creepyLight = light
    SetEntityLights(light, false)

    CreateThread(function()
        while currentLightId == creepyLightId and DoesEntityExist(light) do
            Wait(math.random(2000, 5000))

            if currentLightId ~= creepyLightId then
                break
            end

            local flashCount = math.random(100) <= 50 and math.random(2, 5) or 1
            for flashIndex = 1, flashCount do
                SetEntityLights(light, true)
                Wait(math.random(30, 110))
                SetEntityLights(light, false)

                if flashIndex < flashCount then
                    Wait(math.random(55, 180))
                end
            end
        end
    end)
end

local function stopCreepyLight()
    creepyLightId = creepyLightId + 1

    if creepyLight and DoesEntityExist(creepyLight) then
        SetEntityLights(creepyLight, false)
    end

    creepyLight = nil
end

local function createRenderTarget(model)
    if not IsNamedRendertargetRegistered(CFG.room.renderTarget) then
        RegisterNamedRendertarget(CFG.room.renderTarget, false)
    end

    if not IsNamedRendertargetLinked(model) then
        LinkNamedRendertarget(model)
    end

    renderTargetId = GetNamedRendertargetRenderId(CFG.room.renderTarget)
end

local function renderTv()
    while renderTargetId do
        SetTextRenderId(renderTargetId)
        SetScriptGfxDrawOrder(4)
        SetScriptGfxDrawBehindPausemenu(true)
        if isTvVideoVisible then
            DrawSprite(DUI_TEXTURE_DICT, DUI_TEXTURE_NAME, 0.5, 0.5, 1.0, 1.0, 0.0, 255, 255, 255, 255)
        else
            DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
        end
        SetTextRenderId(GetDefaultScriptRendertargetRenderId())
        SetScriptGfxDrawBehindPausemenu(false)

        Wait(isTvVideoVisible and 0 or 100)
    end
end

local function clearTvRenderTarget(targetId)
    if not targetId then
        return
    end

    SetTextRenderId(targetId)
    SetScriptGfxDrawOrder(4)
    DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
    SetTextRenderId(GetDefaultScriptRendertargetRenderId())
end

local function stopTvRender(releaseTarget)
    isTvVideoVisible = false
    clearTvRenderTarget(renderTargetId)

    if releaseTarget then
        renderTargetId = nil

        if IsNamedRendertargetRegistered(CFG.room.renderTarget) then
            ReleaseNamedRendertarget(CFG.room.renderTarget)
        end
    end

end

local function destroyDui()
    if dui then
        DestroyDui(dui)
        dui = nil
    end
end

local function startTvRender(model)
    if not renderTargetId then
        createRenderTarget(model)
        clearTvRenderTarget(renderTargetId)

        CreateThread(renderTv)
    end

    if not dui then
        dui = CreateDui(("%s/ui/tv/index.html"):format(m:GetCfxNuiPath()), DUI_WIDTH, DUI_HEIGHT)
        while not IsDuiAvailable(dui) do
            Wait(0)
        end

        local textureDict = CreateRuntimeTxd(DUI_TEXTURE_DICT)
        CreateRuntimeTextureFromDuiHandle(textureDict, DUI_TEXTURE_NAME, GetDuiHandle(dui))
    end

    local scaleform = RequestScaleformMovie(SCALEFORM_NAME)
    while not HasScaleformMovieLoaded(scaleform) do
        Wait(0)
    end

    BeginScaleformMovieMethod(scaleform, "SET_TEXTURE")
    ScaleformMovieMethodAddParamTextureNameString(DUI_TEXTURE_DICT)
    ScaleformMovieMethodAddParamTextureNameString(DUI_TEXTURE_NAME)
    ScaleformMovieMethodAddParamInt(0)
    ScaleformMovieMethodAddParamInt(0)
    ScaleformMovieMethodAddParamInt(DUI_WIDTH)
    ScaleformMovieMethodAddParamInt(DUI_HEIGHT)
    EndScaleformMovieMethod()

    isTvVideoVisible = true
end

function m.PrepareEasterEggTv()
    startCreepyLight()

    local tv = getNearbyTv()
    if not tv then
        return
    end

    startTvRender(GetEntityModel(tv))
end

function m.PlayEasterEggTvVideo()
    if not dui or not IsDuiAvailable(dui) then
        return
    end

    videoPlayRequestId = videoPlayRequestId + 1
    local requestId = videoPlayRequestId
    local currentDui = dui

    CreateThread(function()
        for _ = 1, 6 do
            if requestId ~= videoPlayRequestId or dui ~= currentDui or not IsDuiAvailable(currentDui) then
                return
            end

            SendDuiMessage(currentDui, json.encode({ action = "play", requestId = requestId }))
            Wait(500)
        end
    end)
end

function m.StopEasterEggTv()
    videoPlayRequestId = videoPlayRequestId + 1

    if dui and IsDuiAvailable(dui) then
        SendDuiMessage(dui, json.encode({ action = "stop" }))
    end

    stopTvRender(false)
    stopCreepyLight()
end

m:OnStop(function()
    m.StopEasterEggTv()
    stopTvRender(true)
    destroyDui()
end)
