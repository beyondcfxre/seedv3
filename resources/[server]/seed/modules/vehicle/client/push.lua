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

local rageMenu = Modules.Get('rage-menu')

local items = Modules.Get('items')

local peds = Modules.Get('peds')

local PUSH <const> = CFG.Push

local PUSH_DICT <const> = 'missfinale_c2ig_11'
local PUSH_ANIM_MALE <const> = 'pushcar_offcliff_m'
local PUSH_ANIM_FEMALE <const> = 'pushcar_offcliff_f'
local PUSH_ANIM_FLAGS <const> = 35

local INPUT_SPRINT <const> = 21
local INPUT_JUMP <const> = 22
local INPUT_MOVE_LEFT <const> = 34
local INPUT_MOVE_RIGHT <const> = 35

local PUSH_LABEL <const> = i18n("vehicle_push_target")

local push = nil

local function getPushSide(vehicle)
    local playerCoords = CPlayer().Coords
    local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, playerCoords.x, playerCoords.y, playerCoords.z)

    local min, max = GetModelDimensions(GetEntityModel(vehicle))
    local halfLength = math.max(math.abs(min.y), math.abs(max.y))
    local halfWidth = math.max(math.abs(min.x), math.abs(max.x))

    if math.abs(offset.x) > halfWidth then
        return nil
    end

    if offset.y < -(halfLength - PUSH.BumperMargin) then
        return 'rear'
    end

    if offset.y > (halfLength - PUSH.BumperMargin) then
        return 'front'
    end

    return nil
end

local function getInterruption()
    local Player = CPlayer()
    local ped = Player.Ped

    if Player.Dead or IsEntityDead(ped) then
        return 'dead'
    end

    if Player.InVehicle then
        return 'invehicle'
    end

    if Player.KnockedOut or IsPedRagdoll(ped) then
        return 'ragdoll'
    end

    if items ~= nil and items.IsPlayerCuffed() then
        return 'cuffed'
    end

    if not push or not DoesEntityExist(push.vehicle) then
        return 'gone'
    end

    if not IsEntityAttachedToEntity(ped, push.vehicle) then
        return 'detached'
    end

    if IsEntityUpsidedown(push.vehicle) or IsEntityInAir(push.vehicle) then
        return 'upsidedown'
    end

    return nil
end

local function canStartPush(vehicle)
    if push then
        return false
    end

    local Player = CPlayer()
    local ped = Player.Ped

    if Player.Dead or not Player.OnFoot or Player.InVehicle or Player.KnockedOut then
        return false
    end

    if IsPedRagdoll(ped) or (items ~= nil and items.IsPlayerCuffed()) or (peds ~= nil and peds.AttachInfos.isHolder) then
        return false
    end

    if not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= rageE.EntityType.Vehicle then
        return false
    end

    if PUSH.ForbiddenClasses[GetVehicleClass(vehicle)] then
        return false
    end

    local pushedBy = Entity(vehicle).state.pushedBy
    if pushedBy and pushedBy ~= Player.ServerID then
        return false
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= 0 then
        return false
    end

    if IsEntityUpsidedown(vehicle) or not IsVehicleOnAllWheels(vehicle) or GetEntitySpeed(vehicle) > 1.0 then
        return false
    end

    return getPushSide(vehicle) ~= nil
end

local function stopPush(notifyServer, reason)
    if not push then
        return
    end

    local vehicle, anim, buttons = push.vehicle, push.anim, push.buttons
    push = nil

    buttons:Destroy()

    local ped = CPlayer().Ped
    DetachEntity(ped, true, false)
    StopAnimTask(ped, PUSH_DICT, anim, 1.0)
    ClearPedTasks(ped)

    if DoesEntityExist(vehicle) and NetworkHasControlOfEntity(vehicle) then
        SetVehicleSteeringAngle(vehicle, 0.0)
        SetVehicleForwardSpeed(vehicle, 0.0)
        SetVehicleBrake(vehicle, true)
    end

    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)

    if notifyServer then
        m:EmitServer('vehicle:stopPush')
    end

    if reason then
        GAME.Notification(reason)
    end
end

local function attachPusherToVehicle(vehicle, side)
    local ped = CPlayer().Ped
    local min, max = GetModelDimensions(GetEntityModel(vehicle))

    local isRear = side == 'rear'

    AttachEntityToEntity(
        ped, vehicle, 0,
        0.0,
        isRear and (min.y - 0.6) or (-min.y + 0.4),
        isRear and (min.z + 1.1) or (max.z / 2),
        0.0, 0.0, isRear and 0.0 or 180.0,
        false, false, false, true, 0, true
    )
end

