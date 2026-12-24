--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('view-cones')

local ViewCone = {}
local __instance = {
    __index = ViewCone,
    __type = 'ViewCone'
}

function ViewCone.New(targetPos, maxDistance, options)
    local self = setmetatable(EventBase(), __instance)

    self.targetPos = targetPos
    self.maxDistance = maxDistance
    self.isIn = false

    self.fov = 120.0
    self.debug = false
    self.exitDebounce = 1000
	self.importantDistance = 50.0

    if options then
		self.importantDistance = options.importantDistance or self.importantDistance
        self.fov = options.fov or self.fov
        self.condition = options.condition
        self.debug = options.debug or false
        self.exitDebounce = options.exitDebounce or self.exitDebounce
    end

    self.halfFovRad = math.rad(self.fov / 2)

    self.exitDebounceTimer = nil

    return self
end

function ViewCone:Pause()
    self.pause = true
end

function ViewCone:Resume()
    self.pause = false
end

function ViewCone:IsPointInCone(cameraPos, cameraHeadingRad)
    local dx = self.targetPos.x - cameraPos.x
    local dy = self.targetPos.y - cameraPos.y
    local distance = math.sqrt(dx * dx + dy * dy)

    if distance > self.maxDistance then
        return false
    end

    local angleToTarget = math.atan(-dx, dy)

    local angleDiff = angleToTarget - cameraHeadingRad

    angleDiff = ((angleDiff + math.pi) % (2 * math.pi)) - math.pi

    return math.abs(angleDiff) <= self.halfFovRad
end

function ViewCone:Tick(cameraPos, cameraHeadingRad)
    if self.condition and not self.condition() then
        if self.isIn then
            self.isIn = false
            self.exitDebounceTimer = nil
            self:emit('exited')
        end
        return
    end

    local isInCone = self:IsPointInCone(cameraPos, cameraHeadingRad)

    if isInCone then
        self.exitDebounceTimer = nil

        if not self.isIn then
            self.isIn = true
            self:emit('entered')
        end
    else
        if self.isIn then
            if not self.exitDebounceTimer then
                self.exitDebounceTimer = GetGameTimer()
            elseif GetGameTimer() - self.exitDebounceTimer >= self.exitDebounce then
                self.isIn = false
                self.exitDebounceTimer = nil
                self:emit('exited')
            end
        end
    end
end

function ViewCone:IsIn()
    return self.isIn
end

function ViewCone:Remove()
    self.removed = true
    self.exitDebounceTimer = nil
    self:emit('removed')
    self.isIn = false
end

function ViewCone:UpdateTargetPos(newPos)
    self.targetPos = newPos
end

function ViewCone:DrawDebug(cameraPos, cameraHeadingRad)
    if not self.debug then return end

    local targetPos = self.targetPos
    local isInCone = self:IsPointInCone(cameraPos, cameraHeadingRad)

    local color = isInCone and { r = 0, g = 255, b = 0, a = 200 } or { r = 255, g = 0, b = 0, a = 200 }
    DrawMarker(28, targetPos.x, targetPos.y, targetPos.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.5, 0.5, 0.5, color.r, color.g, color.b, color.a, false, false, 2, false, nil, nil, false)

    local wallHeight = 10.0
    local leftAngle = cameraHeadingRad + self.halfFovRad
    local rightAngle = cameraHeadingRad - self.halfFovRad

    local leftDirX = -math.sin(leftAngle)
    local leftDirY = math.cos(leftAngle)
    local rightDirX = -math.sin(rightAngle)
    local rightDirY = math.cos(rightAngle)

    local leftEnd = vector3(cameraPos.x + leftDirX * self.maxDistance, cameraPos.y + leftDirY * self.maxDistance, cameraPos.z)
    local rightEnd = vector3(cameraPos.x + rightDirX * self.maxDistance, cameraPos.y + rightDirY * self.maxDistance, cameraPos.z)

    DrawPoly(cameraPos.x, cameraPos.y, cameraPos.z - wallHeight, cameraPos.x, cameraPos.y, cameraPos.z + wallHeight, leftEnd.x, leftEnd.y, leftEnd.z - wallHeight, 255, 255, 0, 100)
    DrawPoly(cameraPos.x, cameraPos.y, cameraPos.z + wallHeight, leftEnd.x, leftEnd.y, leftEnd.z + wallHeight, leftEnd.x, leftEnd.y, leftEnd.z - wallHeight, 255, 255, 0, 100)

    DrawPoly(cameraPos.x, cameraPos.y, cameraPos.z - wallHeight, rightEnd.x, rightEnd.y, rightEnd.z - wallHeight, cameraPos.x, cameraPos.y, cameraPos.z + wallHeight, 255, 255, 0, 100)
    DrawPoly(cameraPos.x, cameraPos.y, cameraPos.z + wallHeight, rightEnd.x, rightEnd.y, rightEnd.z - wallHeight, rightEnd.x, rightEnd.y, rightEnd.z + wallHeight, 255, 255, 0, 100)
end

setmetatable(ViewCone, {
    __index = EventBase,
    __call = function(self, ...)
        return ViewCone.New(...)
    end
})

m.ViewCone = ViewCone
