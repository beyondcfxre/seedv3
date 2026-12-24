--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local target = Modules.Get("target")

local inventory = Modules.Get("inventory")

m.isOpeningTill = false
m.isTillOpened = false

local function awaitServerCb(eventName, ...)
    local answered <const> = promise.new()

    m:EmitServerCb(eventName, function(answer)
        answered:resolve(answer)
    end, ...)

    return Citizen.Await(answered)
end

local function waitWalkTask(ped, task, stopAt)
    while GetScriptTaskStatus(ped, task) ~= rageE.ScriptTaskStatus.FINISHED_TASK do
        if GetGameTimer() >= stopAt or not m.currentRobbingGroceryId then
            return false
        end

        Wait(0)
    end

    return true
end

local WALK_TIMEOUT <const> = 8000
local WALK_RADIUS <const> = 0.15
local WALK_SPEED <const> = 1.0
local WALK_SLIDE <const> = 0.5

local function walkBehindCounter(coords, heading)
    local ped <const> = CPlayer().Ped
    local stopAt <const> = GetGameTimer() + WALK_TIMEOUT

    TaskFollowNavMeshToCoord(ped, coords.x, coords.y, coords.z, WALK_SPEED, WALK_TIMEOUT, WALK_RADIUS, rageE.NavScriptFlags.DEFAULT, heading)

    if not waitWalkTask(ped, `SCRIPT_TASK_FOLLOW_NAV_MESH_TO_COORD`, stopAt) then
        return false
    end

    TaskGoStraightToCoord(ped, coords.x, coords.y, coords.z, WALK_SPEED, WALK_TIMEOUT, heading, WALK_SLIDE)

    return waitWalkTask(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`, stopAt) and #(GetEntityCoords(ped).xy - coords.xy) <= WALK_RADIUS
end

local function robTill(grocery)
    local sceneCoords <const>, sceneHeading <const>, startCoords <const>, startHeading <const> = m.GetBagScene(grocery)

    if not m.isTillOpened then
        local smashCoords <const>, smashHeading <const> = m.GetSmashStart(grocery, startHeading)

        if not walkBehindCounter(smashCoords, smashHeading) or not awaitServerCb("openTill", grocery.id) then
            return
        end

        inventory.ClearHand()

        local isBroken <const> = m.PlayTillGame(grocery)

        if not awaitServerCb("tillResult", grocery.id, isBroken) then
            if m.currentRobbingGroceryId then
                m.FailTillRobbery()
            end

            return
        end

        m.isTillOpened = true
    end

    if walkBehindCounter(startCoords, startHeading) and m.FillBag(grocery, sceneCoords, sceneHeading) then
        m:EmitServer("tillLooted", grocery.id)
    end
end

local TILL_PROMPT_RADIUS <const> = 0.4
local TILL_PROMPT_DISTANCE <const> = 2.0
local TILL_PROMPT_OFFSET <const> = vec3(0.0, 0.0, 0.15)

local tillPrompt = nil

function m.AddTillPrompt(grocery)
    local shape <const> = {
        coords = grocery:GetTillCoords(),
        radius = TILL_PROMPT_RADIUS,
    }
    local options <const> = {
        mode = "prompt",
        distance = TILL_PROMPT_DISTANCE,
        promptOffset = TILL_PROMPT_OFFSET,
    }

    local function onSelect()
        m:Thread(function()
            m.isOpeningTill = true

            robTill(grocery)

            m.isOpeningTill = false
        end)
    end

    tillPrompt = target.Sphere(shape, options)
    m.isTillOpened = false

    tillPrompt:AddOption(i18n("groceries_robbery_open_till_prompt"))
        :on("select", onSelect)
        :ShowWhen(function()
            return not m.isOpeningTill and not m.isTillOpened
        end)

    tillPrompt:AddOption(i18n("groceries_robbery_fill_bag_prompt"))
        :on("select", onSelect)
        :ShowWhen(function()
            return not m.isOpeningTill and m.isTillOpened
        end)
end

function m.RemoveTillPrompt()
    if tillPrompt then
        tillPrompt:Destroy()
        tillPrompt = nil
    end
end
