--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('laboratory')
local CFG = s:Get('cfg')

local inventory = Modules.Get('inventory')
local target = Modules.Get('target')

local TARGET_LABEL <const> = i18n("laboratory_genetic_modify")
local FRAME_NAME <const> = 'genetic-seed'
local ANIM_DICT <const> = "anim@scripted@npc@freemode@ig1_cook_lab@condensors@"
local ANIM_NAME <const> = "idle_03"

local ERR_NOT_READY <const> = 0x5

local WATCHDOG_INTERVAL <const> = 500
local TIMER_SYNC_INTERVAL <const> = 5000
local COLLECT_RETRY_DELAY <const> = 2000
local COLLECT_MAX_RETRIES <const> = 15

local hideTimer = nil
local jobId = nil
local currentSequencerPos = nil

local uiOpen = false
local uiReady = false
local pendingMessages = {}
local controlsThreadRunning = false
local sessionToken = 0
local reserveToken = 0
local sequencerTarget = nil
local freezeToken = 0

local function notifyError(err)
    local errMsg = s.Errors[err]
    if errMsg then
        GAME.Notification(i18n(errMsg))
    end
end

local function playAnimation(plyPed, animDict, animName, duration, flags, speed)
    speed = speed or 8.0
    local freeAnimDict = GAME.RequestAnimDict(animDict)
    TaskPlayAnim(plyPed, animDict, animName, speed, -1.0, duration, flags, 10, false, false, false)
    freeAnimDict()
end

local function getSequencerCoords()
    if not currentSequencerPos then return nil end

    return vector3(currentSequencerPos.x, currentSequencerPos.y, currentSequencerPos.z)
end

