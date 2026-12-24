--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local playerStates = {}

function SEED.GetPlayerState(serverId)
    if serverId == -1 then
        return Player(-1).state
    end

    local state = playerStates[serverId]

    if not state then
        state = Player(serverId).state
        playerStates[serverId] = state
    end

    return state
end

local rescanStates = {}

function SEED.ShouldRescanObjects(key, coords, minMove, maxAgeMs)
    local timeNow = GetGameTimer()
    local state = rescanStates[key]

    if state and timeNow - state.at < maxAgeMs and #(coords - state.coords) < minMove then
        return false
    end

    if not state then
        state = {}
        rescanStates[key] = state
    end

    state.coords, state.at = coords, timeNow

    return true
end

function SEED.PlaySoundFile(fileName, soundType, volume)
    local normalizedVolume = SEED.NormalizeVolumeBySoundType(soundType, volume)
    SendNUIMessage({ action = 'play_sound', sound = './sounds/' .. fileName, volume = normalizedVolume })
end

function SEED.OpenUrl(url)
    SendNUIMessage({ action = 'open_url', url = url })
end

local CLIPBOARD_FOCUS_LOAN_TIMEOUT <const> = 1000

local clipboardRequests <const> = {}
local clipboardFocusLoans <const> = {}
local lastClipboardRequestId = 0

local function endClipboardFocusLoan(requestId)
    if not clipboardFocusLoans[requestId] then
        return
    end

    clipboardFocusLoans[requestId] = nil

    if next(clipboardFocusLoans) or SEED.Frames.AppliedFocus then
        return
    end

    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end

local CLIPBOARD_DUI_URL <const> = ('https://cfx-nui-%s/ui/app/js/clipboard_dui.html'):format(GetCurrentResourceName())
local CLIPBOARD_DUI_ATTEMPTS <const> = 20
local CLIPBOARD_DUI_ATTEMPT_INTERVAL <const> = 100

local clipboardDuiCopies <const> = {}
local lastClipboardDuiCopyId = 0

local function copyThroughDui(text)
    lastClipboardDuiCopyId = lastClipboardDuiCopyId + 1

    local copyId <const> = lastClipboardDuiCopyId
    clipboardDuiCopies[copyId] = true

    SEED.Thread(function()
        local dui <const> = CreateDui(CLIPBOARD_DUI_URL, 16, 16)
        local message <const> = json.encode({ id = copyId, text = text, resource = GetCurrentResourceName() })

        for _ = 1, CLIPBOARD_DUI_ATTEMPTS do
            if IsDuiAvailable(dui) then
                SendDuiMessage(dui, message)
                SendDuiMouseMove(dui, 8, 8)
                SendDuiMouseDown(dui, 'left')
                SendDuiMouseUp(dui, 'left')
            end

            Wait(CLIPBOARD_DUI_ATTEMPT_INTERVAL)

            if not clipboardDuiCopies[copyId] then
                break
            end
        end

        if clipboardDuiCopies[copyId] then
            clipboardDuiCopies[copyId] = nil
            IO.Warn('[clipboard] The hidden browser could not copy the text')
        end

        DestroyDui(dui)
    end)
end

RegisterNuiCallback('nui:clipboard_dui:copied', function(data, cb)
    clipboardDuiCopies[data.id] = nil
    cb('ok')
end)

RegisterNuiCallback('nui:copy_to_clipboard:response', function(data, cb)
    local requestId <const> = data.requestId or data.loanId
    local request <const> = requestId and clipboardRequests[requestId] or nil

    if requestId then
        clipboardRequests[requestId] = nil
        endClipboardFocusLoan(requestId)
    end

    if request and data.copied == false then
        copyThroughDui(request.text)
    end

    cb('ok')
end)