local COMBAT_CONTROLS <const> = {
    rageE.Controls.INPUT_ATTACK,
    rageE.Controls.INPUT_ATTACK2,
    rageE.Controls.INPUT_AIM,
    rageE.Controls.INPUT_SELECT_WEAPON,
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT,
    rageE.Controls.INPUT_MELEE_ATTACK_HEAVY,
    rageE.Controls.INPUT_MELEE_ATTACK_ALTERNATE,
    rageE.Controls.INPUT_MELEE_ATTACK1,
    rageE.Controls.INPUT_MELEE_ATTACK2,
    rageE.Controls.INPUT_MELEE_BLOCK,
}

local function runPushThreads()
    local currentPush <const> = push

    m:ThreadNow(function()
        while push == currentPush do
            Wait(0)

            if push ~= currentPush then
                break
            end

            currentPush.buttons:Draw()

            local vehicle = currentPush.vehicle

            DisableControlAction(0, INPUT_SPRINT, true)
            DisableControlAction(0, INPUT_JUMP, true)
            DisableControlAction(0, INPUT_MOVE_LEFT, true)
            DisableControlAction(0, INPUT_MOVE_RIGHT, true)

            for _, control in ipairs(COMBAT_CONTROLS) do
                DisableControlAction(0, control, true)
            end

            DisablePlayerFiring(CPlayer().ID, true)

            if IsDisabledControlJustPressed(0, INPUT_JUMP) then
                stopPush(true)
                return
            end

            if not NetworkHasControlOfEntity(vehicle) then
                NetworkRequestControlOfEntity(vehicle)
                goto continue
            end

            SetVehicleEngineOn(vehicle, false, true, true)
            SetVehicleBrake(vehicle, false)
            SetVehicleForwardSpeed(vehicle, currentPush.speed)

            if IsDisabledControlPressed(0, INPUT_MOVE_LEFT) then
                SetVehicleSteeringAngle(vehicle, PUSH.SteeringAngle)
            elseif IsDisabledControlPressed(0, INPUT_MOVE_RIGHT) then
                SetVehicleSteeringAngle(vehicle, -PUSH.SteeringAngle)
            else
                SetVehicleSteeringAngle(vehicle, 0.0)
            end

            ::continue::
        end
    end)

    m:ThreadNow(function()
        while push == currentPush do
            local ped = CPlayer().Ped

            if getInterruption() then
                stopPush(true)
                return
            end

            if not IsEntityPlayingAnim(ped, PUSH_DICT, currentPush.anim, 3) then
                TaskPlayAnim(ped, PUSH_DICT, currentPush.anim, 1.5, 1.5, -1, PUSH_ANIM_FLAGS, 0.0, false, false, false)
            end

            Wait(250)
        end
    end)
end

local function startPush(vehicle)
    if not canStartPush(vehicle) then
        return
    end

    local side = getPushSide(vehicle)
    if not side then
        return
    end

    m:EmitServerCb('vehicle:startPush', function(err)
        if err then
            GAME.Notification(type(err) == 'string' and err or i18n("vehicle_push_cannot"))
            return
        end

        m:ThreadNow(function()
            local freeAnimDict = GAME.RequestAnimDict(PUSH_DICT)

            if push or not canStartPush(vehicle) then
                freeAnimDict()
                m:EmitServer('vehicle:stopPush')
                return
            end

            local ped = CPlayer().Ped
            local buttons <const> = rageMenu.InstructionalButton.New()
            buttons:Add(i18n("vehicle_push_steer_left"), INPUT_MOVE_LEFT)
            buttons:Add(i18n("vehicle_push_steer_right"), INPUT_MOVE_RIGHT)
            buttons:Add(i18n("vehicle_push_stop"), INPUT_JUMP)
            buttons:Refresh()
            buttons:Visible(true)

            push = {
                vehicle = vehicle,
                side = side,
                speed = side == 'rear' and PUSH.Speed or -PUSH.Speed,
                anim = IsPedMale(ped) and PUSH_ANIM_MALE or PUSH_ANIM_FEMALE,
                buttons = buttons
            }

            CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

            attachPusherToVehicle(vehicle, side)
            TaskPlayAnim(ped, PUSH_DICT, push.anim, 1.5, 1.5, -1, PUSH_ANIM_FLAGS, 0.0, false, false, false)
            freeAnimDict()

            runPushThreads()
        end)
    end, NetworkGetNetworkIdFromEntity(vehicle))
end

m:OnNet('vehicle:pushRevoked', function(reason)
    stopPush(false, reason)
end)

SEED.On('playerDied', function()
    stopPush(true)
end)

SEED.On('handcuffs:cuffed', function()
    stopPush(true)
end)

target.Vehicle({ distance = PUSH.MaxDistance })
    :AddOption(PUSH_LABEL, 'hand-helping')
    :ShowWhen(function(ctx)
        return canStartPush(ctx.entity)
    end)
    :on('select', function(ctx)
        startPush(ctx.entity)
    end)
