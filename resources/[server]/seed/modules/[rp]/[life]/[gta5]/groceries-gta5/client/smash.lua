--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("groceries-gta5")

local ui = Modules.Get("ui")

local netEventMod = Modules.Get("net-event")

local PublicGrocery = m.PublicGrocery

local SMASH_HIT_OFFSET <const> = vec3(0.21, 1.03, 0.0)

local PED_RADIUS <const> = 0.25
local PED_ROOM_UNDER <const> = 0.6
local PED_ROOM_OVER <const> = 0.7

local function hasRoomToStand(coords)
    local sweep <const> = StartShapeTestSweptSphere(
        coords.x, coords.y, coords.z - PED_ROOM_UNDER,
        coords.x, coords.y, coords.z + PED_ROOM_OVER,
        PED_RADIUS,
        rageE.TraceFlags.IntersectWorld | rageE.TraceFlags.IntersectPeds | rageE.TraceFlags.IntersectObjects,
        CPlayer().Ped, rageE.TraceOptionFlags.OptionDefault
    )
    local _, hit <const> = GetShapeTestResult(sweep)

    return not hit
end

local SMASH_TURN_STEP <const> = 5.0
local SMASH_TURN_MAX <const> = 90.0
local SMASH_TURN_SIDES <const> = { -1.0, 1.0 }

function m.GetSmashStart(grocery, heading)
    local tillCoords <const> = grocery:GetTillCoords()
    local pedZ <const> = CPlayer().Coords.z

    for turn = 0.0, SMASH_TURN_MAX, SMASH_TURN_STEP do
        for _, side in ipairs(SMASH_TURN_SIDES) do
            local turned <const> = heading + turn * side
            local coords <const> = tillCoords - Utils.Math.RotateVector(SMASH_HIT_OFFSET, turned)

            if hasRoomToStand(vec3(coords.x, coords.y, pedZ)) then
                return coords, turned
            end
        end
    end

    return tillCoords - Utils.Math.RotateVector(SMASH_HIT_OFFSET, heading), heading
end

local SMASH_FX_ASSET <const> = "core"
local SMASH_HIT_FX <const> = "bul_carmetal"
local SMASH_BREAK_FX <const> = "ent_dst_elec_crackle"
local SMASH_SOUND_RANGE <const> = 30
local SMASH_HIT_SOUND <const> = {
    name = "Drill_Pin_Break",
    set = "DLC_HEIST_FLEECA_SOUNDSET",
}
local SMASH_BREAK_SOUND <const> = {
    name = "Gate_Lock_Break",
    set = "DLC_HEISTS_ORNATE_BANK_FINALE_SOUNDS",
}
local SMASH_IMPACTS <const> = {
    [m.StrikeKinds.HIT] = {
        effects = { SMASH_HIT_FX },
        sounds = { SMASH_HIT_SOUND },
    },
    [m.StrikeKinds.SMASH] = {
        effects = { SMASH_HIT_FX, SMASH_BREAK_FX },
        sounds = { SMASH_HIT_SOUND, SMASH_BREAK_SOUND },
    },
    [m.StrikeKinds.MISS] = {
        effects = {},
        sounds = {},
    },
}
local SMASH_FX_KEEP <const> = 3000

local function playTillImpact(grocery, coords, kind)
    local impact <const> = SMASH_IMPACTS[kind]
    local freeFx <const> = GAME.RequestNamedPtfxAsset(SMASH_FX_ASSET)

    for _, fx in ipairs(impact.effects) do
        UseParticleFxAsset(SMASH_FX_ASSET)
        StartParticleFxNonLoopedAtCoord(fx, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 1.0, false, false, false)
    end

    for _, sound in ipairs(impact.sounds) do
        PlaySoundFromCoord(-1, sound.name, coords.x, coords.y, coords.z, sound.set, false, SMASH_SOUND_RANGE, false)
    end

    if kind == m.StrikeKinds.SMASH then
        grocery:BreakTill()
    end

    Wait(SMASH_FX_KEEP)

    freeFx()
end

local HAMMER_HOLSTER_ANIM <const> = {
    dict = "weapons@holster_2h",
    draw = "unholster",
    away = "holster",
}
local SMASH_TIMEOUT <const> = 2000

local function playHolsterClip(ped, name, untilPhase)
    local stopAt <const> = GetGameTimer() + SMASH_TIMEOUT

    TaskPlayAnim(
        ped,
        HAMMER_HOLSTER_ANIM.dict, name,
        rageE.BlendSpeed.NORMAL_BLEND_IN, rageE.BlendSpeed.NORMAL_BLEND_OUT,
        -1, rageE.AF.DEFAULT,
        0.0, false, false, false
    )

    while GetEntityAnimCurrentTime(ped, HAMMER_HOLSTER_ANIM.dict, name) < untilPhase and GetGameTimer() < stopAt do
        Wait(0)
    end
