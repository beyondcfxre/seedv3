--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("prospecting-gta5")
local CFG = m:CFG()

local rageMenu = Modules.Get('rage-menu')

local SCAN_ANIM_FLAGS <const> = 49

local CONTROL_DIG <const> = rageE.Controls.INPUT_ATTACK
local CONTROL_STOP <const> = rageE.Controls.INPUT_VEH_EXIT
local CONTROL_AUDIO <const> = rageE.Controls.INPUT_MELEE_ATTACK_LIGHT

local DISABLED_CONTROLS <const> = {
    rageE.Controls.INPUT_ATTACK,
    rageE.Controls.INPUT_ATTACK2,
    rageE.Controls.INPUT_AIM,
    rageE.Controls.INPUT_VEH_EXIT,
    rageE.Controls.INPUT_MELEE_ATTACK_LIGHT,
    rageE.Controls.INPUT_MELEE_ATTACK_HEAVY,
    rageE.Controls.INPUT_MELEE_ATTACK_ALTERNATE,
    rageE.Controls.INPUT_SPRINT
}

local WALK_MOVE_BLEND_RATIO <const> = 1.0

local DIG_ANIM_BLEND_SPEED <const> = 8.0

local session = nil

local function playScanAnim(ped)
    if IsEntityPlayingAnim(ped, CFG.ScanAnim.dict, CFG.ScanAnim.anim, 3) then
        return
    end

    TaskPlayAnim(ped, CFG.ScanAnim.dict, CFG.ScanAnim.anim, 1.0, -1.0, -1, SCAN_ANIM_FLAGS, 1.0, false, false, false)
end

local function stopScanAnim(ped)
    StopEntityAnim(ped, CFG.ScanAnim.anim, CFG.ScanAnim.dict, true)
end

local function playDigAnims(ped, sessionRef)
    stopScanAnim(ped)

    local freeAnimDicts = {}

    for i = 1, #CFG.DigAnims do
        freeAnimDicts[i] = SEED.RequestAnimDict(CFG.DigAnims[i].dict)
    end

    local function freeAll()
        for i = 1, #freeAnimDicts do
            freeAnimDicts[i]()
        end
    end

    if session ~= sessionRef then
        freeAll()
        return
    end

    for i = 1, #CFG.DigAnims do
        local digAnim <const> = CFG.DigAnims[i]
        local isLast <const> = i == #CFG.DigAnims

        TaskPlayAnim(ped, digAnim.dict, digAnim.anim, DIG_ANIM_BLEND_SPEED, -DIG_ANIM_BLEND_SPEED, -1, 0, 0.0, false, false, false)

        local clipMs <const> = math.floor(GetAnimDuration(digAnim.dict, digAnim.anim) * 1000.0)
        local durationMs <const> = digAnim.maxMs and math.min(clipMs, digAnim.maxMs) or clipMs
        local waitMs <const> = math.max(isLast and durationMs or durationMs - CFG.DigAnimBlendMs, 100)

        Wait(waitMs)

        if session ~= sessionRef then
            freeAll()
            return
        end
    end

    freeAll()
end

m:OnNet('spots', function(added, removed, reset)
    if not session then
        return
    end

    if reset then
        session.targets = {}
    end

    for i = 1, #removed do
        session.targets[removed[i]] = nil
    end

    for i = 1, #added do
        local spot <const> = added[i]
        session.targets[spot[1]] = { x = spot[2], y = spot[3], difficulty = spot[4] }
    end
end)

local function getCoilCoords(ped)
    local coords <const> = GetEntityCoords(ped)

    return vec3(
        coords.x + GetEntityForwardX(ped) * CFG.CoilForwardOffset,
        coords.y + GetEntityForwardY(ped) * CFG.CoilForwardOffset,
        coords.z + CFG.CoilHeightOffset
    )
end

local function canScan(ped)
    return not IsPedFalling(ped)
        and not IsPedSwimming(ped)
        and not IsPedJumping(ped)
        and not IsPedSprinting(ped)
        and not IsPedRunning(ped)
        and not IsPedRagdoll(ped)
        and not IsPedInAnyVehicle(ped, false)
        and not IsPedInCover(ped, false)
        and not IsPedInMeleeCombat(ped)
        and not IsPlayerFreeAiming(PlayerId())
end

local function refreshButtons(showDig)
    local audioEnabled <const> = m.IsScannerAudioEnabled()

    if session.buttonsShowDig == showDig and session.buttonsAudio == audioEnabled then
        return
    end

    session.buttonsShowDig = showDig
    session.buttonsAudio = audioEnabled

    local buttons <const> = session.buttons

    buttons:RemoveAll()

    if showDig then
        buttons:Add(i18n('prospecting_btn_dig'), CONTROL_DIG)
    end

    buttons:Add(i18n(audioEnabled and 'prospecting_btn_sound_off' or 'prospecting_btn_sound_on'), CONTROL_AUDIO)
    buttons:Add(i18n('prospecting_btn_stow'), CONTROL_STOP)
    buttons:Refresh()