local function sendToFrame(msg)
    local frame = SEED.GetFrame(FRAME_NAME)
    if not frame then return end

    if not uiReady then
        pendingMessages[#pendingMessages + 1] = msg
        return
    end

    frame:SendMessage(msg)
end

local function flushPendingMessages()
    local frame = SEED.GetFrame(FRAME_NAME)
    if not frame then return end

    for i = 1, #pendingMessages do
        frame:SendMessage(pendingMessages[i])
    end

    pendingMessages = {}
end

local function startControlsThread()
    if controlsThreadRunning then return end
    controlsThreadRunning = true

    m:Thread(function()
        while uiOpen or (hideTimer and ((GetGameTimer() - hideTimer) < 150)) do
            DisableFrontendThisFrame()

            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()

            EnableControlAction(0, 249 , true)
            EnableControlAction(0, 30, true)
            EnableControlAction(0, 31, true)

            Wait(0)
        end

        hideTimer = nil
        controlsThreadRunning = false
    end)
end

local function closeSynthesisUi(reset)
    local frame = SEED.GetFrame(FRAME_NAME)

    uiOpen = false
    sessionToken = sessionToken + 1
    hideTimer = GetGameTimer()

    ClearPedTasks(CPlayer().Ped)

    if not frame then return end

    if reset then
        sendToFrame({ action = "seedGenetic:reset" })
    end

    frame:Unfocus()
    frame:Hide()
end

local function collectSynthesis(attempt, targetJobId, targetPos)
    m:EmitServerCb("laboratory:synthesisIsOver", function(err, destroyed)
        if err == ERR_NOT_READY and attempt < COLLECT_MAX_RETRIES then
            m:Thread(function()
                Wait(COLLECT_RETRY_DELAY)
                collectSynthesis(attempt + 1, targetJobId, targetPos)
            end)

            return
        end

        if err then
            notifyError(err)
            return
        end

        GAME.Notification(i18n(destroyed and "laboratory_synthesis_seed_destroyed" or "laboratory_synthesis_done"))
    end, targetJobId, targetPos)
end

local function startSessionThread()
    sessionToken = sessionToken + 1
    local token = sessionToken

    local maxDistance = (CFG.SequencerInteractDistance or 3.0)
    local nextSyncAt = GetGameTimer() + TIMER_SYNC_INTERVAL

    m:Thread(function()
        while token == sessionToken and uiOpen do
            local sequencerCoords = getSequencerCoords()
            local ped = CPlayer().Ped

            if not jobId or not sequencerCoords or IsEntityDead(ped)
                    or #(GetEntityCoords(ped) - sequencerCoords) > maxDistance then
                closeSynthesisUi(true)
                break
            end

            if GetGameTimer() >= nextSyncAt then
                nextSyncAt = GetGameTimer() + TIMER_SYNC_INTERVAL

                m:EmitServerCb("laboratory:getSynthesis", function(err, data)
                    if token ~= sessionToken or not uiOpen or err or not data then
                        return
                    end

                    if data.state == 'running' or data.state == 'ready' then
                        sendToFrame({ action = "seedGenetic:updateTimer", data = {
                            currentTimer = data.timeLeft or 0,
                            maxTimer = data.duration or CFG.SynthesisTime,
                            state = data.state
                        }})
                    end
                end, jobId, currentSequencerPos)
            end

            Wait(WATCHDOG_INTERVAL)
        end
    end)
end

local function ensureFrameUi(frameCb)
    local frame = SEED.GetFrame(FRAME_NAME)

    if frame then
        if frameCb then
            frameCb(frame)
        end

        return
    end

    frame = SEED.AddFrame(FRAME_NAME, ('%s/schemas/laboratory/ui/genetic-modifier/dist/index.html'):format(m:GetCfxNuiPath()), true)

    frame:on("message", function(data, cb)
        if data.action == 'uiReady' then
            uiReady = true
            flushPendingMessages()
            cb({})
        elseif data.action == 'adnLoading' then
            m:EmitServerCb("laboratory:startSynthesis", function(err)
                if err then
                    notifyError(err)
                    return
                end

                sendToFrame({ action = "seedGenetic:updateTimer", data = {
                    currentTimer = CFG.SynthesisTime,
                    maxTimer = CFG.SynthesisTime,
                    state = 'running'
                }})

                GAME.Notification(i18n("laboratory_synthesis_started"))
            end, jobId, currentSequencerPos, data.fragmentsIdx)

            cb({})
        elseif data.action == 'genesisOver' then
            collectSynthesis(0, jobId, currentSequencerPos)
            cb({})
        elseif data.action == 'hideFrame' then
            closeSynthesisUi(true)
            cb({})
        elseif data.action == 'minimizeFrame' then
            closeSynthesisUi(false)
            cb({})
        end
    end)

    if frameCb then
        frameCb(frame)
    end
end

local function showSynthesis(data)
    ensureFrameUi(function(frame)
        local duration = (data and data.duration) or CFG.SynthesisTime
        local state = (data and data.state) or 'idle'
        local isRunning = state == 'running' or state == 'ready'

        sendToFrame({ action = "seedGenetic:reset" })
        sendToFrame({ action = "seedGenetic:visible", data = {
            state = state,
            currentTimer = isRunning and (data.timeLeft or 0) or duration,
            maxTimer = duration,
            fragmentsIdx = (data and data.fragmentsIdx) or {}
        }})

        uiOpen = true

        frame:Show()
        frame:Focus(true, true)

        playAnimation(CPlayer().Ped, ANIM_DICT, ANIM_NAME, -1, 1)

        startControlsThread()
        startSessionThread()
    end)
end

local function stopReserveThread()
    reserveToken = reserveToken + 1
end

local function startReserveThread()
    reserveToken = reserveToken + 1
    local token = reserveToken
    local interval = (CFG.SequencerReserveRefresh or 20) * 1000

    m:Thread(function()
        while token == reserveToken do
            Wait(interval)

            if token ~= reserveToken or not jobId or not currentSequencerPos then
                break
            end

            m:EmitServerCb('laboratory:reserveSequencer', function() end, jobId, currentSequencerPos)
        end
    end)
end

local function loadSeedInventory()
    startReserveThread()

    inventory.OpenInventory({
        target = {
            id = 'adn_synthesis_laboratory',
            name = i18n('laboratory_choose_seed'),
            maxWeight = 10.0,
            slots = 8,
            items = {}
        },
        hooks = {
            ['addTargetItem'] = function(data, cb)
                local itemName = data.name
                local uniqueId = data.uniqueId

                m:EmitServerCb('laboratory:openSynthesis', function(err, fragments)
                    cb(err ~= nil)

                    if err then
                        notifyError(err)
                        return
                    end

                    stopReserveThread()
                    inventory.CloseInventory()

                    showSynthesis({
                        state = 'seeded',
                        duration = CFG.SynthesisTime,
                        timeLeft = CFG.SynthesisTime,
                        fragmentsIdx = fragments
                    })
                end, jobId, currentSequencerPos, itemName, uniqueId, data.amount)
            end,
            ['closed'] = function()
                stopReserveThread()

                if jobId and currentSequencerPos then
                    m:EmitServerCb('laboratory:releaseSequencer', function(err)
                        if err then
                            notifyError(err)
                            return
                        end
                    end, jobId, currentSequencerPos)
                end
            end,
        }
    })
end

local function setSequencersFrozen(frozen)
    local models = {}
    for _, model in ipairs(CFG.DnaSequencerModels or {}) do
        models[type(model) == 'string' and GetHashKey(model) or model] = true
    end

    local objects = GetGamePool('CObject')

    for i = 1, #objects do
        local object = objects[i]

        if models[GetEntityModel(object)] then
            FreezeEntityPosition(object, frozen)
        end
    end
end

local function startFreezeThread()
    freezeToken = freezeToken + 1
    local token = freezeToken

    m:Thread(function()
        while token == freezeToken do
            setSequencersFrozen(true)
            Wait(2000)
        end
    end)
end

local function stopFreezeThread()
    freezeToken = freezeToken + 1
    setSequencersFrozen(false)
end

local function openSequencer(entity)
    if not jobId or uiOpen then
        return
    end

    if not entity or not DoesEntityExist(entity) then
        return
    end

    FreezeEntityPosition(entity, true)

    local coords = GetEntityCoords(entity)
    currentSequencerPos = { x = coords.x, y = coords.y, z = coords.z }

    m:EmitServerCb("laboratory:getSynthesis", function(err, synthesis)
        if err then
            notifyError(err)
            currentSequencerPos = nil
            return
        end

        if synthesis then
            showSynthesis(synthesis)
            return
        end

        m:EmitServerCb('laboratory:reserveSequencer', function(reserveErr)
            if reserveErr then
                notifyError(reserveErr)
                return
            end

            loadSeedInventory()
        end, jobId, currentSequencerPos)
    end, jobId, currentSequencerPos)
end

function s.EnterDnaSequencerZone(societyId)
    jobId = societyId

    startFreezeThread()

    if sequencerTarget then
        return
    end

    local models = CFG.DnaSequencerModels

    if not models or #models == 0 then
        return
    end

    sequencerTarget = target.Model(models, { distance = 2.0 })

    local sequencerOption = sequencerTarget:AddOption(TARGET_LABEL, 'dna')

    sequencerOption:on('select', function(ctx)
        openSequencer(ctx.entity)
    end)
end

function s.ExitDnaSequencerZone(societyId)
    if uiOpen then
        closeSynthesisUi(true)
    end

    stopReserveThread()
    stopFreezeThread()

    if not societyId or societyId == jobId then
        jobId = nil
        currentSequencerPos = nil
    end

    if not sequencerTarget then
        return
    end

    sequencerTarget:Destroy()
    sequencerTarget = nil
end
