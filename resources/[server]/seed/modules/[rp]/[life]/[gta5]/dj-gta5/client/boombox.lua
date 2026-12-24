--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('dj-gta5')
local CFG = m:CFG()

local target = Modules.Get('target')
local entityStreamer = Modules.Get('entity-streamer')
local music = Modules.Get('music-gta5')
local inventory = Modules.Get('inventory')

local HANDLING <const> = CFG.BoomboxHandling

local boomboxs = {}

local handleGenericError = m.HandleGenericError

local handling = false

local function startHandlingAnim(ped, clip)
    local freeAnimDict = GAME.RequestAnimDict(HANDLING.Dict)
    TaskPlayAnim(ped, HANDLING.Dict, clip, 8.0, -8.0, HANDLING.DurationMs, 0, 0.0, false, false, false)
    return freeAnimDict
end

m:OnNet('tryPlaceBoombox', function()
    inventory.CloseInventory()

    if handling or not CPlayer().OnFoot then
        GAME.Notification(i18n('boombox_cant_place_here'))
        return
    end

    local playerPed = CPlayer().Ped
    local playerHeading = CPlayer().Heading
    local boomboxCoords, forwardVector = m.GetForwardCoords(playerPed)

    local haveGround, groundZ = GetGroundZFor_3dCoord(boomboxCoords.x, boomboxCoords.y, boomboxCoords.z, false)

    if not haveGround then
        GAME.Notification(i18n('boombox_cant_place_here'))
        return
    end

    handling = true

    m:TriggerServerCallback("placeBoombox", function(err)
        if handleGenericError(err) then
            handling = false
            return
        end

        local freeAnimDict = startHandlingAnim(playerPed, HANDLING.PutDownClip)
        Wait(HANDLING.DurationMs)
        freeAnimDict()
        handling = false
    end, forwardVector, groundZ, playerHeading)
end)

local function despawnBoombox(boomboxData)
    if boomboxData.streamableObject then
        boomboxData.streamableObject:Delete()
        boomboxData.streamableObject = nil
    end

    if boomboxData.target then
        boomboxData.target:Destroy()
        boomboxData.target = nil
    end
end

local function removeBoomBox(id)
    if boomboxs[id] then
        local boomboxData = boomboxs[id]

        despawnBoombox(boomboxData)

        boomboxs[id] = nil
    end
end

local function spawnBoombox(boomboxData)
    if boomboxData.streamableObject then
        return
    end

    local isOwner = boomboxData.data.ownerId == CPlayer().ServerID
    local boomboxId = boomboxData.data.id

    local streamableObject = entityStreamer.StreamableEntity(rageE.EntityType.Object, CFG.BoomboxModel, boomboxData.data.coords)
    local boomboxTarget = target.Entity(streamableObject, { distance = 3.5 })

    boomboxTarget:AddOption(i18n('boombox_play'), 'play'):on('select', function()
        m.PlayBoombox(boomboxId)
    end)

    if isOwner then
        boomboxTarget:AddOption(i18n('boombox_take'), 'package')
            :SetDistance(CFG.BoomboxReach)
            :ShowWhen(function()
                return CPlayer().OnFoot
            end)
            :on('select', function()
                m.TakeBoombox(boomboxId)
            end)
    end

    streamableObject:on('streamedIn', function(boomboxObject)
        SetEntityHeading(boomboxObject, boomboxData.data.heading)
        FreezeEntityPosition(boomboxObject, true)

        boomboxData.entityId = boomboxObject
    end)

    streamableObject:on('streamedOut', function(boomboxObject)
        boomboxData.entityId = nil
    end)

    boomboxData.streamableObject = streamableObject
    boomboxData.target = boomboxTarget
end

local function addBoombox(boombox)
    local boomboxData = { entityId = nil, target = nil, data = boombox, streamableObject = nil }
    spawnBoombox(boomboxData)
    boomboxs[boombox.id] = boomboxData
end

