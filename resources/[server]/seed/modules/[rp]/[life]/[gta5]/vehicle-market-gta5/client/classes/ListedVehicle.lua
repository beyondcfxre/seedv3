--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')
local STREAMING_DISTANCE <const> = 90.0

local target = Modules.Get('target')

local entityStreamer = Modules.Get('entity-streamer')

local REACH_MARGIN <const> = 1.5
local BOAT_REACH_MARGIN <const> = 6.0

local ListedVehicle = {}

local __instance = {
    __index = ListedVehicle,
    __type = 'ListedVehicle'
}

function ListedVehicle.New(market, data, coords)
    local self = setmetatable({}, __instance)

    self.market = market
    self.data = data
    self.slot = data.slot
    self.coords = coords

    self.streamable = nil
    self.target = nil

    return self
end

function ListedVehicle:GetHandle()
    if not self.streamable then
        return nil
    end

    local handle = self.streamable:GetHandle()
    if handle == -1 then
        return nil
    end

    return handle
end

function ListedVehicle:AddTargetOptions(entityTarget)
    local data = self.data

    if data.id then
        entityTarget:AddOption(i18n('vehicle_market_take_back'), 'circle-x'):on('select', function()
            m.OpenTakeBackMenu(self.market, data)
        end)

        entityTarget:AddOption(i18n('vehicle_market_give_away'), 'hand-helping'):on('select', function()
            m.GiveAwayListing(data)
        end)
    else
        entityTarget:AddOption(i18n('vehicle_market_contact_seller'), 'phone'):on('select', function()
            m.ContactSeller(data)
        end)

        entityTarget:AddOption(i18n('vehicle_market_staff_remove'), 'shield-x')
        :ShowWhen(function()
            return CPlayer.HasPermission('delete_characters_vehicles')
        end)
        :on('select', function()
            m.OpenStaffRemoveMenu(self.market, data)
        end)
    end
end

function ListedVehicle:AttachTarget(handle)
    self:DetachTarget()

    local minimum, maximum = GetModelDimensions(GetEntityModel(handle))
    local reachMargin = self.market.type == m.MARKET_TYPES.BOAT and BOAT_REACH_MARGIN or REACH_MARGIN

    self.target = target.Entity(handle, {
        distance = (maximum.x - minimum.x) / 2 + reachMargin,
        mode = 'both',
        promptOffset = vec3(0.0, 0.0, maximum.z),
        promptFlat = true
    })
    self:AddTargetOptions(self.target)
end

function ListedVehicle:DetachTarget()
    if not self.target then
        return
    end

    self.target:Destroy()
    self.target = nil
end

function ListedVehicle:Spawn()
    local streamable = entityStreamer.StreamableEntity(rageE.EntityType.Vehicle, self.data.model, self.coords)
    if not streamable then
        return false
    end

    streamable:SetStreamingDistance(STREAMING_DISTANCE)

    streamable:on('streamedIn', function(vehicle)
        SetVehicleColourCombination(vehicle, 0)

        self.data.props.defaultExtras = true
        GAME.SetEntityProperties(vehicle, self.data.props)

        SetVehicleDoorsLocked(vehicle, 2)
        SetVehicleUndriveable(vehicle, true)
        SetEntityInvincible(vehicle, true)
        FreezeEntityPosition(vehicle, true)

        self:AttachTarget(vehicle)
    end)

    streamable:on('streamedOut', function()
        self:DetachTarget()
    end)

    self.streamable = streamable
    m.AttachDisplay(self)

    return true
end

function ListedVehicle:Destroy()
    m.DetachDisplay(self)
    self:DetachTarget()

    if self.streamable then
        self.streamable:Delete()
        self.streamable = nil
    end
end

setmetatable(ListedVehicle, {
    __call = function(self, ...)
        return ListedVehicle.New(...)
    end
})

m.ListedVehicle = ListedVehicle