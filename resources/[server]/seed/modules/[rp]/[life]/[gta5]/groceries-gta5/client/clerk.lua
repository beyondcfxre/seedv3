--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local npcsMod = Modules.Get("npcs")

local PublicGrocery = m.PublicGrocery

local CLERK_VOICES <const> = {
    "MP_M_SHOPKEEP_01_PAKISTANI_MINI_01",
    "MP_M_SHOPKEEP_01_LATINO_MINI_01",
    "MP_M_SHOPKEEP_01_CHINESE_MINI_01",
}

function PublicGrocery:PlayClerkSpeech(speech)
    local ped <const> = self.npc.pedHandle

    if not ped or not DoesEntityExist(ped) then
        return
    end

    local voice <const> = CLERK_VOICES[GetHashKey(tostring(self.id)) % #CLERK_VOICES + 1]

    PlayPedAmbientSpeechWithVoiceNative(ped, speech, voice, "SPEECH_PARAMS_FORCE", false)
end

function PublicGrocery:ResetClerk()
    local ped <const> = self.npc.pedHandle
    local coords <const> = self.npc.coords

    self.clerkActionId = nil

    if not ped or not DoesEntityExist(ped) then
        return
    end

    if IsPedDeadOrDying(ped, true) then
        ResurrectPed(ped)
        SetEntityHealth(ped, GetEntityMaxHealth(ped))
    end

    SetEntityInvincible(ped, true)
    SetPedCanBeTargetted(ped, false)
    ClearPedTasksImmediately(ped)
    ClearFacialIdleAnimOverride(ped)
    RemoveAllPedWeapons(ped, true)
    SetEntityVisible(ped, true, false)
    SetEntityCollision(ped, true, true)
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, false)
    SetEntityHeading(ped, self.npc.heading)
    FreezeEntityPosition(ped, true)
end

local function hideClerk(ped)
    ClearPedTasksImmediately(ped)
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    FreezeEntityPosition(ped, true)
end

local ClerkActionIID = IID.NewFactory()

local CLERK_FLEE_DISTANCE <const> = 100.0
local CLERK_FLEE_DURATION <const> = 10000

local function makeClerkFlee(grocery, ped)
    local actionId <const> = ClerkActionIID:NextId()
    local coords <const> = GetEntityCoords(ped)

    SetEntityInvincible(ped, true)
    SetPedCanBeTargetted(ped, false)
    FreezeEntityPosition(ped, false)
    ClearPedTasks(ped)
    TaskSmartFleeCoord(ped, coords.x, coords.y, coords.z, CLERK_FLEE_DISTANCE, -1, false, false)
    SetPedKeepTask(ped, true)

    grocery.clerkActionId = actionId

    grocery:PlayClerkSpeech("SCREAM_PANIC")

    SEED.SetTimeout(CLERK_FLEE_DURATION, function()
        if grocery.clerkActionId == actionId and DoesEntityExist(ped) then
            hideClerk(ped)
        end
    end)
end

local CLERK_AMMO <const> = 250
local CLERK_ATTACK_ACCURACY <const> = 25
local CLERK_DEFENSIVE_RADIUS <const> = 1.0

local function makeClerkAttack(grocery, ped)
    local robber <const> = GetPlayerFromServerId(grocery.robberSrc)
    local coords <const> = GetEntityCoords(ped)

    SetEntityInvincible(ped, false)
    SetPedCanBeTargetted(ped, true)
    SetPedDropsWeaponsWhenDead(ped, false)
    FreezeEntityPosition(ped, false)
    ClearPedTasks(ped)
    GiveWeaponToPed(ped, GetHashKey(grocery.clerkWeapon), CLERK_AMMO, false, true)
    SetPedAccuracy(ped, CLERK_ATTACK_ACCURACY)
    SetPedCombatAttributes(ped, rageE.CombatAttribute.CAN_FIGHT_ARMED_PEDS_WHEN_NOT_ARMED, true)

    SetPedCombatMovement(ped, rageE.CombatMovement.STATIONARY)
    SetPedSphereDefensiveArea(ped, coords.x, coords.y, coords.z, CLERK_DEFENSIVE_RADIUS, false, false)

    if robber ~= -1 then
        TaskCombatPed(ped, GetPlayerPed(robber), rageE.CombatPedFlags.NONE, rageE.ThreatResponseFlags.CAN_FIGHT_ARMED_PEDS_WHEN_NOT_ARMED)
        SetPedKeepTask(ped, true)
    end

    grocery.clerkActionId = ClerkActionIID:NextId()

    grocery:PlayClerkSpeech("SHOP_BRAVE")
end

