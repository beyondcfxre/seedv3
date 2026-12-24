--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('groceries-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local netEventMod = Modules.Get('net-event')

local PublicGrocery = m.PublicGrocery

function PublicGrocery:IsClerkAway()
    return self.clerkState == m.ClerkStates.FLED or self.clerkState == m.ClerkStates.ATTACKING or self.clerkState == m.ClerkStates.DEAD
end

function PublicGrocery:SetClerkState(state, isLate, robberSrc, weapon)
    local previousState <const> = self.clerkState

    self.clerkState = state
    self.robberSrc = robberSrc
    self.clerkWeapon = weapon

    if isLate and previousState == state then
        return
    end

    if state == m.ClerkStates.IDLE then
        self:RestoreHiddenProps()
        self:RepairTill()
    end

    self:UpdateAnimation(isLate)
end

function PublicGrocery.New(baseNode, npc, blip, till)
    local self = PublicGrocery:Adopt(baseNode)
    self.npc = npc
    self.blip = blip
    self.till = till
    self.clerkState = m.ClerkStates.IDLE

    self:Spawn()

    return self
end

function PublicGrocery:Spawn()
    self.npc.interactions = m.GetGroceryInteractions(self)

    self.netEvent = netEventMod.NetEvent(m.GroceryNetEventId(self.id), self.npc.coords, 0, {}, m.GrocerySyncDistance)

    self.netEvent:on("subscribed", function(_, data)
        self:SetClerkState(data.clerkState, true, data.robber, data.weapon)

        for placementId, pieces in pairs(data.stolenProps or {}) do
            for _, piece in ipairs(pieces) do
                self:SetPropTaken(placementId, piece)
            end
        end

        if data.isTillBroken then
            self:BreakTill(data.isTillEmpty, true)
        end

        self:SetSmasher(data.smasher)

        local now <const> = GetCloudTimeAsInt()

        if data.alarmUntil and data.alarmUntil > now then
            self:PlayAlarm(m.StoreAlarmDuration - (data.alarmUntil - now))
        end
    end)

    self.netEvent:on("unsubscribed", function()
        self:RestoreHiddenProps()
    end)

    self.npc:on('streamedIn', function()
        self:UpdateAnimation(true)
    end)

    self.npc:on("streamedOut", function()
        self:ResetClerk()
    end)
end

function PublicGrocery:Destroy()
    PublicGrocery.Super.Destroy(self)

    self:ResetClerk()
    self:RestoreHiddenProps()
    self:SetSmasher(nil)
    self:RepairTill()
    self:StopAlarm()

    if self.till then
        self.till:Destroy()
        self.till = nil
    end

    netEventMod.NetEvent.List[self.netEvent:GetId()] = nil
    self.netEvent = nil

    if self.pulseBlip then
        self.pulseBlip:Destroy()
        self.pulseBlip = nil
    end
end

function PublicGrocery.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil
    local till <const> = clData.till and worldEditorMod.WorldObject.FromClientData(clData.till)

    return PublicGrocery.New(baseNode, npc, blip, till)
end