end

local SMASH_ANIM <const> = {
    dict = "melee@large_wpn@streamed_core",
    name = "car_down_attack",
}
local SMASH_RAISED_PHASE <const> = 0.07
local SMASH_RAISED_TOLERANCE <const> = 0.005

local function holdHammerUp(ped, blendIn)
    local stopAt <const> = GetGameTimer() + SMASH_TIMEOUT

    TaskPlayAnim(
        ped,
        SMASH_ANIM.dict, SMASH_ANIM.name,
        blendIn, rageE.BlendSpeed.SLOW_BLEND_OUT,
        -1, rageE.AF.DEFAULT,
        SMASH_RAISED_PHASE, false, false, false
    )

    repeat
        SetEntityAnimSpeed(ped, SMASH_ANIM.dict, SMASH_ANIM.name, 0.0)

        Wait(0)
    until math.abs(GetEntityAnimCurrentTime(ped, SMASH_ANIM.dict, SMASH_ANIM.name) - SMASH_RAISED_PHASE) < SMASH_RAISED_TOLERANCE
        or GetGameTimer() >= stopAt

    SetEntityAnimSpeed(ped, SMASH_ANIM.dict, SMASH_ANIM.name, 0.0)
end

local isStriking = false
local swayStartedAt = 0

local SMASH_HIT_PHASE <const> = 0.3585
local SMASH_MISS_PHASE <const> = 0.345
local SMASH_SHAKE <const> = "SMALL_EXPLOSION_SHAKE"
local SMASH_SHAKE_AMPLITUDE <const> = 0.05
local HAMMER_HEAD_OFFSET <const> = vec3(0.0, 0.0, 0.8)

local function playStrike(grocery, hammer, kind)
    local ped <const> = CPlayer().Ped
    local isMiss <const> = kind == m.StrikeKinds.MISS
    local stopAt <const> = GetGameTimer() + SMASH_TIMEOUT
    local stopPhase <const> = isMiss and SMASH_MISS_PHASE or SMASH_HIT_PHASE

    isStriking = true

    SetEntityAnimSpeed(ped, SMASH_ANIM.dict, SMASH_ANIM.name, 1.0)

    while GetEntityAnimCurrentTime(ped, SMASH_ANIM.dict, SMASH_ANIM.name) < stopPhase and GetGameTimer() < stopAt do
        Wait(0)
    end

    if isMiss then
        SetEntityAnimSpeed(ped, SMASH_ANIM.dict, SMASH_ANIM.name, 0.0)
        SetEntityAnimCurrentTime(ped, SMASH_ANIM.dict, SMASH_ANIM.name, SMASH_MISS_PHASE)
    end

    local head <const> = GetOffsetFromEntityInWorldCoords(hammer, HAMMER_HEAD_OFFSET.x, HAMMER_HEAD_OFFSET.y, HAMMER_HEAD_OFFSET.z)

    m:EmitServer("tillStrike", grocery.id, kind, head)

    if not isMiss then
        ShakeGameplayCam(SMASH_SHAKE, SMASH_SHAKE_AMPLITUDE)
    end

    holdHammerUp(ped, rageE.BlendSpeed.WALK_BLEND_IN)

    isStriking = false
    swayStartedAt = GetGameTimer()

    playTillImpact(grocery, head, kind)
end

local function sendTillGame(data)
    ui.vueUi:SendMessage({
        action = "setInterfaceData",
        interfaceId = "tillGame",
        data = data,
    })
end

local gameEnd = nil
local gameGrocery = nil
local gameHammer = 0
local hits = 0
local misses = 0

function m.StopTillGame()
    local ended <const> = gameEnd

    if not ended then
        return
    end

    gameEnd = nil

    ended:resolve()
end

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        if not gameEnd then
            return
        end

        if data.action == "till_strike" then
            local isHit <const> = data.isHit == true

            cb("ok")

            if isHit then
                hits = hits + 1
            else
                misses = misses + 1
            end

            local kind <const> = not isHit and m.StrikeKinds.MISS or hits == m.TillHitsNeeded and m.StrikeKinds.SMASH or m.StrikeKinds.HIT
            local grocery <const> = gameGrocery
            local hammer <const> = gameHammer

            m:Thread(function()
                playStrike(grocery, hammer, kind)
            end)
        elseif data.action == "till_done" then
            cb("ok")
            m.StopTillGame()
        end
    end)