local function makeShuffledPicker(speeches)
    local deck <const> = {}
    local last

    return function()
        if #deck == 0 then
            for i = 1, #speeches do
                table.insert(deck, math.random(i), speeches[i])
            end

            if deck[#deck] == last then
                deck[1], deck[#deck] = deck[#deck], deck[1]
            end
        end

        last = table.remove(deck)

        return last
    end
end

local SCARED_SPEECHES <const> = {
    "SHOP_HURRYING",
    "SHOP_SCARED_START",
    "SHOP_NO_COPS",
    "SHOP_THREATENED",
    "GENERIC_FRIGHTENED_MED",
    "GENERIC_FRIGHTENED_HIGH",
}
local SCARED_SPEECH_INTERVAL <const> = 7000

local function playScaredSpeeches(grocery, actionId, isLate)
    local pickScared <const> = makeShuffledPicker(SCARED_SPEECHES)

    m:Thread(function()
        if not isLate then
            grocery:PlayClerkSpeech("SHOP_SCARED_START")
        end

        Wait(SCARED_SPEECH_INTERVAL)

        while grocery.clerkActionId == actionId do
            grocery:PlayClerkSpeech(pickScared())

            Wait(SCARED_SPEECH_INTERVAL)
        end
    end)
end

local CLERK_STEP_ASIDE <const> = 1.0
local COUNTER_END_PROBE <const> = 4.0

local function getCounterEndDistance(from, to)
    local probe <const> = StartExpensiveSynchronousShapeTestLosProbe(
        from.x, from.y, from.z,
        to.x, to.y, to.z,
        rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectObjects,
        0, rageE.TraceOptionFlags.OptionDefault
    )
    local _, hit <const>, hitCoords <const> = GetShapeTestResult(probe)

    return hit and #(hitCoords - from) or COUNTER_END_PROBE
end

local function getCowerCoords(grocery)
    local clerkCoords <const> = grocery.npc.coords.xyz
    local right <const> = Utils.Math.RotateVector(vec3(1.0, 0.0, 0.0), grocery.npc.heading)
    local rightEnd <const> = getCounterEndDistance(clerkCoords, clerkCoords + right * COUNTER_END_PROBE)
    local leftEnd <const> = getCounterEndDistance(clerkCoords, clerkCoords - right * COUNTER_END_PROBE)
    local side <const> = leftEnd <= rightEnd and -1.0 or 1.0

    return clerkCoords + right * side * CLERK_STEP_ASIDE
end

local function isHoldUpRunning(grocery, actionId, ped)
    return grocery.clerkActionId == actionId and DoesEntityExist(ped)
end

local MALE_COWER_ANIM <const> = {
    dict = "amb@code_human_cower@male@base",
    name = "base",
    flag = rageE.AF.LOOPING,
}
local FEMALE_COWER_ANIM <const> = {
    dict = "amb@code_human_cower@female@base",
    name = "base",
    flag = rageE.AF.LOOPING,
}
local CLERK_SCARED_FACE <const> = "mood_stressed_1"
local CLERK_STEP_SPEED <const> = 2.0
local CLERK_STEP_TIMEOUT <const> = 1200
local CLERK_STEP_TOLERANCE <const> = 0.1

local function playHoldUp(grocery, ped, isLate)
    local actionId <const> = ClerkActionIID:NextId()
    local cowerCoords <const> = getCowerCoords(grocery)

    grocery.clerkActionId = actionId

    SetFacialIdleAnimOverride(ped, CLERK_SCARED_FACE, nil)

    playScaredSpeeches(grocery, actionId, isLate)

    m:Thread(function()
        FreezeEntityPosition(ped, false)

        if isLate then
            SetEntityCoords(ped, cowerCoords.x, cowerCoords.y, cowerCoords.z, false, false, false, false)
        else
            local stepUntil <const> = GetGameTimer() + CLERK_STEP_TIMEOUT

            TaskGoStraightToCoord(ped, cowerCoords.x, cowerCoords.y, cowerCoords.z, CLERK_STEP_SPEED, CLERK_STEP_TIMEOUT, grocery.npc.heading, CLERK_STEP_TOLERANCE)

            while isHoldUpRunning(grocery, actionId, ped) and GetGameTimer() < stepUntil and #(GetEntityCoords(ped).xy - cowerCoords.xy) > CLERK_STEP_TOLERANCE do
                Wait(50)
            end
        end

        if not isHoldUpRunning(grocery, actionId, ped) then
            return
        end

        SetEntityHeading(ped, grocery.npc.heading)
        npcsMod.PlayNpcAnimation(ped, IsPedMale(ped) and MALE_COWER_ANIM or FEMALE_COWER_ANIM)
        FreezeEntityPosition(ped, true)
    end)
end

local IDLE_ANIM <const> = {
    dict = "random@shop_gunstore",
    name = "_idle",
    flag = rageE.AF.LOOPING,
}

function PublicGrocery:UpdateAnimation(isLate)
    local ped <const> = self.npc.pedHandle
    local state <const> = self.clerkState

    if not ped or not DoesEntityExist(ped) then
        return
    end

    if state ~= m.ClerkStates.IDLE then
        self:SplitProps()
    end

    if state == m.ClerkStates.HELD_UP then
        if not self.clerkActionId then
            playHoldUp(self, ped, isLate)
        end

        return
    end

    if state == m.ClerkStates.ATTACKING then
        makeClerkAttack(self, ped)

        return
    end

    if state == m.ClerkStates.DEAD then
        self.clerkActionId = nil

        SetEntityInvincible(ped, false)
        FreezeEntityPosition(ped, false)
        SetEntityHealth(ped, 0)

        return
    end

    if state == m.ClerkStates.FLED then
        self.clerkActionId = nil

        if isLate then
            hideClerk(ped)
        else
            makeClerkFlee(self, ped)
        end

        return
    end

    self:ResetClerk()
    npcsMod.PlayNpcAnimation(ped, IDLE_ANIM)
end

local worldEditorMod = Modules.Get("world-editor")

AddEventHandler("entityDamaged", function(victim, culprit)
    if culprit ~= CPlayer().Ped or not IsPedDeadOrDying(victim, true) then
        return
    end

    for _, grocery in pairs(worldEditorMod.GetNodeManager("groceries"):GetAllNodes()) do
        if grocery.npc.pedHandle == victim and grocery.clerkState == m.ClerkStates.ATTACKING then
            m:EmitServer("clerkKilled", grocery.id)

            return
        end
    end
end)