function SEED.CopyToClipboard(text)
    if type(text) ~= 'string' or text == '' then
        return
    end

    lastClipboardRequestId = lastClipboardRequestId + 1
    local requestId <const> = lastClipboardRequestId
    clipboardRequests[requestId] = { text = text }

    if next(clipboardFocusLoans) or (not SEED.Frames.AppliedFocus and not IsNuiFocused()) then
        if not next(clipboardFocusLoans) then
            SetNuiFocus(true, false)
            SetNuiFocusKeepInput(true)
        end

        clipboardFocusLoans[requestId] = true
    end

    SetTimeout(CLIPBOARD_FOCUS_LOAN_TIMEOUT, function()
        clipboardRequests[requestId] = nil
        endClipboardFocusLoan(requestId)
    end)

    SendNUIMessage({ action = 'copy_to_clipboard', text = text, requestId = requestId })
end

function SEED.GetGameVolume(soundType)
    return math.min(GetConvarInt(soundType == E.SoundTypes.MUSIC and "profile_musicVolume" or "profile_sfxVolume", 10) / 10, 1.0)
end

function SEED.NormalizeVolumeBySoundType(soundType, volume)
    local soundTypeValue = SEED.Global.SoundsVolumePreferences[soundType]
    if not soundTypeValue then
        IO.Error("Invalid sound type: " .. tostring(soundType))
        return 0
    end

    if MATCH_PROJECT('rp:life') then
        soundTypeValue = SEED.GetGameVolume(soundType)
    end

    return (volume or 1.0) * soundTypeValue
end

function SEED.SetVolumePreference(soundType, volume)
    local soundTypes = E.SoundTypes
    if not Utils.Table.Has(Utils.Table.Values(soundTypes), soundType) then
        return
    end

    SEED.Global.SoundsVolumePreferences[soundType] = volume

    SetResourceKvp('gm_sounds_volume', json.encode(SEED.Global.SoundsVolumePreferences))
end

function SEED.GetLoginSessionTokenKey()
    local instance = GetConvarInt('seed_client_instance', 0)
    if instance > 1 then
        return ('login_session_token_cl%d'):format(instance)
    end

    if GetConvarInt('cl2', 0) ~= 0 then
        return 'login_session_token_cl2'
    end

    return 'login_session_token'
end

local uiRequests <const> = {}
local UiRequestIID = IID.NewFactory()

RegisterNuiCallback('nui:get_local_storage:response', function(data, cb)
    uiRequests[data.requestId](data.value)
    uiRequests[data.requestId] = nil
    cb('ok')
end)

function SEED.GetLocalStorage(key, cb)
    local requestId = UiRequestIID:NextId()
    uiRequests[requestId] = cb
    SendNUIMessage({ action = 'get_local_storage', requestId = requestId, key = key })
end

function SEED.SetLocalStorage(key, value)
    SendNUIMessage({ action = 'set_local_storage', key = key, value = value })
end

RegisterNuiCallback('nui:img_to_base64:response', function(data, cb)
    uiRequests[data.requestId](data.error, data.base64)
    uiRequests[data.requestId] = nil
    cb('ok')
end)

function SEED.ImageToBase64(img, cb, width, height, quality, mime, autoCenter)
    local requestId = UiRequestIID:NextId()
    uiRequests[requestId] = cb
    SendNUIMessage({
        action = 'img_to_base64',
        requestId = requestId,
        img = img,
        width = width,
        height = height,
        quality = quality,
        mime = mime,
        autoCenter = autoCenter
    })
end

function SEED.IsExitWarningActive()
    local message <const> = GetWarningMessageTitleHash()

    return message == `EXIT_SURE_2` or message == `WARNING_EXIT_GAME` or message == `WARNING_EXIT_SESSION_SHUTDOWN`
end

function SEED.GetFrames()
    return SEED.Frames.List
end

function SEED.GetFrame(frameName)
    return SEED.Frames.List[frameName]
end

