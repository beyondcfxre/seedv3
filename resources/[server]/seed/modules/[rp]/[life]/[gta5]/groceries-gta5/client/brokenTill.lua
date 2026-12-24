--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local netEventMod = Modules.Get("net-event")

local PublicGrocery = m.PublicGrocery

local TILL_MODELS <const> = {
    `prop_till_01`,
    `prop_till_02`,
    `prop_till_03`,
}
local TILL_SEARCH_RADIUS <const> = 2.0

function PublicGrocery:GetTill()
    if self.till then
        return self.till.objectHandle
    end

    local clerkCoords <const> = self.npc.coords.xyz

    for _, model in ipairs(TILL_MODELS) do
        local till <const> = GetClosestObjectOfType(clerkCoords.x, clerkCoords.y, clerkCoords.z, TILL_SEARCH_RADIUS, model, false, false, false)

        if till ~= 0 then
            return till
        end
    end
end

function PublicGrocery:GetTillCoords()
    return GetEntityCoords(self:GetTill())
end

local TILL_LIFTS <const> = {
    [`prop_till_01`] = 0.0,
    [`prop_till_02`] = 0.058,
    [`prop_till_03`] = 0.122,
}

function m.GetTillLift(till)
    return TILL_LIFTS[GetEntityModel(till)]
end

local CASH_PILE_MODEL <const> = `prop_anim_cash_pile_01`
local TILL_DRAWER_BONE <const> = "p_till_01_s_drawer"
local CASH_PILE_OFFSETS <const> = {
    vec3(0.1225, 0.08, -0.018),
    vec3(0.042, 0.08, -0.018),
    vec3(0.1225, 0.2257, -0.018),
    vec3(-0.038, 0.08, -0.018),
    vec3(0.042, 0.2257, -0.018),
    vec3(-0.038, 0.2257, -0.018),
    vec3(-0.122, 0.08, -0.018),
    vec3(-0.122, 0.2257, -0.018),
}

local function fillDrawer(object)
    local drawerBone <const> = GetEntityBoneIndexByName(object, TILL_DRAWER_BONE)
    local piles <const> = {}

    for i, offset in ipairs(CASH_PILE_OFFSETS) do
        local pile <const> = CreateObjectNoOffset(CASH_PILE_MODEL, 0.0, 0.0, 0.0, false, false, false)

        AttachEntityToEntity(
            pile, object, drawerBone,
            offset.x, offset.y, offset.z,
            0.0, 0.0, 0.0,
            false, false, false, false,
            rageE.EulerRotOrder.YXZ, true
        )

        piles[i] = pile
    end

    return piles
end

local TILL_HIDE_RADIUS <const> = 0.3

local function removeBrokenTill(brokenTill)
    local coords <const> = brokenTill.coords

    for _, pile in ipairs(brokenTill.piles) do
        DeleteEntity(pile)
    end

    DeleteObject(brokenTill.object)
    brokenTill.freePose()
    RemoveModelHide(coords.x, coords.y, coords.z, TILL_HIDE_RADIUS, brokenTill.model, false)
end

local BROKEN_TILL_MODEL <const> = `p_till_01_s`
local BROKEN_TILL_POSE <const> = {
    dict = "mp_am_hold_up",
    name = "holdup_victim_20s_till",
    openingPhase = 0.45,
    phase = 0.5,
}

function PublicGrocery:BreakTill(isEmpty, isOpen)
    local till <const> = not self.brokenTill and self:GetTill()

    if not till then
        return
    end

    local model <const> = GetEntityModel(till)
    local coords <const> = GetEntityCoords(till)
    local rotation <const> = GetEntityRotation(till, rageE.EulerRotOrder.YXZ)
    local brokenCoords <const> = GetOffsetFromEntityInWorldCoords(till, 0.0, 0.0, m.GetTillLift(till))
    local brokenTill <const> = {
        coords = coords,
        model = model,
        piles = {},
    }

    self.brokenTill = brokenTill

    local freeModel <const> = GAME.RequestModel(BROKEN_TILL_MODEL)
    local freePileModel <const> = GAME.RequestModel(CASH_PILE_MODEL)
    local freePose <const> = GAME.RequestAnimDict(BROKEN_TILL_POSE.dict)
    local object <const> = CreateObjectNoOffset(BROKEN_TILL_MODEL, brokenCoords.x, brokenCoords.y, brokenCoords.z, false, false, false)

    SetEntityRotation(object, rotation.x, rotation.y, rotation.z, rageE.EulerRotOrder.YXZ, false)
    FreezeEntityPosition(object, true)
    PlayEntityAnim(
        object,
        BROKEN_TILL_POSE.name, BROKEN_TILL_POSE.dict,
        rageE.BlendSpeed.INSTANT_BLEND_IN,
        false, true, false,
        isOpen and BROKEN_TILL_POSE.phase or BROKEN_TILL_POSE.openingPhase, 0
    )

    if isOpen then
        SetEntityAnimSpeed(object, BROKEN_TILL_POSE.dict, BROKEN_TILL_POSE.name, 0.0)
    else
        m:Thread(function()
            while GetEntityAnimCurrentTime(object, BROKEN_TILL_POSE.dict, BROKEN_TILL_POSE.name) < BROKEN_TILL_POSE.phase do
                if not DoesEntityExist(object) then
                    return
                end

                Wait(0)
            end

            SetEntityAnimSpeed(object, BROKEN_TILL_POSE.dict, BROKEN_TILL_POSE.name, 0.0)
        end)
    end

    brokenTill.object = object
    brokenTill.freePose = freePose
    brokenTill.piles = not isEmpty and fillDrawer(object) or {}

    freeModel()
    freePileModel()

    CreateModelHide(coords.x, coords.y, coords.z, TILL_HIDE_RADIUS, model, true)

    if self.brokenTill ~= brokenTill then
        removeBrokenTill(brokenTill)
    end
end

function PublicGrocery:EmptyTill()
    local brokenTill <const> = self.brokenTill

    if not brokenTill then
        return
    end

    for _, pile in ipairs(brokenTill.piles) do
        DeleteEntity(pile)
    end

    brokenTill.piles = {}
end

function PublicGrocery:DropHammer(hammer)
    if self.droppedHammer then
        DeleteEntity(self.droppedHammer)
    end

    self.droppedHammer = hammer
end

function PublicGrocery:RepairTill()
    local brokenTill <const> = self.brokenTill

    if self.droppedHammer then
        DeleteEntity(self.droppedHammer)

        self.droppedHammer = nil
    end

    if not brokenTill then
        return
    end

    self.brokenTill = nil

    if brokenTill.object then
        removeBrokenTill(brokenTill)
    end
end

netEventMod:OnNet("groceries:tillBroken", function(groceryId)
    m.GetGroceryById(groceryId):BreakTill()
end)

netEventMod:OnNet("groceries:tillEmptied", function(groceryId)
    m.GetGroceryById(groceryId):EmptyTill()
end)
