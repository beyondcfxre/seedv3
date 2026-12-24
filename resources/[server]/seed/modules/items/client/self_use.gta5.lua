--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

local inventory = Modules.Get('inventory')

local audio = Modules.Get('audio')

local BLOCKED_CONTROLS <const> = { 22, 23, 24, 25, 37, 140, 141, 142, 143, 257, 263, 264 }

local isUsing = false

local function canKeepActing()
    local player = CPlayer()

    return not player.Dead and player.OnFoot and not IsPedRagdoll(player.Ped) and not IsPedBeingStunned(player.Ped, 0) and not m.IsPlayerCuffed()
end

local function holdProp(ped, prop)
    local object = GAME.SpawnObject(prop.model, GetEntityCoords(ped))
    if not object or object == 0 then
        return nil
    end

    AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, prop.bone), prop.pos.x, prop.pos.y, prop.pos.z,
        prop.rot.x, prop.rot.y, prop.rot.z, true, true, false, true, 1, true)

    return object
end

function m.IsUsingOnSelf()
    return isUsing
end

local function runUse(opts, use)
    local anim = opts.anim

    if DoesAnimDictExist(anim.dict) then
        use.freeAnimDict = GAME.RequestAnimDict(anim.dict)
    else
        IO.Warn(('items: anim dict %s not found'):format(anim.dict))
    end

    if opts.prop then
        if IsModelInCdimage(GetHashKey(opts.prop.model)) then
            use.freePropModel = SEED.RequestModel(opts.prop.model)
        else
            IO.Warn(('items: prop model %s not found'):format(opts.prop.model))
        end
    end

    use.progressBar = canKeepActing() and SEED.Classes.ProgressBar(opts.label, opts.duration, { cancelable = true }) or nil
    if not use.progressBar then
        return false
    end

    local cancelled = false
    use.progressBar:on('cancel', function()
        cancelled = true
    end)

    local loops = anim.flag & 1 == 1
    local clipEndsAt = 0

    local function playAnim()
        TaskPlayAnim(use.ped, anim.dict, anim.name, 8.0, -8.0, -1, anim.flag, 0.0, false, false, false)
        clipEndsAt = GetGameTimer() + GetAnimDuration(anim.dict, anim.name) * 1000
    end

    if use.freeAnimDict then
        playAnim()
    end

    if opts.sound then
        use.sound = audio.PlaySound(nil, ('%s/sounds/%s.ogg'):format(m:GetCfxNuiPath(), opts.sound.name),
            E.SoundTypes.EFFECT, nil, { volume = opts.sound.volume or 1.0 })
    end

    local propAt = use.freePropModel and GetGameTimer() + (opts.prop.delay or 0)
    local finishAt = GetGameTimer() + opts.duration

    while GetGameTimer() < finishAt do
        for i = 1, #BLOCKED_CONTROLS do
            DisableControlAction(0, BLOCKED_CONTROLS[i], true)
        end

        if propAt and GetGameTimer() >= propAt then
            use.prop = holdProp(use.ped, opts.prop)
            propAt = nil
        end

        if use.freeAnimDict and (loops or GetGameTimer() < clipEndsAt) and not IsEntityPlayingAnim(use.ped, anim.dict, anim.name, 3) then
            playAnim()
        end

        if cancelled or not canKeepActing() then
            if opts.cancelledText then
                GAME.Notification(opts.cancelledText)
            end

            return false
        end

        Wait(0)
    end

    return true
end

local function endUse(use, completed)
    if use.progressBar then
        use.progressBar:Cancel()
    end

    if use.sound and not completed then
        use.sound:Destroy()
    end

    if use.prop then
        GAME.DeleteEntity(use.prop)
    end

    if use.freeAnimDict then
        StopAnimTask(use.ped, use.anim.dict, use.anim.name, 2.0)
        use.freeAnimDict()
    end

    if use.freePropModel then
        use.freePropModel()
    end
end

function m.UseOnSelf(opts)
    if isUsing then
        return nil
    end

    if not canKeepActing() then
        return false
    end

    if SEED.Classes.ProgressBar.Current then
        return false
    end

    inventory.CloseInventory()

    local use = { ped = CPlayer().Ped, anim = opts.anim }

    isUsing = true
    local ok, result = xpcall(runUse, debug.traceback, opts, use)
    isUsing = false

    endUse(use, ok and result)

    if not ok then
        error(result, 0)
    end

    return result
end
