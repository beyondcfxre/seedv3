--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Animation = {}
local __instance = {
    __index = Animation,
    __type = "Animation"
}

function Animation.New(plyPed, animDict, animName, blendIn, blendOut, duration, flags)
    local self = setmetatable({}, __instance)

	self.plyPed = plyPed
	self.animDict = animDict
	self.animName = animName
	self.blendIn = blendIn
	self.blendOut = blendOut
	self.duration = duration
	self.flags = flags

    return self
end

function Animation:RequestDict()
	self.releaseDict = GAME.RequestAnimDict(self.animDict)
end

function Animation:ReleaseDict()
	self.releaseDict()
end

function Animation:IsPlaying()
	return IsEntityPlayingAnim(self.plyPed, self.animDict, self.animName, 3)
end

function Animation:Play()
	TaskPlayAnim(self.plyPed, self.animDict, self.animName, self.blendIn, self.blendOut, self.duration, self.flags, 0.0, false, false, false)
end

function Animation:PlayOneShot()
	local freeAnimDict = GAME.RequestAnimDict(self.animDict)
	TaskPlayAnim(self.plyPed, self.animDict, self.animName, self.blendIn, self.blendOut, self.duration, self.flags, 0.0, false, false, false)
	freeAnimDict()
end

function Animation:Stop()
	StopAnimTask(self.plyPed, self.animDict, self.animName, 3.0)
end

function Animation:Destroy()
	if self.releaseDict then
		self:Stop()
		self:ReleaseDict()
	end
	table.wipe(self)
end

setmetatable(Animation, {
    __call = function(self, ...)
        return Animation.New(...)
    end
})

SEED.Classes.Animation = Animation 