--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Scaleform = {}
local __instance = {
    __index = Scaleform,
    __type = "Scaleform"
}

function Scaleform.New(scaleformName, scaleformType)
    local self = setmetatable({}, __instance)

    self.init = false
    self.mutex = false
    self.handle = -1

    self.scaleformName = scaleformName
    self.scaleformType = scaleformType or E.ScaleformTypes.Movie

    return self
end

function Scaleform:WaitForInit()
    while not self.init do
        Wait(0)
    end
end

local function addParamsDynamically(...)
    local funcParams = { ... }

    for i = 1, #funcParams do
        local param = funcParams[i]
        local paramType = type(param)

        if paramType == "boolean" then
            ScaleformMovieMethodAddParamBool(param)
        elseif paramType == "string" then
            ScaleformMovieMethodAddParamTextureNameString(param)
        elseif paramType == "number" then
            paramType = math.type(param)

            if paramType == "integer" then
                ScaleformMovieMethodAddParamInt(param)
            elseif paramType == "float" then
                ScaleformMovieMethodAddParamFloat(param)
            end
        end
    end
end

function Scaleform:Call(funcName, ...)
    self:WaitForInit()

    if self.init then
        BeginScaleformMovieMethod(self.handle, funcName)

        addParamsDynamically(...)

        EndScaleformMovieMethod()
    end

    return self
end

function Scaleform.CallFrontend(funcName, ...)
    BeginScaleformMovieMethodOnFrontend(funcName)

    addParamsDynamically(...)

    EndScaleformMovieMethod()
end

function Scaleform:Draw(r, g, b, a)
    if self.init then
        DrawScaleformMovieFullscreen(self.handle, r or 255, g or 255, b or 255, a or 255)
    end
end

local scaleformRequesters = {
    [E.ScaleformTypes.Movie] = RequestScaleformMovie,
    [E.ScaleformTypes.MovieInteractive] = RequestScaleformMovieInteractive,
    [E.ScaleformTypes.ScriptHudMovie] = RequestScaleformScriptHudMovie
}

function Scaleform:Init()
    if self.init or self.mutex then
        return
    end
    self.mutex = true

    local scaleformHandle = scaleformRequesters[self.scaleformType](self.scaleformName)

    while not HasScaleformMovieLoaded(scaleformHandle) do
        Wait(0)
    end

    self.handle = scaleformHandle
    self.init = true
    self.mutex = false

    return self
end

function Scaleform:Destroy()
    self:WaitForInit()

    if self.init then
        return SetScaleformMovieAsNoLongerNeeded(self.handle)
    end
end

setmetatable(Scaleform, {
    __call = function(self, ...)
        return Scaleform.New(...)
    end
})

SEED.Classes.Scaleform = Scaleform
