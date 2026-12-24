--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local Blip = {}
local __instance = {
    __index = Blip,
    __type = "Blip"
}

local BlipIID = IID.NewFactory(1, 0xFFFFFFFF)

function Blip.New(target, isRadius)
    local self = setmetatable(EventBase(), __instance)

    self.Id = BlipIID:NextId()
    self.Initialized = false
    self.Mutex = false
    self.Handle = nil
    self.IsVisible = true

    self.LegendGroupKey = nil

    if type(target) == 'vector3' or type(target) == 'vector4' then
        self.Coords = target
        self.IsEntityBlip = false
    elseif type(target) == 'number' then
        self.Entity = target
        self.IsEntityBlip = true
    end

    if isRadius then
        self.isRadius = true
        self.Radius = GlobalCFG.DefaultBlip.RadiusSize
    else
        self.Sprite = GlobalCFG.DefaultBlip.Sprite
        self.Scale = GlobalCFG.DefaultBlip.Scale
        self.Name = GlobalCFG.DefaultBlip.Name
        self.NameGXT = GlobalCFG.DefaultBlip.Name
    end

    if IS_GTA5 then
        self.Colour = GlobalCFG.DefaultBlip.Colour
        self.Alpha = GlobalCFG.DefaultBlip.Alpha
        self.Display = GlobalCFG.DefaultBlip.Display
        self.AsShortRange = true
        self.IsPulsing = false
        self.IsFlashing = false
    end

    return self
end

function Blip:RefreshLegendGroupKey()
    if self:IsRadius() then
        return self
    end

    local legendGroupKey = nil

    if self.Initialized then
        if self.NameGXT then
            legendGroupKey = ('%s_%d_%d'):format(self.NameGXT, self.Sprite, self.Colour)
        else
            legendGroupKey = ('%08x_%d_%d'):format(GetHashKey(self.Name), self.Sprite, self.Colour)
        end
    end

    if self.LegendGroupKey == legendGroupKey then
        return self
    end

    local oldLegendGroupKey = self.LegendGroupKey
    self.LegendGroupKey = legendGroupKey

    self:emit('legendGroupKeyChanged', legendGroupKey, oldLegendGroupKey)

    return self
end

function Blip:SetCoords(Coords)
    if self.IsEntityBlip then
        return self
    end

    self.Coords = Coords

    if self.Handle then
        SetBlipCoords(self.Handle, Coords.x, Coords.y, Coords.z)
    end

    self:emit('moved')

    return self
end

function Blip:SetSprite(Sprite)
    self.Sprite = Sprite

    if self.Handle then
        SetBlipSprite(self.Handle, Sprite)
    end

    self:RefreshLegendGroupKey()

    return self
end

function Blip:SetScale(Scale)
    self.Scale = Scale

    if self.Handle then
        SetBlipScale(self.Handle, Scale)
    end

    return self
end

function Blip:IsRadius()
    return self.isRadius
end

function Blip:SetRadius(Radius)
    self.Radius = Radius
    return self
end

if IS_GTA5 then
    function Blip:SetColour(Colour)
        self.Colour = Colour

        if self.Handle then
            SetBlipColour(self.Handle, Colour)
        end

        self:RefreshLegendGroupKey()

        return self
    end

    function Blip:SetAlpha(Alpha)
        self.Alpha = Alpha

        if self.Handle then
            SetBlipAlpha(self.Handle, Alpha)
        end

        return self
    end

    function Blip:SetAsShortRange(AsShortRange)
        self.AsShortRange = AsShortRange

        if self.Handle then
            SetBlipAsShortRange(self.Handle, AsShortRange)
        end

        return self
    end

    function Blip:SetCategory(category)
        self.Category = category

        return self
    end

    function Blip:SetGameCategory(category)
        self.GameCategory = category

        if self.Handle then
            SetBlipCategory(self.Handle, category)
        end

        return self
    end

    function Blip:SetDisplay(Display)
        self.Display = Display

        if self.Handle then
            SetBlipDisplay(self.Handle, Display)
        end

        return self
    end

    function Blip:SetDetails(title, dict, tex, content, rp, money, rockstarVerified)
        self.Details = {
            title = title,
            dict = dict,
            tex = tex,
            content = content,
            rp = rp,
            money = money,
            rockstarVerified = rockstarVerified
        }

        if self.Handle then
            BlipInfos.RegisterInfoBlip(self.Handle, title, dict, tex, content, rp, money, rockstarVerified)
        end

        return self
    end

    function Blip:SetRoute(state)
        self.Route = state

        if self.Handle then
            SetBlipRoute(self.Handle, state)
        end

        return self
    end

    function Blip:SetRouteColour(Colour)
        self.RouteColour = Colour

        if self.Handle then
            SetBlipRouteColour(self.Handle, Colour)
        end

        return self
    end

    function Blip:SetName(Name)
        local NameGXT = ('blip_%x'):format(GetHashKey(Name))
        AddTextEntry(NameGXT, Name)
        self.Name = Name
        self.NameGXT = NameGXT

        if self.Handle then
            BeginTextCommandSetBlipName(NameGXT)
            EndTextCommandSetBlipName(self.Handle)
        end

        self:RefreshLegendGroupKey()

        return self
    end

    function Blip:SetNameGXT(NameGXT)
        self.NameGXT = NameGXT

        if self.Handle then
            BeginTextCommandSetBlipName(NameGXT)
            EndTextCommandSetBlipName(self.Handle)
        end

        self:RefreshLegendGroupKey()

        return self
    end

    function Blip:Pulse()
        self.IsPulsing = true

        if self.Handle then
            PulseBlip(self.Handle)
        end

        return self
    end

    function Blip:SetFlashes(toggle)
        self.IsFlashing = toggle

        if self.Handle then
            SetBlipFlashes(self.Handle, toggle)
        end

        return self
    end