function SEED.UnfocusAllFrames()
    local applied = SEED.Frames.AppliedFocus
    SEED.Frames.FocusOrder = {}
    SEED.Frames.AppliedFocus = nil
    SEED.Frames.TypingFrame = nil
    if SEED.ClearTemporarilyHiddenFrames then
        SEED.ClearTemporarilyHiddenFrames()
    end

    if applied and applied.name then
        SendNUIMessage({ action = 'blur_frame', name = applied.name })
    end

    for _, frame in pairs(SEED.Frames.List) do
        frame.hasFocus = false
        frame.hasCursor = false
        frame.keepInput = false
        if frame.focusOwner ~= false then
            frame.focusOwner = false
            if not frame.destroyed then
                frame:SendMessage({ action = 'setFocusOwner', owner = false })
            end
        end
    end

    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end

function SEED.AddFrame(name, url, visible)
    assert(type(name) == "string", "SEED.AddFrame expects 'name' as a 'string'")
    assert(type(url) == "string", "SEED.AddFrame expects 'url' as a 'string'")

    if SEED.GetFrame(name) then
        return nil
    end

    local frame = SEED.Classes.Frame(name, url, visible)

    frame:once('destroyed', function()
        SEED.Frames.List[name] = nil
    end)

    SEED.Frames.List[name] = frame

    return frame
end

function SEED.TryTranslateFromServer(str)
    if type(str) == 'table' then
        local localeKey = str[1]
        local args = str.args or {}

        for i = 1, #args do
            local arg = args[i]

            if type(arg) ~= 'table' then
                goto skip
            end

            if arg[1] == 'i18n' then
                args[i] = i18n(arg[2])
            elseif arg[1] == 'i18nU' then
                args[i] = i18nU(arg[2])
            elseif arg[1] == 'localizedSeconds' then
                args[i] = SEED.SecondsToLocalizedString(arg[2])
            elseif arg[1] == 'localizedCurrency' then
                args[i] = SEED.LocalizeCurrency(arg[2], arg[3], arg[4])
            end

            ::skip::
        end

        str = i18n(localeKey, table.unpack(args))
    end

    return str
end

if IS_GTA5 then
    function GTA5.RenderVehicleInfo(vehicle)
        local model = GetEntityModel(vehicle)
        local vehName = SEED.GetDisplayNameFromVehicleModel(model, true) or i18nU('unknown')
        local licensePlate = GetVehicleNumberPlateText(vehicle)

        SetTextFont(0)
        SetTextScale(0.0, 0.55)
        SetTextColour(255, 255, 255, 255)
        SetTextDropshadow(0, 0, 0, 0, 255)
        SetTextDropShadow()
        SetTextOutline()

        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(i18n("core_vehicle_info", vehName, licensePlate))
        EndTextCommandDisplayText(0.45, 0.9)
    end
end

