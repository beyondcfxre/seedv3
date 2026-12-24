--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('atm-robbery-gta5')

local scaleformHandle = nil
local drillSpeed, drillPos, drillTemp, holeDepth = nil, nil, nil, nil
local isScaleformActive = false

local function addScaleformFloat(methodName, value)
    BeginScaleformMovieMethod(scaleformHandle, methodName)
    ScaleformMovieMethodAddParamFloat(value)
    EndScaleformMovieMethod()
end

local function handleControls()
    local lastPos = drillPos

    if IsDisabledControlJustPressed(0,172) then
        drillPos = math.min(1.0, drillPos)
    elseif IsDisabledControlPressed(0,172) then
        drillPos = math.min(1.0, drillPos + (0.2 * GetFrameTime() / (math.max(0.1, drillTemp) * 40)))
    end

    local lastSpeed = drillSpeed

    if IsDisabledControlJustPressed(0,175) then
        drillSpeed = math.min(1.0, drillSpeed + 0.04)
    elseif IsDisabledControlPressed(0,175) then
        drillSpeed = math.min(1.0, drillSpeed + (0.5 * GetFrameTime()))
    elseif IsDisabledControlJustPressed(0,174) then
        drillSpeed = math.max(0.0, drillSpeed - 0.05)
    elseif IsDisabledControlPressed(0,174) then
        drillSpeed = math.max(0.0, drillSpeed - (0.5 * GetFrameTime()))
    end

    if lastSpeed ~= drillSpeed then
        addScaleformFloat('SET_SPEED', drillSpeed)
    end

    local lastTemp = drillTemp

    if drillPos > holeDepth then
        if drillSpeed > 0.1  then
            drillTemp = math.min(1.0, drillTemp + ((0.5 * GetFrameTime()) * drillSpeed))
            holeDepth = drillPos
        else
            drillPos = holeDepth
        end
    else
        drillTemp = math.max(0.0, drillTemp - (1.0 * GetFrameTime()))
    end

    if drillPos ~= lastPos then
        addScaleformFloat('SET_DRILL_POSITION', drillPos)
    end

    if lastTemp ~= drillTemp then
        if drillTemp > 0.8 then
            GAME.Notification(i18n("atm_robbery_drill_overheating"))
        end

        addScaleformFloat('SET_TEMPERATURE', drillTemp)
    end
end

function m.ShowDrillScaleform()
    isScaleformActive = true
    drillSpeed, drillPos, drillTemp, holeDepth = 0.5, 0.0, 0.0, 0.0
    
    scaleformHandle = RequestScaleformMovie('DRILLING')

    while not HasScaleformMovieLoaded(scaleformHandle) do
        Wait(100)
    end

    addScaleformFloat('SET_SPEED', drillSpeed)
    addScaleformFloat('SET_DRILL_POSITION', drillPos)
    addScaleformFloat('SET_TEMPERATURE', drillTemp)
    addScaleformFloat('SET_HOLE_DEPTH', holeDepth)

    local instructions = {}

    instructions[#instructions + 1] = i18n("atm_robbery_drill_speed_up") .. "\n"
    instructions[#instructions + 1] = i18n("atm_robbery_drill_speed_down") .. "\n"
    instructions[#instructions + 1] = i18n("atm_robbery_drill_push")

    local text = table.concat(instructions, '')

    local result = false
    while isScaleformActive do
        Wait(0)

        GAME.HelpText(text)

        DrawScaleformMovieFullscreen(scaleformHandle, 255, 255, 255, 255, 0)
        handleControls()

        if drillTemp >= 1.0 then
            result = false
            isScaleformActive = false
        elseif drillPos >= 1.0 then
            result = true
            isScaleformActive = false
        end
    end

    return result
end

function m.CloseDrillScaleform()
    if not isScaleformActive then
        return
    end

    isScaleformActive = false

    SetScaleformMovieAsNoLongerNeeded(scaleformHandle)
    scaleformHandle = nil
end