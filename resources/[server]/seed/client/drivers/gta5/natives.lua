--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function GTA5.ClearControlLightEffect(control)
    Citizen.InvokeNative(0xCB0360EFEFB2580D, control)
end

function GTA5.SetTaskMoveNetworkAnimSet(ped, clipSet, variableClipSet)
    Citizen.InvokeNative(0x8423541E8B3A1589, ped, clipSet, variableClipSet)
end

function GTA5.TaskMoveNetworkByNameWithInitParams(ped, network, initParams, blendDuration, allowOverrideCloneUpdate, animDict, flags)
    Citizen.InvokeNative(0x3D45B0B355C5E0C9, ped, network, initParams, blendDuration, allowOverrideCloneUpdate, animDict, flags)
end

function GTA5.SetTaskMoveNetworkSignalLocalFloat(ped, signalName, value)
    Citizen.InvokeNative(0x373EF409B82697A3, ped, signalName, value + 0.0)
end

function GTA5.SetTaskMoveNetworkSignalFloatLerpRate(ped, signalName, rate)
    Citizen.InvokeNative(0x8634CEF2522D987B, ped, signalName, rate + 0.0)
end

function GTA5.SetFirstPersonAimCamRelativeHeadingLimitsThisUpdate(min, max)
    Citizen.InvokeNative(0x2F7F2B26DD3F18EE, min + 0.0, max + 0.0)
end

function GTA5.SetFirstPersonAimCamRelativePitchLimitsThisUpdate(min, max)
    Citizen.InvokeNative(0xBCFC632DB7673BF0, min + 0.0, max + 0.0)
end

function GTA5.FindAnimEventPhase(animDict, animName, eventName)
    return Citizen.InvokeNative(0x07F1BE2BCCAA27A7, animDict, animName, eventName, Citizen.PointerValueFloat(),
        Citizen.PointerValueFloat(), Citizen.ReturnResultAnyway())
end

function GTA5.GetNextAudibleBeat()
    return Citizen.InvokeNative(0xC64A06D939F826F5, Citizen.PointerValueFloat(), Citizen.PointerValueFloat(),
        Citizen.PointerValueInt(), Citizen.ReturnResultAnyway())
end