if IS_GTA5 then
    function SEED.SpawnPlayer(model, coords, heading, cbInProgress, reviveSource)
        if not SEED.Global.IsFirstSpawn and not SEED.IsScreenFadedOut() then
            SEED.DoScreenFadeOut(0)
            while not SEED.IsScreenFadedOut() do
                Wait(0)
            end
        end

        SEED.FreezePlayer(true, SEED.Global.IsFirstSpawn)

        local spawnInfo = { model = model or 0, coords = coords, heading = heading }

        SEED.EmitSync('playerSpawning', spawnInfo, SEED.Global.IsFirstSpawn)

        if spawnInfo.model ~= 0 then
            CPlayer.SetModel(spawnInfo.model)
        end
        Wait(0)

        local PlayerPed = CPlayer().Ped
        SEED.Teleport(PlayerPed, spawnInfo.coords, { heading = spawnInfo.heading, noOffset = true })

        local pedArmour = GetPedArmour(PlayerPed)
        local gameplayCamHeading, gameplayCamPitch = GetGameplayCamRelativeHeading(), GetGameplayCamRelativePitch()

        NetworkResurrectLocalPlayer(spawnInfo.coords.x, spawnInfo.coords.y, spawnInfo.coords.z, spawnInfo.heading, 0, false)

        SetGameplayCamRelativeHeading(gameplayCamHeading)
        SetGameplayCamRelativePitch(gameplayCamPitch, 1.0)

        ClearPedTasksImmediately(PlayerPed)
        RemoveAllPedWeapons(PlayerPed, false)

        SetEntityHealth(PlayerPed, GetEntityMaxHealth(PlayerPed))
        SetPedArmour(PlayerPed, pedArmour)

        if cbInProgress then
            cbInProgress()
        end

        if SEED.Global.IsFirstSpawn then
            SEED.Global.IsFirstSpawn = false

            SEED.FreezePlayer(false, true)

            SEED.Emit("playerSpawned", spawnInfo, true, nil)

            if spawnInfo.beforeFadeIn then
                spawnInfo.beforeFadeIn()
            end

            SEED.LoadingPromptHide()

            if SEED.Global.LoginCamHandle > 0 then
                if not GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, false, 0, false, false, 0)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            if not MATCH_PROJECT('rp:ninja') then
                if not SEED.IsScreenFadedIn() then
                    SEED.DoScreenFadeIn(2000)
                    while not SEED.IsScreenFadedIn() do
                        Wait(0)
                    end
                end
            end

            if SEED.Global.LoginCamHandle > 0 then
                if GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, GlobalCFG.SwitchInOnSpawn, 5000, false, false, 0)
                    Wait(5000)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            SEED.Global.SwitchFinished = true
            SEED.Emit("switchFinished")
        else
            SEED.FreezePlayer(false, false)

            SEED.Emit("playerSpawned", spawnInfo, false, reviveSource)

            SEED.LoadingPromptHide()
            if not SEED.IsScreenFadedIn() then
                SEED.DoScreenFadeIn(500)
                while not SEED.IsScreenFadedIn() do
                    Wait(0)
                end
            end
        end
    end
elseif IS_RDR3 then
    function SEED.SpawnPlayer(model, coords, heading, cbInProgress)
        if not SEED.Global.IsFirstSpawn and not SEED.IsScreenFadedOut() then
            SEED.DoScreenFadeOut(0)
            while not SEED.IsScreenFadedOut() do
                Wait(0)
            end
        end

        SEED.FreezePlayer(true, SEED.Global.IsFirstSpawn)

        local spawnInfo = { model = model or 0, coords = coords, heading = heading }

        SEED.EmitSync('playerSpawning', spawnInfo, SEED.Global.IsFirstSpawn)

        if spawnInfo.model ~= 0 then
            CPlayer.SetModel(spawnInfo.model)
        end
        Wait(0)

        local PlayerPed = CPlayer().Ped
        SEED.Teleport(PlayerPed, spawnInfo.coords, { heading = spawnInfo.heading, noOffset = true })

        local gameplayCamHeading, gameplayCamPitch = GetGameplayCamRelativeHeading(), GetGameplayCamRelativePitch()

        NetworkResurrectLocalPlayer(spawnInfo.coords.x, spawnInfo.coords.y, spawnInfo.coords.z, spawnInfo.heading, 0, false, 0, true)

        SetGameplayCamRelativeHeading(gameplayCamHeading, 1.0)
        SetGameplayCamRelativePitch(gameplayCamPitch, 1.0)

        ClearPedTasksImmediately(PlayerPed, false, true)
        RemoveAllPedWeapons(PlayerPed, true, true)

        if cbInProgress then
            cbInProgress()
        end

        if SEED.Global.IsFirstSpawn then
            SEED.Global.IsFirstSpawn = false

            SEED.FreezePlayer(false, true)

            SEED.Emit("playerSpawned", spawnInfo, true)

            SEED.LoadingPromptHide()

            if SEED.Global.LoginCamHandle > 0 then
                if not GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, false, 0, false, false, 0)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            if not SEED.IsScreenFadedIn() then
                SEED.DoScreenFadeIn(2000)
                while not SEED.IsScreenFadedIn() do
                    Wait(0)
                end
            end

            if SEED.Global.LoginCamHandle > 0 then
                if GlobalCFG.SwitchInOnSpawn then
                    RenderScriptCams(false, GlobalCFG.SwitchInOnSpawn, 5000, false, false, 0)
                    Wait(5000)
                    SEED.DestroyCam(SEED.Global.LoginCamHandle)
                    SEED.Global.LoginCamHandle = 0
                    ClearFocus()
                end
            end

            SEED.Global.SwitchFinished = true
            SEED.Emit("switchFinished")
        else
            SEED.FreezePlayer(false, false)

            SEED.Emit("playerSpawned", spawnInfo, true)

            SEED.LoadingPromptHide()
            if not SEED.IsScreenFadedIn() then
                SEED.DoScreenFadeIn(500)
                while not SEED.IsScreenFadedIn() do
                    Wait(0)
                end
            end
        end
    end