else
    function Blip:SetName(Name)
        self.Name = Name

        if self.Handle then
            SetBlipName(self.Handle, VarString(10, 'LITERAL_STRING', Name))
        end

        self:RefreshLegendGroupKey()

        return self
    end
end

local FADE_DURATION <const> = 300
function Blip:FadeIn(time)
    if not self.IsVisible then
        return
    end

    time = time or FADE_DURATION
    self.IsVisible = false

    if self.Handle then
        SetBlipFade(self.Handle, 0, time)
    end
end

function Blip:FadeOut(time)
    if self.IsVisible then
        return
    end

    time = time or FADE_DURATION
    self.IsVisible = true

    if self.Handle then
        SetBlipAlpha(self.Handle, 0)
        SetBlipFade(self.Handle, self.Alpha, time)
    end
end

function Blip:Init()
    if self.Handle or self.Mutex then
        return self
    end

    self.Mutex = true

    local blip = nil

    if self:IsRadius() then
        local coords = self.Coords
        blip = (IS_GTA5 and AddBlipForRadius(coords.x, coords.y, coords.z, self.Radius) or BlipAddForRadius(1664425300, coords.x, coords.y, coords.z, self.Radius))
    elseif not self.IsEntityBlip then
        local coords = self.Coords
        if coords then
            blip = (IS_GTA5 and AddBlipForCoord(coords.x, coords.y, coords.z) or BlipAddForCoords(1664425300, coords.x, coords.y, coords.z))
        else
            IO.Warn(debug.traceback("No coordinates provided for blip (name: %s; sprite: %d)"):format(self.Name or "N/A", self.Sprite or 0))
        end
    else
        blip = (IS_GTA5 and AddBlipForEntity(self.Entity) or BlipAddForEntity(1664425300, self.Entity))
    end

    if not self:IsRadius() then
        SetBlipSprite(blip, self.Sprite)
        SetBlipScale(blip, self.Scale)
    end

    if IS_GTA5 then
        SetBlipColour(blip, self.Colour)
        SetBlipAlpha(blip, self.Alpha)

        SetBlipAsShortRange(blip, self.AsShortRange)
        SetBlipDisplay(blip, self.Display)

        if self.GameCategory then
            SetBlipCategory(blip, self.GameCategory)
        end

        if self.NameGXT then
            BeginTextCommandSetBlipName(self.NameGXT)
            EndTextCommandSetBlipName(blip)
        end

        if self.IsPulsing then
            PulseBlip(blip)
        end

        if self.IsFlashing then
            SetBlipFlashes(blip, true)
        end

        if self.Route ~= nil then
            SetBlipRoute(blip, self.Route)
        end

        if self.RouteColour ~= nil then
            SetBlipRouteColour(blip, self.RouteColour)
        end

        if self.Details then
            local details = self.Details
            BlipInfos.RegisterInfoBlip(blip, details.title, details.dict, details.tex, details.content, details.rp, details.money, details.rockstarVerified)
        end
    else
        if self.Name then
            SetBlipName(blip, VarString(10, 'LITERAL_STRING', self.Name))
        end
    end

    self.Handle = blip
    self.Initialized = true
    self.Mutex = false

    self:RefreshLegendGroupKey()

    self:emit('init')

    return self
end

function Blip:Remove(culling)
    if not self.Handle and (culling or not self.Initialized) then
        return
    end

    if self.Details and self.Handle then
        BlipInfos.UnregisterBlipInfo(self.Handle)
    end

    if self.Handle and DoesBlipExist(self.Handle) then
        RemoveBlip(self.Handle)
    end

    self.Handle = nil

    if not culling then
        self.Initialized = false
    end

    self:RefreshLegendGroupKey()

    self:emit('removed', culling)
end

function Blip:Destroy()
    if self.Details and self.Handle then
        BlipInfos.UnregisterBlipInfo(self.Handle)
    end

    self:Remove()
    self:emit('destroyed')
    table.wipe(self)
end

setmetatable(Blip, {
    __index = EventBase,
    __call = function(self, ...)
        return Blip.New(...)
    end
})

SEED.Classes.Blip = Blip
