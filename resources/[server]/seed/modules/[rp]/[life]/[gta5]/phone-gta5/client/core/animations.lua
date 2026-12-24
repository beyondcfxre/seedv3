--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')
local player <const> = CPlayer()

local function impl(name, ...)
    local fn = m.impl[name]
    if fn then
        return fn(...)
    end
end

local animationData <const> = m:LoadDataFile('animations.lua')
local animationStyle <const> = animationData.PhoneAnimations[m:CFG().AnimationStyle] and m:CFG().AnimationStyle or 'default'

local animations <const> = animationData.PhoneAnimations[animationStyle]
local transitions <const> = animationData.PhoneTransitions[animationStyle]
local presets <const> = animationData.PhonePresets

local photoAnimation <const> = animationData.PhonePhoto
local photoPortraitAnimation <const> = animationData.PhonePhotoPortrait

local PHOTO_BLEND_SPEED <const> = 1.0

local END_PHASE <const> = 0.99

local DEFAULT_PROP_PHASE <const> = 0.3

local PRESET_FLAG <const> = rageE.AF.UPPERBODY | rageE.AF.SECONDARY

local TRANSITION_SPEED <const> = 1.3

local FEMALE_DICT <const> = "cellphone@female"
local STEALTH_DICT <const> = "cellphone@stealth"
local PASSENGER_DICT <const> = "cellphone@in_car@ps"

local VARIANT_CLIPS <const> = {
    cellphone_call_in = true, cellphone_call_listen_base = true, cellphone_call_out = true, cellphone_call_to_text = true,
    cellphone_text_in = true, cellphone_text_out = true, cellphone_text_read_base = true, cellphone_text_to_call = true
}

local loadedDicts = {}

local eventPhases = {}

local currentAction

local playingAnim = false
local cameraLandscape = false

local chainId = 0

local chaining = false

local bikeCuffs = false

local function loadDict(dict)
    if not loadedDicts[dict] then
        loadedDicts[dict] = SEED.RequestAnimDict(dict)
    end

    return dict
end

local function cleanUpDicts()
    for dict, free in pairs(loadedDicts) do
        free()
        loadedDicts[dict] = nil
    end
end

local function getClipVariant(clip)
    if not clip then
        return nil
    end

    local dict = clip.dict

    if dict == "cellphone@in_car@ds" and player.InVehicle and not player.IsDriver then
        dict = PASSENGER_DICT
    elseif dict == "cellphone@" and GetPedStealthMovement(player.Ped) and VARIANT_CLIPS[clip.anim] then
        dict = STEALTH_DICT
    elseif dict == "cellphone@" and not player.IsPedMale() and VARIANT_CLIPS[clip.anim] then
        dict = FEMALE_DICT
    elseif not player.IsPedMale() and dict:find("mobile_film_shocking@male@", 1, true) then
        dict = dict:gsub("@male@", "@female@")
    end

    if dict == clip.dict then
        return clip
    end

    local variant <const> = table.clone(clip)

    variant.dict = dict

    return variant
end

local function getPresetAnimation()
    local emotes <const> = Modules.Get('emotes-gta5')
    local emoteId <const>, emote <const> = emotes.GetPresetEmote('phone')

    if not emote then
        return nil
    end

    local preset <const> = presets[emoteId] or {}

    return {
        open = preset.open,
        base = { dict = emote[1], anim = emote[2], flag = PRESET_FLAG | rageE.AF.LOOPING, blendInSpeed = rageE.BlendSpeed.SLOW_BLEND_IN },
        close = preset.close
    }
end

local function getPhotoAnimation()
    return cameraLandscape and photoAnimation or photoPortraitAnimation
end

local function getActionAnimation(action)
    local inVehicle <const> = player.InVehicle or player.IsEnteringVehicle

    if action == 'camera' and not inVehicle and not impl('IsSelfieCam') then
        return getPhotoAnimation()
    end

    return action == 'default' and not inVehicle and getPresetAnimation()
        or animations[action][inVehicle and 'inVehicle' or 'onFoot']
end

local function getAnimation(action)
    local animation <const> = getActionAnimation(action)

    return {
        open = getClipVariant(animation.open),
        base = getClipVariant(animation.base),
        close = getClipVariant(animation.close)
    }
end

