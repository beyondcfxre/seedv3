--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle')

local CFG = m:CFG()

local target = Modules.Get('target')

local items = Modules.Get('items')

local peds = Modules.Get('peds')

local FLIP <const> = CFG.Flip

local FORBIDDEN_CLASSES <const> = CFG.Push.ForbiddenClasses

local FLIP_LABEL <const> = i18n("vehicle_flip_target")

local ANIM_DICT <const> = 'missfinale_c2ig_11'
local ANIM_MALE <const> = 'pushcar_offcliff_m'
local ANIM_FEMALE <const> = 'pushcar_offcliff_f'
local ANIM_FLAGS <const> = 35
local TURN_DURATION <const> = 1000

local BLOCKED_CONTROLS <const> = { 21, 22, 23, 24, 25, 30, 31, 32, 33, 34, 35, 37, 140, 141, 142, 143, 257, 263, 264 }

local SCAN_MS <const> = 500
local SCAN_RANGE <const> = FLIP.HintDistance + 2.0

local CHECK_MS <const> = 250

local ABANDON_DISTANCE <const> = FLIP.PromptDistance + 1.0

local SETTLED_SPEED <const> = 1.0

local ANSWER_WAIT <const> = 2000

local targets = {}

local flipping = false

local revoked = nil

local function isPlayerFree()
    local Player = CPlayer()
    local ped = Player.Ped

    return Player.OnFoot and not Player.Dead and not Player.InVehicle and not Player.KnockedOut and not IsPedRagdoll(ped) and not (items ~= nil and items.IsPlayerCuffed()) and not (peds ~= nil and peds.AttachInfos.isHolder)
end

local function isStillPossible(vehicle)
    return isPlayerFree()
        and DoesEntityExist(vehicle)
        and m.IsFlipped(vehicle)
        and #(CPlayer().Coords - GetEntityCoords(vehicle)) <= ABANDON_DISTANCE
end

local function runFlip(vehicle)
    local ped = CPlayer().Ped
    local animDict = ANIM_DICT
    local anim = IsPedMale(ped) and ANIM_MALE or ANIM_FEMALE
    local animFlags = ANIM_FLAGS
    local freeAnimDict <const> = GAME.RequestAnimDict(animDict)

    local progressBar = SEED.Classes.ProgressBar(i18n("vehicle_flip_progress"), FLIP.Duration, { cancelable = true })
    if not progressBar then
        freeAnimDict()
        flipping = false
        m:EmitServer('vehicle:cancelFlip')
        return
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    TaskTurnPedToFaceEntity(ped, vehicle, TURN_DURATION)
    local animStartsAt = GetGameTimer() + TURN_DURATION

    local finishAt = GetGameTimer() + FLIP.Duration
    local nextCheck = 0
    local interrupted = nil

    progressBar:on('cancel', function()
        interrupted = i18n("vehicle_flip_cancelled")
    end)

    while GetGameTimer() < finishAt do
        for i = 1, #BLOCKED_CONTROLS do
            DisableControlAction(0, BLOCKED_CONTROLS[i], true)
        end

        local now = GetGameTimer()

        if revoked then
            interrupted = revoked
        elseif now >= nextCheck then
            nextCheck = now + CHECK_MS

            if not isStillPossible(vehicle) then
                interrupted = '~r~Retournement interrompu.'
            elseif now >= animStartsAt and not IsEntityPlayingAnim(ped, animDict, anim, 3) then
                TaskPlayAnim(ped, animDict, anim, 4.0, -4.0, -1, animFlags, 0.0, false, false, false)
            end
        end

        if interrupted then
            break
        end

        Wait(0)
    end

    progressBar:Cancel()
    StopAnimTask(ped, animDict, anim, 2.0)
    ClearPedTasks(ped)
    freeAnimDict()
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

    local wasRevoked = revoked ~= nil

    revoked = nil
    flipping = false

    if not interrupted then
        m:EmitServer('vehicle:finishFlip')
        return
    end

    if type(interrupted) == 'string' then
        GAME.Notification(interrupted)
    end

    if not wasRevoked then
        m:EmitServer('vehicle:cancelFlip')
    end
end

local function startFlip(vehicle)
    m:EmitServerCb('vehicle:startFlip', function(err)
        if err then
            GAME.Notification(type(err) == 'string' and err or i18n("vehicle_flip_cannot"))
            return
        end

        flipping = true
        revoked = nil

        m:ThreadNow(function()
            runFlip(vehicle)
        end)
    end, NetworkGetNetworkIdFromEntity(vehicle))
end

m:OnNet('vehicle:flipRevoked', function(reason)
    if flipping then
        revoked = reason or true
    elseif reason then
        GAME.Notification(reason)
    end
end)

local function makeTarget(vehicle)
    local flipTarget = target.Entity(vehicle, {
        mode = 'prompt',
        distance = FLIP.PromptDistance,
        hintDistance = FLIP.HintDistance
    })

    flipTarget:AddOption(FLIP_LABEL, 'rotate-cw')
        :ShowWhen(function(ctx)
            return isPlayerFree() and not IsEntityOnFire(ctx.entity) and GetEntitySpeed(ctx.entity) < SETTLED_SPEED
        end)
        :UnlockWhen(function()
            if flipping then
                return false, i18n("vehicle_flip_in_progress")
            end

            return true
        end)
        :SetCooldown(ANSWER_WAIT)
        :on('select', function(ctx)
            startFlip(ctx.entity)
        end)

    return flipTarget
end

local function scan()
    local playerCoords <const> = CPlayer().Coords
    local vehicles <const> = m.GetStreamedVehicles()

    for i = 1, #vehicles do
        local vehicle <const> = vehicles[i]

        if not targets[vehicle] and DoesEntityExist(vehicle) and #(playerCoords - GetEntityCoords(vehicle)) < SCAN_RANGE then
            local model = GetEntityModel(vehicle)
            local isBike = IsThisModelABike(model) or IsThisModelABicycle(model)

            if not isBike and NetworkGetEntityIsNetworked(vehicle) and not FORBIDDEN_CLASSES[GetVehicleClass(vehicle)] and m.IsFlipped(vehicle) then
                targets[vehicle] = makeTarget(vehicle)
            end
        end
    end

    for vehicle, flipTarget in pairs(targets) do
        if not DoesEntityExist(vehicle) or #(playerCoords - GetEntityCoords(vehicle)) > SCAN_RANGE + 2.0 or not m.IsFlipped(vehicle) then
            flipTarget:Destroy()
            targets[vehicle] = nil
        end
    end
end

m:OnStart(function()
    m:Thread(function()
        while true do
            scan()
            Wait(SCAN_MS)
        end
    end)
end)

m:OnStop(function()
    for _, flipTarget in pairs(targets) do
        flipTarget:Destroy()
    end
end)