m.BoomboxSync:OnUpsert(function(numId, rec, isSnapshot)
    local boomboxId = ('boombox_%u'):format(numId)

    if not isSnapshot and rec.ownerId == CPlayer().ServerID then
        m:EmitServer('loadSounds', 'BOOMBOX', boomboxId, m.playlistSounds)
    end

    removeBoomBox(boomboxId)
    addBoombox({
        id = boomboxId,
        ownerId = rec.ownerId,
        coords = rec.coords,
        heading = rec.heading,
    })
end)

m.BoomboxSync:OnRemove(function(numId)
    removeBoomBox(('boombox_%u'):format(numId))
end)

m:OnStop(function()
    for id in pairs(boomboxs) do
        removeBoomBox(id)
    end
end)

function m.TakeBoombox(id)
    local boombox = boomboxs[id]
    if handling or not boombox then
        return
    end

    handling = true

    local playerPed = CPlayer().Ped
    local boomboxCoords = boombox.data.coords
    TaskTurnPedToFaceCoord(playerPed, boomboxCoords.x, boomboxCoords.y, boomboxCoords.z, HANDLING.TurnMs)
    Wait(HANDLING.TurnMs)

    local freeAnimDict = startHandlingAnim(playerPed, HANDLING.PickupClip)
    Wait(HANDLING.GrabMs)

    m:TriggerServerCallback('removeBoombox', function(err)
        if handleGenericError(err) then
            ClearPedTasks(playerPed)
        end
    end, id)

    Wait(HANDLING.DurationMs - HANDLING.GrabMs)
    freeAnimDict()
    handling = false
end

function m.PlayBoombox(id)
    local boombox = boomboxs[id]
    if not boombox or not boombox.entityId then return end

    local boomboxCoords = GetEntityCoords(boombox.entityId)
    local boomboxHeading = GetEntityHeading(boombox.entityId)

    local playerPed = CPlayer().Ped

    local offsetDistance = 0.5
    local frontCoords = vector3(
        boomboxCoords.x + math.sin(math.rad(boomboxHeading)) * offsetDistance,
        boomboxCoords.y - math.cos(math.rad(boomboxHeading)) * offsetDistance,
        boomboxCoords.z
    )

    TaskGoStraightToCoord(playerPed, frontCoords.x, frontCoords.y, frontCoords.z, 1.5, -1, boomboxHeading, 0.0, 0)
    local taskHash <const> = `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`
    local started = GetGameTimer()
    while GetScriptTaskStatus(playerPed, taskHash) == 0 or GetScriptTaskStatus(playerPed, taskHash) == 1 do
        if (GetGameTimer() - started) > 10000 then return end
        Wait(0)
    end

    SetEntityHeading(playerPed, boomboxHeading)

    local dict = 'amb@prop_human_bum_bin@base'
    local freeAnimDict = GAME.RequestAnimDict(dict)
    TaskPlayAnim(playerPed, dict, 'base', 8.0, -8.0, -1, 49, 0.0, false, false, false)
    freeAnimDict()

    m.LoadDjMenu(id, 'BOOMBOX', function()
        ClearPedTasks(playerPed)
    end)
end

m:OnStart(function()
    music.RegisterCastTarget('BOOMBOX', {
        label = i18n('boombox'),
        icon = 'speaker',
        list = function()
            local targets = {}
            local playerCoords = GetEntityCoords(CPlayer().Ped)

            m.BoomboxSync:ForEachNearby(playerCoords, function(numId, rec)
                local distance = #(playerCoords - rec.coords)

                if distance <= m.BoomboxControlRange then
                    targets[#targets + 1] = {
                        id = ('boombox_%u'):format(numId),
                        label = i18n('boombox'),
                        subtitle = ('%d m'):format(math.floor(distance)),
                        distance = distance
                    }
                end
            end)

            table.sort(targets, function(a, b)
                return a.distance < b.distance
            end)

            return targets
        end,
        play = m.CastPlay('BOOMBOX')
    })
end)