local function getTransition(fromAction, toAction)
    local inVehicle <const> = player.InVehicle or player.IsEnteringVehicle

    if not inVehicle and (fromAction == 'default' or toAction == 'default') and getPresetAnimation() then
        return nil
    end

    if not inVehicle and not impl('IsSelfieCam') and (fromAction == 'camera' or toAction == 'camera') then
        if not cameraLandscape then
            return nil
        end

        return toAction == 'camera' and getPhotoAnimation().open or getPhotoAnimation().close
    end

    local fromTransitions <const> = transitions[inVehicle and 'inVehicle' or 'onFoot'][fromAction]

    return getClipVariant(fromTransitions and fromTransitions[toAction])
end

local function getEventPhase(clip, event)
    local key <const> = ('%s/%s/%s'):format(clip.dict, clip.anim, event)

    if eventPhases[key] == nil then
        local found <const>, startPhase <const> = FindAnimEventPhase(clip.dict, clip.anim, event)

        eventPhases[key] = found and startPhase or false
    end

    return eventPhases[key] or nil
end

local function playClip(ped, clip, flag, blendInSpeed, blendOutSpeed, speed)
    TaskPlayAnim(ped, loadDict(clip.dict), clip.anim, blendInSpeed, blendOutSpeed, -1, flag, 0, false, false, false)

    ForcePedAiAndAnimationUpdate(ped, false, false)

    if speed then
        local timeout <const> = GetGameTimer() + 1000

        while not IsEntityPlayingAnim(ped, clip.dict, clip.anim, 3) and GetGameTimer() < timeout do
            Wait(0)
        end

        SetEntityAnimSpeed(ped, clip.dict, clip.anim, speed)
    end
end

local function playBaseClip(ped, base, blendInSpeed)
    playClip(ped, base, base.flag | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON, blendInSpeed or base.blendInSpeed or rageE.BlendSpeed.INSTANT_BLEND_IN,
        base.blendOutSpeed or rageE.BlendSpeed.INSTANT_BLEND_OUT)
end

local function waitScriptTick(id)
    Wait(0)

    return id == chainId
end

local function waitClipPhase(ped, clip, phase, id)
    local timeout <const> = GetGameTimer() + 1000

    while id == chainId and not IsEntityPlayingAnim(ped, clip.dict, clip.anim, 3) and GetGameTimer() < timeout do
        Wait(0)
    end

    while id == chainId and IsEntityPlayingAnim(ped, clip.dict, clip.anim, 3)
        and GetEntityAnimCurrentTime(ped, clip.dict, clip.anim) < phase do
        Wait(0)
    end

    return id == chainId
end

local function setBikeCuffs(ped, enabled)
    if bikeCuffs ~= enabled then
        bikeCuffs = enabled
        SetEnableHandcuffs(ped, enabled)
    end
end

local disableDoorAnimation <const> = m.interval.new(function()
    SetPedResetFlag(player.Ped, 58, true)
end, 0, false)

local handleAnimations <const> = m.interval.new(function()
    local ped <const> = player.Ped
    local base <const> = getAnimation(currentAction).base

    if not chaining and not IsEntityPlayingAnim(ped, base.dict, base.anim, 3) then
        playBaseClip(ped, base, rageE.BlendSpeed.SLOW_BLEND_IN)
    end

    local vehicle <const> = GetVehiclePedIsIn(ped, false)
    local vehicleModel <const> = vehicle ~= 0 and GetEntityModel(vehicle)

    setBikeCuffs(ped, vehicleModel and (IsThisModelABike(vehicleModel) or IsThisModelABicycle(vehicleModel)) or false)
end, 500, false)

function handleAnimations.onStart()
    disableDoorAnimation:toggle(true)
end

function handleAnimations.onStop()
    disableDoorAnimation:toggle(false)
end

local function isHeld()
    return (m.phoneState.open or (impl('IsInCall') and not impl('IsInExportCall'))
        or impl('IsWalkingCamEnabled') == true) == true
end

function m.impl.RefreshAnimationsInterval()
    handleAnimations:toggle((isHeld() and currentAction ~= nil) == true)
end

local function playOpenChain(action, ped)
    chainId = chainId + 1

    local id <const> = chainId
    local animation <const> = getAnimation(action)
    local open <const> = not m.impl.HasPhoneObject() and animation.open or nil

    chaining = true
    playingAnim = true

    if not waitScriptTick(id) then
        return
    end

    if open then
        playClip(ped, open, open.flag | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON, open.blendInSpeed or rageE.BlendSpeed.SLOW_BLEND_IN, open.blendOutSpeed or rageE.BlendSpeed.SLOW_BLEND_OUT, TRANSITION_SPEED)

        if not waitClipPhase(ped, open, getEventPhase(open, 'CreatePhone') or open.propPhase or DEFAULT_PROP_PHASE, id) then
            return
        end
    end

    if isHeld() then
        m.impl.CreatePhoneObject()
        m.impl.RefreshPhoneObjectLandscape()
    end

    if open and not waitClipPhase(ped, open, END_PHASE, id) then
        return
    end

    playBaseClip(ped, animation.base, rageE.BlendSpeed.SLOW_BLEND_IN)
    chaining = false
