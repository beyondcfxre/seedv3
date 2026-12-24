--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')

local WorldBlip = m.WorldBlip

function WorldBlip.New(baseNode, coords, sprite, label, scale, colour, alpha, display, category, shortRange, flashes, pulse, isRadius, radius, route, routeColour)
    local self = WorldBlip:Adopt(baseNode)

    self.coords = coords
    self.sprite = sprite
    self.label = label
    self.scale = scale
    self.colour = colour
    self.alpha = alpha
    self.display = display
    self.category = category
    self.shortRange = shortRange
    self.flashes = flashes
    self.pulse = pulse
    self.isRadius = isRadius
    self.radius = radius
    self.route = route
    self.routeColour = routeColour

    return self
end

function WorldBlip:Spawn()
    if self.blip then
        return self
    end

    local blip = SEED.RegisterBlip(self.coords, self.isRadius or nil)

    if self.isRadius then
        if self.radius then
            blip:SetRadius(self.radius)
        end
    else
        if self.sprite then
            blip:SetSprite(self.sprite)
        end
        if self.scale then
            blip:SetScale(self.scale)
        end
        if self.label then
            blip:SetName(self.label)
        end
    end

    if IS_GTA5 then
        if self.colour then
            blip:SetColour(self.colour)
        end
        if self.alpha then
            blip:SetAlpha(self.alpha)
        end
        if self.shortRange ~= nil then
            blip:SetAsShortRange(self.shortRange)
        end

        if not self.isRadius then
            if self.display then
                blip:SetDisplay(self.display)
            end
            if self.category then
                blip:SetCategory(self.category)
            end
            if self.flashes then
                blip:SetFlashes(true)
            end
            if self.pulse then
                blip:Pulse()
            end
        end

        if self.route then
            blip:SetRoute(true)
            if self.routeColour then
                blip:SetRouteColour(self.routeColour)
            end
        end
    end

    blip:Init()

    self.blip = blip

    return self
end

function WorldBlip:Destroy()
    WorldBlip.Super.Destroy(self)

    if self.blip then
        self.blip:Destroy()
        self.blip = nil
    end
end

function WorldBlip.FromClientData(clData)
    local baseNode = m.WorldNode.FromClientData(clData)
    local worldBlip = WorldBlip.New(
        baseNode,
        vector3(clData.coords.x, clData.coords.y, clData.coords.z),
        clData.sprite,
        clData.label,
        clData.scale,
        clData.colour,
        clData.alpha,
        clData.display,
        clData.category,
        clData.shortRange,
        clData.flashes,
        clData.pulse,
        clData.isRadius,
        clData.radius,
        clData.route,
        clData.routeColour
    )

    worldBlip:Spawn()

    return worldBlip
end