end)

function m.SpawnLocalObject(model)
    local freeModel <const> = GAME.RequestModel(model)
    local object <const> = CreateObjectNoOffset(model, 0.0, 0.0, 0.0, false, false, false)

    freeModel()

    return object
end

local HAMMER_MODEL <const> = `prop_tool_sledgeham`
local HAMMER_GRIP_OFFSET <const> = vec3(-0.007, -0.26, -0.062)
local HAMMER_GRIP_ROTATION <const> = vec3(-104.6, -146.3, -156.5)
local HAMMER_DRAWN_PHASE <const> = 0.6
local HAMMER_DROP_PHASE <const> = 0.5
local SMASH_SWAY_PHASE <const> = 0.008
local SMASH_SWAY_PERIOD <const> = 2400

local function spawnHammerInHand(ped)
    local hammer <const> = m.SpawnLocalObject(HAMMER_MODEL)

    AttachEntityToEntity(
        hammer, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand),
        HAMMER_GRIP_OFFSET.x, HAMMER_GRIP_OFFSET.y, HAMMER_GRIP_OFFSET.z,
        HAMMER_GRIP_ROTATION.x, HAMMER_GRIP_ROTATION.y, HAMMER_GRIP_ROTATION.z,
        false, false, false, false,
        rageE.EulerRotOrder.YXZ, true
    )

    return hammer
end

function PublicGrocery:SetSmasher(robberSrc)
    if self.smasherHammer then
        DetachEntity(self.smasherHammer, true, true)
        ActivatePhysics(self.smasherHammer)
        self:DropHammer(self.smasherHammer)

        self.smasherHammer = nil
    end

    local robber <const> = robberSrc and GetPlayerFromServerId(robberSrc)

    if not robber or robber == -1 or robber == CPlayer().ID then
        return
    end

    self.smasherHammer = spawnHammerInHand(GetPlayerPed(robber))
end

netEventMod:OnNet("groceries:tillSmasher", function(groceryId, robberSrc)
    m.GetGroceryById(groceryId):SetSmasher(robberSrc)
end)

function m.PlayTillGame(grocery)
    local ped <const> = CPlayer().Ped
    local ended <const> = promise.new()
    local freeSmashDict <const> = GAME.RequestAnimDict(SMASH_ANIM.dict)
    local freeHolsterDict <const> = GAME.RequestAnimDict(HAMMER_HOLSTER_ANIM.dict)
    local hammer <const> = spawnHammerInHand(ped)
    local gameData <const> = {
        visible = true,
        strikes = m.TillHitsNeeded,
        misses = m.TillMaxMisses,
    }

    playHolsterClip(ped, HAMMER_HOLSTER_ANIM.draw, HAMMER_DRAWN_PHASE)
    holdHammerUp(ped, rageE.BlendSpeed.NORMAL_BLEND_IN)

    isStriking = false
    swayStartedAt = GetGameTimer()
    gameEnd = ended
    gameGrocery = grocery
    gameHammer = hammer
    hits = 0
    misses = 0

    ui.vueUi:Focus(false, true)
    sendTillGame(gameData)

    m:Thread(function()
        while gameEnd == ended do
            DisableAllControlActions(0)
            EnableControlAction(0, rageE.Controls.INPUT_LOOK_LR, true)
            EnableControlAction(0, rageE.Controls.INPUT_LOOK_UD, true)

            if not isStriking then
                local sway <const> = math.sin((GetGameTimer() - swayStartedAt) / SMASH_SWAY_PERIOD * 2 * math.pi)

                SetEntityAnimCurrentTime(ped, SMASH_ANIM.dict, SMASH_ANIM.name, SMASH_RAISED_PHASE + SMASH_SWAY_PHASE * sway)
            end

            Wait(0)
        end
    end)

    Citizen.Await(ended)

    sendTillGame({ visible = false })
    ui.vueUi:Unfocus()
    playHolsterClip(ped, HAMMER_HOLSTER_ANIM.away, HAMMER_DROP_PHASE)
    DetachEntity(hammer, true, true)
    ActivatePhysics(hammer)
    grocery:DropHammer(hammer)
    freeSmashDict()
    freeHolsterDict()

    return m.currentRobbingGroceryId ~= nil and hits >= m.TillHitsNeeded and misses < m.TillMaxMisses
end

netEventMod:OnNet("groceries:tillStrike", function(groceryId, kind, coords)
    if m.currentRobbingGroceryId == groceryId then
        return
    end

    m:Thread(function()
        playTillImpact(m.GetGroceryById(groceryId), coords, kind)
    end)
end)