end

local function playSwitchChain(transition, ped, blendInSpeed)
    chainId = chainId + 1

    local id <const> = chainId

    chaining = true

    if not waitScriptTick(id) then
        return
    end

    if transition then
        playClip(ped, transition, transition.flag | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON, rageE.BlendSpeed.SLOW_BLEND_IN, rageE.BlendSpeed.SLOW_BLEND_OUT)

        if not waitClipPhase(ped, transition, END_PHASE, id) then
            return
        end
    end

    playBaseClip(ped, getAnimation(currentAction).base, blendInSpeed or rageE.BlendSpeed.SLOW_BLEND_IN)
    chaining = false
end

function m.impl.RefreshPhoneObjectLandscape()
    m.impl.SetPhoneObjectLandscape(cameraLandscape and currentAction == 'camera' and impl('IsSelfieCam') == true)
end

function m.impl.SetCameraLandscape(enabled)
    if cameraLandscape == enabled then
        return
    end

    local ped <const> = player.Ped

    cameraLandscape = enabled
    m.impl.RefreshPhoneObjectLandscape()

    if playingAnim and currentAction == 'camera' and not (player.InVehicle or player.IsEnteringVehicle) and not impl('IsSelfieCam') then
        m:ThreadNow(function()
            playSwitchChain(nil, ped, PHOTO_BLEND_SPEED)
        end)
    end
end

function m.impl.PlayCloseAnim()
    if impl('IsInCall') or impl('IsInExportCall') or (not impl('IsCameraOpen') and impl('IsWalkingCamEnabled'))
        or not currentAction then
        return
    end

    local ped <const> = player.Ped

    chainId = chainId + 1
    chaining = false

    local id <const> = chainId

    m.impl.RefreshAnimationsInterval()

    local animation <const> = getAnimation(currentAction)
    local close <const> = animation.close

    playingAnim = false
    cameraLandscape = false

    if close then
        if not waitScriptTick(id) then
            return
        end

        playClip(ped, close, close.flag | rageE.AF.HIDE_WEAPON, close.blendInSpeed or rageE.BlendSpeed.SLOW_BLEND_IN, close.blendOutSpeed or rageE.BlendSpeed.SLOW_BLEND_OUT, TRANSITION_SPEED)

        if not waitClipPhase(ped, close, getEventPhase(close, 'DestroyPhone') or close.propPhase or DEFAULT_PROP_PHASE, id) then
            return
        end

        local interruptiblePhase <const> = getEventPhase(close, 'Interruptible')

        if interruptiblePhase then
            m:Thread(function()
                if waitClipPhase(ped, close, interruptiblePhase, id) then
                    StopAnimTask(ped, close.dict, close.anim, rageE.BlendSpeed.SLOW_BLEND_OUT)
                end
            end)
        end
    else
        StopAnimTask(ped, animation.base.dict, animation.base.anim, rageE.BlendSpeed.SLOW_BLEND_OUT)
    end

    setBikeCuffs(ped, false)
    m.impl.DeletePhoneObject()
    cleanUpDicts()
end

function m.impl.SetPhoneAction(action)
    local open <const> = m.phoneState.open

    if (action ~= 'call' and not open) or (action == currentAction and not open) or not animations[action]
        or impl('IsInExportCall') then
        return
    end

    if playingAnim then
        local fromAction <const> = currentAction

        currentAction = action
        m.impl.RefreshPhoneObjectLandscape()

        if fromAction ~= action then
            m:ThreadNow(function()
                local ped <const> = player.Ped

                local transition <const> = getTransition(fromAction, action)

                playSwitchChain(transition, ped, not transition and (fromAction == 'camera' or action == 'camera')
                    and PHOTO_BLEND_SPEED or nil)
            end)
        end

        m.impl.RefreshAnimationsInterval()
        return
    end

    m:ThreadNow(function()
        currentAction = action
        playOpenChain(action, player.Ped)

        if not isHeld() and playingAnim then
            m.impl.PlayCloseAnim()
        end

        m.impl.RefreshAnimationsInterval()
    end)
end
