--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local inventoryMod = Modules.Get('inventory')

local ui = Modules.Get('ui')

local GESTURE_CLIPS <const> = {
    { dict = 'anim@scripted@player@freemode@tun_prep_grab_midd_ig3@', name = 'tun_prep_grab_midd_ig3' },
    { dict = 'anim@scripted@player@freemode@tun_prep_ig3_grab_high@', name = 'tun_prep_ig3_grab_high' }
}

local GESTURE_FLAGS <const> = rageE.AF.UPPERBODY | rageE.AF.SECONDARY | rageE.AF.HIDE_WEAPON

local ROOM_OPTIONS <const> = {
    OWN = 'own',
    AGENTS = 'agents'
}

local agentsMenu = nil
local agentMenu = nil
local confirmMenu = nil

local roomSocietyId = nil
local roomCanManage = false
local roomRadialOpen = false
local lockerInventoryOpen = false
local lastGestureIndex = 0
local gestureEndsAt = 0

local function availableGestureClips()
    local suffix <const> = CPlayer.IsPedMale() and 'male@' or 'heeled@'
    local clips = {}

    for i = 1, #GESTURE_CLIPS do
        local dict <const> = GESTURE_CLIPS[i].dict .. suffix

        if DoesAnimDictExist(dict) then
            clips[#clips + 1] = { dict = dict, name = GESTURE_CLIPS[i].name }
        end
    end

    return clips
end

local function nextClipIndex(last, count)
    if count == 1 then
        return 1
    end

    return (last - 1 + math.random(count - 1)) % count + 1
end

local function playGesture()
    local player <const> = CPlayer()

    if player.InVehicle or GetGameTimer() < gestureEndsAt then
        return
    end

    local clips <const> = availableGestureClips()

    if #clips == 0 then
        return
    end

    lastGestureIndex = nextClipIndex(lastGestureIndex, #clips)

    local clip <const> = clips[lastGestureIndex]
    local ped <const> = player.Ped

    m:Thread(function()
        local freeAnimDict <const> = GAME.RequestAnimDict(clip.dict)
        local duration <const> = math.floor(GetAnimDuration(clip.dict, clip.name) * 1000)

        gestureEndsAt = GetGameTimer() + duration
        TaskPlayAnim(ped, clip.dict, clip.name, 4.0, -4.0, -1, GESTURE_FLAGS, 0.0, false, false, false)
        SetTimeout(duration, freeAnimDict)
    end)
end

local function openLocker(societyId, targetCharacterId)
    m:EmitServerCb('lockers:open', function(err, inventoryId, mode, ownerName)
        if err then
            GAME.Notification(i18n(err))
            return
        end

        SEED.Classes.xMenu.HideCurrentMenu()

        local hooks = {
            ['removeTargetItem'] = function(data, cb)
                if mode == 'view' then
                    GAME.Notification(i18n('police_locker_read_only'))
                    cb('err')
                    return
                end

                m:EmitServer('lockers:getItem', data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
                playGesture()
            end,
            ['addTargetItem'] = function(data, cb)
                if mode == 'view' then
                    GAME.Notification(i18n('police_locker_read_only'))
                    cb('err')
                    return
                end

                m:EmitServer('lockers:putItem', data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
                cb()
                playGesture()
            end,
            ['closed'] = function()
                lockerInventoryOpen = false
                m:EmitServer('lockers:close')
            end
        }

        if mode ~= 'view' then
            hooks['dropTargetItem'] = function(data, cb)
                m:EmitServer('lockers:dropItem', data.name, data.amount, data.uniqueId, data.fromSlot)
                cb()
                playGesture()
            end

            hooks['pickupToTarget'] = function(data, cb)
                m:EmitServer('lockers:putLoot', data.lootId, data.toSlot)
                cb()
                playGesture()
            end
        end

        inventoryMod.OpenInventory({
            target = {
                id = inventoryId,
                name = mode == 'own' and i18n('police_locker_inventory_own') or i18n('police_locker_inventory_of', ownerName)
            },
            hooks = hooks
        })

        lockerInventoryOpen = true
    end, societyId, targetCharacterId)
end

m:OnNet('lockers:closeUi', function()
    if lockerInventoryOpen then
        inventoryMod.CloseInventory()
    end
end)

local function askConfirmation(fromMenu, text, onConfirm)
    confirmMenu.description = text
    confirmMenu:Reset()

    confirmMenu:AddButton(i18nU('no')):SetIcon('x'):on('buttonPress', function()
        confirmMenu:Show(false)
    end)

    confirmMenu:AddButton(i18nU('yes')):SetIcon('check'):on('buttonPress', function()
        confirmMenu:Show(false)
        onConfirm()
    end)

    fromMenu:SwitchTo(confirmMenu)
end

local function addNoAgentsNotice()
    agentsMenu:AddSeparator(i18n('police_locker_no_agents'))
end

local function clearAgentLocker(agent)
    m:EmitServerCb('lockers:clear', function(err, destroyed)
        if err then
            GAME.Notification(i18n(err))
            return
        end

        GAME.Notification(i18n('police_locker_cleared', destroyed))
        playGesture()
    end, roomSocietyId, agent.characterId)
end

local function deleteAgentLocker(agent, agentButton)
    m:EmitServerCb('lockers:delete', function(err, destroyed)
        if err then
            GAME.Notification(i18n(err))
            return
        end

        GAME.Notification(i18n('police_locker_deleted', destroyed))
        playGesture()

        agentButton:Remove()

        if #agentsMenu.items == 0 then
            addNoAgentsNotice()
        end

        agentsMenu.index = math.min(agentsMenu.index, #agentsMenu.items)

        if agentMenu:IsVisible() then
            agentMenu:Show(false)
        end
    end, roomSocietyId, agent.characterId)
end

local function openAgentMenu(agent, agentButton)
    agentMenu.label = agent.name
    agentMenu.description = agent.grade
    agentMenu:Reset()

    agentMenu:AddButton(i18n('police_locker_open')):SetIcon('package-open'):on('buttonPress', function()
        openLocker(roomSocietyId, agent.characterId)
    end)

    agentMenu:AddButton(i18n('police_locker_clear')):SetIcon('eraser'):on('buttonPress', function()
        askConfirmation(agentMenu, i18n('police_locker_clear_text', agent.name), function()
            clearAgentLocker(agent)
        end)
    end)

    agentMenu:AddButton(i18n('police_locker_delete')):SetIcon('trash-2'):on('buttonPress', function()
        askConfirmation(agentMenu, i18n('police_locker_delete_text', agent.name), function()
            deleteAgentLocker(agent, agentButton)
        end)
    end)

    agentsMenu:SwitchTo(agentMenu)
end

local function selectAgent(agent, agentButton)
    if roomCanManage then
        openAgentMenu(agent, agentButton)
        return
    end

    openLocker(roomSocietyId, agent.characterId)
end

local function fillAgentsMenu(agents)
    agentsMenu:Reset()

    if #agents == 0 then
        addNoAgentsNotice()
    end

    for i = 1, #agents do
        local agent <const> = agents[i]
        local agentButton <const> = agentsMenu:AddButton(agent.name):SetIcon('user'):SetRightText(agent.grade)

        agentButton:on('buttonPress', function()
            selectAgent(agent, agentButton)
        end)
    end
end

local function openAgentsMenu()
    m:EmitServerCb('lockers:getAgents', function(err, agents)
        if err then
            GAME.Notification(i18n(err))
            return
        end

        fillAgentsMenu(agents)
        agentsMenu:Show(true)
    end, roomSocietyId)
end

local function openRoomRadial(societyId, access)
    roomSocietyId = societyId
    roomCanManage = access.canManage

    if not access.canView then
        openLocker(societyId, nil)
        return
    end

    roomRadialOpen = ui.OpenRadial({
        { id = ROOM_OPTIONS.OWN, label = i18n('police_locker_own'), icon = 'package-open' },
        { id = ROOM_OPTIONS.AGENTS, label = i18n('police_locker_agents'), icon = 'users' }
    }, function(id)
        roomRadialOpen = false

        if id == ROOM_OPTIONS.OWN then
            openLocker(societyId, nil)
        else
            openAgentsMenu()
        end
    end, {
        onClosed = function()
            roomRadialOpen = false
        end
    })
end

function m.CloseLockerRoom(societyId)
    if roomSocietyId ~= societyId then
        return
    end

    if roomRadialOpen then
        ui.CloseRadial()
    end

    if agentsMenu:IsVisible(true) then
        SEED.Classes.xMenu.HideCurrentMenu()
    end

    if lockerInventoryOpen then
        inventoryMod.CloseInventory()
    end
end

function m.OpenLockerRoom(societyId)
    m:EmitServerCb('lockers:openRoom', function(err, access)
        if err then
            GAME.Notification(i18n(err))
            return
        end

        openRoomRadial(societyId, access)
    end, societyId)
end

function m.SpawnLockerZones(societyId, points)
    local zones = {}

    for i = 1, #points do
        local zone, prompt = m.CreateBuilderZone(points[i], {
            helpPrompt = { textLabel = 'police_locker_open' }
        })

        prompt:on('select', function()
            m.OpenLockerRoom(societyId)
        end)

        zone:on('exited', function()
            m.CloseLockerRoom(societyId)
        end)

        zones[i] = zone
    end

    return zones
end

m:OnStart(function()
    agentsMenu = SEED.Classes.xMenu('job-locker-agents', i18n('police_locker_agents'), i18n('police_locker_agents_desc'), true, false)
    agentsMenu:SetSearchable(true, i18n('police_locker_search_agent'))
    agentMenu = SEED.Classes.xMenu('job-locker-agent', '', '', true, false)
    confirmMenu = SEED.Classes.xMenu('job-locker-confirm', i18n('confirmation'), '', true, true)
end)