end

function SEED.RegisterBlip(target, isRadius)
    local blip = SEED.Classes.Blip(target, isRadius)

    blip:on('legendGroupKeyChanged', function(legendGroupKey, oldLegendGroupKey)
        if oldLegendGroupKey then
            local oldBlipsGroup = SEED.BlipsByLegendGroup[oldLegendGroupKey]
            if oldBlipsGroup then
                local oldBlipsGroupLen = #oldBlipsGroup
                for i = 1, oldBlipsGroupLen do
                    if oldBlipsGroup[i] == blip then
                        table.remove(oldBlipsGroup, i)

                        if oldBlipsGroupLen == 1 then
                            SEED.BlipsByLegendGroup[oldLegendGroupKey] = nil
                        end

                        break
                    end
                end
            end
        end

        if legendGroupKey then
            local blipsGroup = SEED.BlipsByLegendGroup[legendGroupKey]
            if not blipsGroup then
                SEED.BlipsByLegendGroup[legendGroupKey] = { blip }
            else
                blipsGroup[#blipsGroup + 1] = blip
            end
        end
    end)

    blip:on('removed', function(culling)
        if culling then
            return
        end

        SEED.Emit('blipRemoved', blip)
    end)

    blip:on('moved', function()
        SEED.Emit('blipMoved', blip)
    end)

    blip:once('destroyed', function()
        for i = 1, #SEED.Blips do
            if SEED.Blips[i] == blip then
                table.remove(SEED.Blips, i)
                break
            end
        end
    end)

    SEED.Blips[#SEED.Blips + 1] = blip
    SEED.Emit('blipAdded', blip)
    return blip
end

function SEED.SetGpsMultiRoute(points, colour)
    ClearGpsMultiRoute()
    StartGpsMultiRoute(colour, true, false)

    for i = 1, #points do
        AddPointToGpsMultiRoute(points[i].x, points[i].y, points[i].z)
    end

    SetGpsMultiRouteRender(true)

    SEED.GpsMultiRoute = { colour = colour, points = points }
end

function SEED.ClearGpsMultiRoute()
    ClearGpsMultiRoute()
    SetGpsMultiRouteRender(false)

    SEED.GpsMultiRoute = nil
end

AddEventHandler("SEED.RegisterBlip", function(data)
    local blip = SEED.RegisterBlip(data.Coords, data.IsRadius)
    if data.Display ~= nil then
        blip:SetDisplay(data.Display)
    end

    if data.Sprite ~= nil then
        blip:SetSprite(data.Sprite)
    end

    if data.Colour ~= nil then
        blip:SetColour(data.Colour)
    end

    if data.Scale ~= nil then
        blip:SetScale(data.Scale)
    end

    if data.AsShortRange ~= nil then
        blip:SetAsShortRange(data.AsShortRange)
    end

    if data.Name ~= nil then
        blip:SetName(data.Name)
    end

    blip:Init()
end)