end

local function refreshScanState(ped, coilCoords)
    if IsPedDeadOrDying(ped, true) then
        return false
    end

    if not canScan(ped) then
        session.scanning = false
        session.feedback = nil
        session.diggableId = nil
        session.diggableCoords = nil

        refreshButtons(false)
        stopScanAnim(ped)
        m.ResetScanner()

        return true
    end

    session.scanning = true

    local closestId, closestDistance = nil, math.huge

    for spotId, target in pairs(session.targets) do
        local distance <const> = #(coilCoords.xy - vec2(target.x, target.y)) * target.difficulty

        if distance < closestDistance then
            closestId, closestDistance = spotId, distance
        end
    end

    local feedback <const> = m.ResolveFeedback(closestDistance)

    session.feedback = feedback

    if feedback and feedback.ultra then
        local target <const> = session.targets[closestId]

        session.diggableId = closestId
        session.diggableCoords = vec2(target.x, target.y)
    else
        session.diggableId = nil
        session.diggableCoords = nil
    end

    refreshButtons(session.diggableId ~= nil)

    return true
end

local function stopSession(notifyServer)
    if not session then
        return
    end

    local ped <const> = CPlayer().Ped

    if session.freeScanAnim then
        session.freeScanAnim()
    end

    session.buttons:Destroy()

    stopScanAnim(ped)
    m.ResetScanner()

    session = nil

    if notifyServer then
        m:EmitServer('stop')
    end
end

local function dig(spotId)
    local sessionRef <const> = session

    session.digging = true
    session.feedback = nil
    session.diggableId = nil
    session.diggableCoords = nil
    refreshButtons(false)
    m.ResetScanner()

    m:EmitServer('digStart')

    m:Thread(function()
        playDigAnims(CPlayer().Ped, sessionRef)

        if session ~= sessionRef then
            return
        end

        m:EmitServerCb('dig', function(err, found)
            if session ~= sessionRef then
                return
            end

            session.digging = false

            if err then
                GAME.Notification(i18nU(err))
                return
            end

            if found then
                GAME.Notification(i18nU('prospecting_found', found.label))
            end
        end, spotId)
    end)
end

local function runSession()
    m:Thread(function()
        local nextRefreshAt = 0

        while session do
            Wait(0)

            if not session then
                break
            end

            local ped <const> = CPlayer().Ped

            session.buttons:Draw()

            for i = 1, #DISABLED_CONTROLS do
                DisableControlAction(0, DISABLED_CONTROLS[i], true)
            end

            SetPedMaxMoveBlendRatio(ped, WALK_MOVE_BLEND_RATIO)
            SetPedMoveRateOverride(ped, CFG.WalkMoveRate)

            if IsDisabledControlJustPressed(0, CONTROL_STOP) then
                stopSession(true)
                break
            end

            if IsDisabledControlJustPressed(0, CONTROL_AUDIO) then
                m.ToggleScannerAudio()
                refreshButtons(session.buttonsShowDig)
            end

            if not session.digging then
                local coilCoords <const> = getCoilCoords(ped)
                local timeNow <const> = GetGameTimer()

                if timeNow >= nextRefreshAt then
                    nextRefreshAt = timeNow + CFG.ScanRefreshIntervalMs

                    if not refreshScanState(ped, coilCoords) then
                        stopSession(true)
                        break
                    end
                end

                if session.scanning then
                    playScanAnim(ped)

                    local markerCoords <const> = session.diggableCoords
                        and vec3(session.diggableCoords.x, session.diggableCoords.y, coilCoords.z)
                        or coilCoords

                    m.RenderScanner(markerCoords, session.feedback)

                    if session.diggableId and IsDisabledControlJustPressed(0, CONTROL_DIG) then
                        dig(session.diggableId)
                    end
                end
            end
        end
    end)
end

m:OnNet('start', function()
    if session then
        return
    end

    session = {
        targets = {},
        digging = false,
        scanning = false,
        feedback = nil,
        diggableId = nil,
        diggableCoords = nil,
        buttons = rageMenu.InstructionalButton.New(),
        buttonsShowDig = nil,
        buttonsAudio = nil,
        freeScanAnim = SEED.RequestAnimDict(CFG.ScanAnim.dict)
    }

    session.buttons:Visible(true)
    refreshButtons(false)

    m.ResetScanner()
    runSession()
end)

m:OnNet('stop', function()
    stopSession(false)
end)

SEED.On('playerDied', function()
    stopSession(true)
end)

SEED.On('handcuffs:cuffed', function()
    stopSession(true)
end)
