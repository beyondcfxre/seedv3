--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')
local CFG = m:CFG()

local npcs = Modules.Get('npcs')

local polyzone = Modules.Get('polyzone')

local doors = Modules.Get('doors-gta5')

local jobsbuilder = Modules.Get('jobsbuilder')

local rageMenu = Modules.Get('rage-menu')

local worldEditorMod = Modules.Get('world-editor')

local INTRO_DIALOGUES <const> = {
    {
        id = '1',
        text = "~b~Frankie~s~: Yo man, moi c'est Frankie, si c'est ta première fois ici\nje peux tout t'expliquer, ça t'intéresse ?",
        answers = {
            { text = 'Oui', to = '2' },
            { text = 'Non, je connais bien cet endroit', exit = true }
        }
    },
    {
        id = '2',
        text = "~b~Frankie~s~: Ici, ta peine s'écoule même quand tu dors,\nsi tu veux la réduire, tu dois faire des tâches.",
        answers = {
            { text = "OK", to = '3' }
        }
    },
    {
        id = '3',
        text = "~b~Frankie~s~: Si tu veux t'échapper sois tes amis viennent te récupérer en hélicoptère,\nsois tu voles des objets pendant les travaux qui te serviront à t'échapper d'une manière\ndifférente, mais je ne connais pas les détails.",
        answers = {
            { text = "OK", to = '4' }
        }
    },
    {
        id = '4',
        text = "~b~Frankie~s~: Attention, si tu t'échappes, tu seras en cavale pendant 7 jours,\nsi le gouvernement vois ta carte d'identité, ils pourront t'arrêter.",
        answers = {
            { text = "OK", to = '5' }
        }
    },
    {
        id = '5',
        text = "~b~Frankie~s~: Actuellement, il y a 4 travaux que tu peux faire,\nbalayer réduit plus vite ta peine mais il n'y as aucun objet à voler pour s'échapper.",
        answers = {
            { text = "OK", to = '6' }
        }
    },
    {
        id = '6',
        text = "~b~Frankie~s~: Je t'ai tout dit maintenant va, fais attention ici c'est la jungle !",
        answers = {
            { text = "Merci des conseils !", exit = true }
        }
    }
}

local bolingbrokePrisonersGroupHash = nil
m.bolingbrokeGuardsGroupHash = nil

local isEscapeCheckPaused = false

local settingsReady = false

local function getPlayerJobPrisonPower(job)
    local jobNode = jobsbuilder.Schema('police'):GetWorldNodeFromSocietyId(job.id)

    if not jobNode or jobNode.prisonPower == 0 then
        return nil
    end

    return jobNode.prisonPower
end

local function isPrisonFriendly()
    local currentJobs = jobsbuilder.GetCurrentJobs()
    local policeSchema = jobsbuilder.Schema('police')

    for i = 1, #currentJobs do
        local job = currentJobs[i]

        if policeSchema:IsJobActive(job) and getPlayerJobPrisonPower(job) then
            return true
        end
    end

    return false
end

local function canPutInPrison()
    local currentJobs = jobsbuilder.GetCurrentJobs()
    local policeSchema = jobsbuilder.Schema('police')

    for i = 1, #currentJobs do
        local job = currentJobs[i]

        if policeSchema:IsJobActive(job) then
            local jobPrisonPower = getPlayerJobPrisonPower(job)

            if jobPrisonPower == 1 then
                return true
            elseif jobPrisonPower == 2 and jobsbuilder.HasPermission(job, E.SGPG.POLICE.JAIL, 'POLICE') then
                return true
            end
        end
    end

    return false
end

local isInBollingbroke, isPrisoner, inPrisonerIntro, prisonDisabled, prisonerState = nil, false, false, false, { expiration = nil, work = nil, escaping = nil }

local function spawnDecal(_type, coords, width, height, r, g, b, a)
    return AddDecal(_type, coords.x, coords.y, coords.z, 0.0, 0.0, -1.0, 0.0, 1.0, 0.0, width, height, r / 255, g / 255, b / 255, a / 255, -1.0, false, false, false)
end

local function taskGoToCoords(ped, coords, heading, shouldAbortFn)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return
    end
    if shouldAbortFn and shouldAbortFn() then
        return
    end

    TaskGoStraightToCoord(ped, coords.x, coords.y, coords.z, 1.0, -1, heading, 0.0)

    local startDeadline = GetGameTimer() + 1500
    while DoesEntityExist(ped) and GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) == 7 do
        if shouldAbortFn and shouldAbortFn() then
            ClearPedTasksImmediately(ped)
            return
        end
        if GetGameTimer() >= startDeadline then
            return
        end
        Wait(0)
    end

    local failTimer = GetGameTimer() + 30000
    while DoesEntityExist(ped) and GetScriptTaskStatus(ped, `SCRIPT_TASK_GO_STRAIGHT_TO_COORD`) ~= 7 do
        if shouldAbortFn and shouldAbortFn() then
            ClearPedTasksImmediately(ped)
            return
        end
        if failTimer <= GetGameTimer() then
            SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false, false)
            break
        end
        Wait(0)
    end
end

local function makeBasicMissionStart(stepCb, startCb)
    return function(self)
        local gen <const> = self._workGen
        local function isStillActive()
            return self.active == true and self._workGen == gen
        end

        local missions = self.missions

        local missionIdx = 1
        self.missionIdx = missionIdx

        local mission = missions[missionIdx]

        if startCb then startCb(self) end

        m:Thread(function()
            while isStillActive() do
                GAME.MissionText(mission.text, 1000)
                Wait(1000)
            end
        end)

        m:Thread(function()
            local useControl <const> = GAME.GetControl('context_primary')
            local busy = false

            local function onUse()
                if busy or not isStillActive() or #(CPlayer().Coords - mission.coords) >= 2.0 then
                    return
                end

                busy = true

                taskGoToCoords(CPlayer().Ped, mission.coords, mission.heading or CPlayer().Heading, function()
                    return not isStillActive()
                end)
                if not isStillActive() then
                    busy = false
                    return
                end

                stepCb(self, mission.id, isStillActive)
                if not isStillActive() then
                    busy = false
                    return
                end

                missionIdx = missionIdx < #missions and missionIdx + 1 or 1
                self.missionIdx = missionIdx
                mission = missions[missionIdx]

                busy = false
            end

            useControl:on('released', onUse)

            while isStillActive() do
                local PlayerCoords = CPlayer().Coords

                DisableControlAction(0, 21, true)
                DisableControlAction(0, 22, true)
                DisableControlAction(0, 24, true)
                DisableControlAction(0, 25, true)
                DisableControlAction(0, 140, true)
                DisableControlAction(0, 141, true)
                DisableControlAction(0, 142, true)
                DisableControlAction(0, 257, true)
                DisableControlAction(0, 263, true)
                DisableControlAction(0, 264, true)

                if #(PlayerCoords - mission.coords) < 20.0 then
                    DrawMarker(25, mission.coords.x, mission.coords.y, mission.coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 255, 255, 255, 255, false, false, 2, false, nil, nil, false)

                    if not busy and #(PlayerCoords - mission.coords) < 2.0 then
                        GAME.HelpText(mission.helpText)
                    end
                end

                Wait(0)
            end

            useControl:removeListener('released', onUse)

            if self._workGen == gen then
                self.missionIdx = nil
            end
        end)
    end
end

local worksActions = {
    ['broom'] = {
        load = function(self)
            self.loaded = true

            self.muds = {}

            for i = 1, #self.mudsInfo.coords do
                self.muds[i] = {
                    decal = nil,
                    coords = self.mudsInfo.coords[i],
                    lastClean = 0
                }
            end
        end,
        unload = function(self)
            if not self.loaded then return end

            local playerPed = CPlayer().Ped

            ResetPedMovementClipset(playerPed, 0.25)
            ResetPedWeaponMovementClipset(playerPed)

            for i = 1, #self.muds do
                local mud = self.muds[i]

                if mud.decal and IsDecalAlive(mud.decal) then
                    RemoveDecal(mud.decal)
                    mud.decal = nil
                end
            end
        end,
        start = function(self)
            local gen <const> = self._workGen
            local function isStillActive()
                return self.active == true and self._workGen == gen
            end

            local mudsInfo = self.mudsInfo
            local muds = self.muds

            m:Thread(function()
                while isStillActive() do
                    GAME.MissionText('Objectif : ~y~Nettoyez les flaques au sol~s~', 2000)
                    local timeNow = GetGameTimer()

                    for i = 1, #muds do
                        local mud = muds[i]

                        if (not mud.decal or not IsDecalAlive(mud.decal)) and not mud.cleaning and timeNow - mud.lastClean > mudsInfo.respawnDelay then
                            local decal = spawnDecal(9004, mud.coords, 2.0, 2.0, 77, 51, 25, 255)
                            mud.decal = decal
                        end
                    end

                    Wait(1000)
                end
            end)

            m:Thread(function()
                local mop = 0

                do
                    RequestAnimSet('move_ped_mop')
                    RequestAnimSet('move_ped_wpn_mop')
                    RequestAnimSet('move_p_m_zero_janitor')
                    RequestAnimDict('missfbi_s4mop')

                    while not HasAnimDictLoaded('missfbi_s4mop') do
                        if not isStillActive() then
                            RemoveAnimDict('missfbi_s4mop')
                            RemoveAnimSet('move_p_m_zero_janitor')
                            RemoveAnimSet('move_ped_wpn_mop')
                            RemoveAnimSet('move_ped_mop')
                            return
                        end
                        Wait(50)
                    end

                    local Ped = CPlayer().Ped
                    local Coords = CPlayer().Coords

                    mop = GAME.SpawnObject(`prop_cs_mop_s`, Coords - vec3(0.0, 0.0, 10.0), false)
                    if not isStillActive() then
                        if mop and mop > 0 and DoesEntityExist(mop) then
                            DeleteEntity(mop)
                        end
                        RemoveAnimDict('missfbi_s4mop')
                        RemoveAnimSet('move_p_m_zero_janitor')
                        RemoveAnimSet('move_ped_wpn_mop')
                        RemoveAnimSet('move_ped_mop')
                        return
                    end
                    self.mop = mop

                    SetPedMovementClipset(Ped, 'move_ped_mop', 0.25)

                    AttachEntityToEntity(mop, Ped, GetPedBoneIndex(Ped, 0xEB95), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)

                    PlayEntityAnim(mop, 'mop_idle', 'missfbi_s4mop', 1000.0, true, false, false, 0.0, 0)

                    ForceEntityAiAndAnimationUpdate(mop)
                    ForcePedAiAndAnimationUpdate(Ped, false, false)

                    SetPedWeaponMovementClipset(Ped, 'move_ped_wpn_mop')

                    RemoveAnimDict('missfbi_s4mop')
                    RemoveAnimSet('move_p_m_zero_janitor')
                    RemoveAnimSet('move_ped_wpn_mop')
                    RemoveAnimSet('move_ped_mop')
                end

                local useControl <const> = GAME.GetControl('context_primary')
                local busy = false

                local function onUse()
                    if busy or not isStillActive() then
                        return
                    end

                    local PlayerCoords <const> = CPlayer().Coords

                    for i = 1, #muds do
                        local mud = muds[i]

                        if mud.decal and not mud.cleaning and #(PlayerCoords - mud.coords) < 2.0 then
                            busy = true
                            mud.cleaning = true

                            local playerPed = CPlayer().Ped

                            local mudOffset = mud.coords - vec3(-1.0, 0.0, 0.0)
                            taskGoToCoords(playerPed, mudOffset, 120.0, function()
                                return not isStillActive()
                            end)
                            if not isStillActive() then
                                mud.cleaning = false
                                busy = false
                                return
                            end

                            RequestAnimDict('missfbi_s4mop')
                            while not HasAnimDictLoaded('missfbi_s4mop') do
                                if not isStillActive() then
                                    RemoveAnimDict('missfbi_s4mop')
                                    mud.cleaning = false
                                    busy = false
                                    return
                                end
                                Wait(50)
                            end

                            TaskPlayAnim(playerPed, 'missfbi_s4mop', 'idle_scrub', 4.0, -4.0, -1, 0, 0.0, false, false, false)
                            PlayEntityAnim(mop, 'idle_scrub_mop', 'missfbi_s4mop', 4.0, false, false, false, 0.0, 0)

                            RemoveAnimDict('missfbi_s4mop')

                            ForceEntityAiAndAnimationUpdate(mop)
                            ForcePedAiAndAnimationUpdate(playerPed, false, false)

                            while isStillActive() and GetScriptTaskStatus(playerPed, `SCRIPT_TASK_PLAY_ANIM`) == 0 do Wait(0) end
                            if not isStillActive() then
                                mud.cleaning = false
                                busy = false
                                return
                            end

                            Wait(1000)
                            if not isStillActive() then
                                mud.cleaning = false
                                busy = false
                                return
                            end
                            FadeDecalsInRange(mud.coords, 1.0, 4.0)

                            while isStillActive() and IsEntityPlayingAnim(playerPed, 'missfbi_s4mop', 'idle_scrub', 3) do Wait(0) end
                            if not isStillActive() then
                                mud.cleaning = false
                                busy = false
                                return
                            end

                            m:EmitServer('prisonerWorking')

                            local timeNow = GetGameTimer()
                            mud.lastClean = timeNow

                            RemoveDecal(mud.decal)
                            mud.decal = nil

                            mud.cleaning = false
                            busy = false

                            return
                        end
                    end
                end

                useControl:on('released', onUse)

                while isStillActive() do
                    local PlayerCoords = CPlayer().Coords

                    DisableControlAction(0, 22, true)
                    DisableControlAction(0, 24, true)
                    DisableControlAction(0, 25, true)
                    DisableControlAction(0, 140, true)
                    DisableControlAction(0, 141, true)
                    DisableControlAction(0, 142, true)
                    DisableControlAction(0, 257, true)
                    DisableControlAction(0, 263, true)
                    DisableControlAction(0, 264, true)

                    for i = 1, #muds do
                        local mud = muds[i]

                        if not busy and mud.decal and #(PlayerCoords - mud.coords) < 2.0 then
                            GAME.HelpText('Appuyez sur ~INPUT_context_primary~ pour nettoyer')
                        end
                    end

                    Wait(0)
                end

                useControl:removeListener('released', onUse)
            end)
        end,
        stop = function(self)
            local playerPed = CPlayer().Ped
            local mop = self.mop

            if mop and mop > 0 then
                if DoesEntityExist(mop) then
                    DeleteEntity(mop)
                end
                self.mop = 0
            end

            ResetPedMovementClipset(playerPed, 0.25)
            ResetPedWeaponMovementClipset(playerPed)

            for i = 1, #(self.muds or {}) do
                local mud = self.muds[i]

                if mud.decal and IsDecalAlive(mud.decal) then
                    RemoveDecal(mud.decal)
                    mud.decal = nil
                end
            end
        end
    },
    ['kitchen'] = {
        start = makeBasicMissionStart(function(_, missionId, isStillActive)
            local playerPed = CPlayer().Ped

            if missionId == `take_plate` then
                local freeDict = GAME.RequestAnimDict('mp_common')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(playerPed, 'mp_common', 'givetake1_a', 8.0, 8.0, 2000, 18, 0.0, false, false, false)
                freeDict()
                Wait(2000)
            elseif missionId == `cook` then
                TaskStartScenarioInPlace(playerPed, "PROP_HUMAN_BBQ", 0, false)
                Wait(8000)
                if isStillActive() then
                    ClearPedTasks(playerPed)
                end
            elseif missionId == `serve_dish` then
                local freeDict = GAME.RequestAnimDict('mp_common')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(playerPed, 'mp_common', 'givetake1_a', 8.0, 8.0, 2000, 18, 0.0, false, false, false)
                freeDict()
                Wait(2000)
                if not isStillActive() then return end

                m:EmitServer('prisonerWorking')
            end
        end),
        stop = function()
            local playerPed = CPlayer().Ped
            if IsPedUsingScenario(playerPed, "PROP_HUMAN_BBQ") then
                ClearPedTasks(playerPed)
            end
        end
    },
    ['tailoring'] = {
        start = makeBasicMissionStart(function(self, missionId, isStillActive)
            local Ped = CPlayer().Ped
            local Coords = CPlayer().Coords

            if missionId == `take_materials` then
                local freeDict = GAME.RequestAnimDict('mini@repair')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(Ped, 'mini@repair', 'fixing_a_ped', 8.0, 8.0, 4000, 18, 0.0, false, false, false)
                freeDict()
                Wait(4000)
                if not isStillActive() then return end

                local box = GAME.SpawnObject(`hei_prop_heist_box`, Coords - vec3(0.0, 0.0, 10.0))
                if not isStillActive() then
                    if box and DoesEntityExist(box) then DeleteEntity(box) end
                    return
                end

                freeDict = GAME.RequestAnimDict('anim@heists@box_carry@')
                if not isStillActive() then
                    freeDict()
                    if box and DoesEntityExist(box) then DeleteEntity(box) end
                    return
                end
                TaskPlayAnim(Ped, 'anim@heists@box_carry@', 'idle', 8.0, 8.0, -1, 51, 0.0, false, false, false)
                freeDict()

                self.box = box
                AttachEntityToEntity(box, Ped, GetPedBoneIndex(Ped, 0xEB95), 0.025, 0.08, 0.255, -145.0, 290.0, 0.0, false, false, false, false, 1, true)
            elseif missionId == `craft_patron` then
                local box = self.box

                self.box = nil
                if box and DoesEntityExist(box) then
                    DeleteEntity(box)
                end

                StopAnimTask(Ped, 'anim@heists@box_carry@', 'idle', -4.0)

                local freeDict = GAME.RequestAnimDict('anim@amb@clubhouse@tutorial@bkr_tut_ig3@')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(Ped, 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 'machinic_loop_mechandplayer', 8.0, 8.0, 5000, 18, 0.0, false, false, false)
                freeDict()
                Wait(5000)
                if not isStillActive() then return end

                box = GAME.SpawnObject(`hei_prop_heist_box`, Coords - vec3(0.0, 0.0, 10.0), false)
                if not isStillActive() then
                    if box and DoesEntityExist(box) then DeleteEntity(box) end
                    return
                end

                freeDict = GAME.RequestAnimDict('anim@heists@box_carry@')
                if not isStillActive() then
                    freeDict()
                    if box and DoesEntityExist(box) then DeleteEntity(box) end
                    return
                end
                TaskPlayAnim(Ped, 'anim@heists@box_carry@', 'idle', 8.0, 8.0, -1, 51, 0.0, false, false, false)
                freeDict()

                self.box = box
                AttachEntityToEntity(box, Ped, GetPedBoneIndex(Ped, 0xEB95), 0.025, 0.08, 0.255, -145.0, 290.0, 0.0, false, false, false, false, 1, true)
            elseif missionId == `craft_fabric` then
                local box = self.box

                self.box = nil
                if box and DoesEntityExist(box) then
                    DeleteEntity(box)
                end

                StopAnimTask(Ped, 'anim@heists@box_carry@', 'idle', -4.0)

                local freeDict = GAME.RequestAnimDict('anim@amb@clubhouse@tutorial@bkr_tut_ig3@')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(Ped, 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 'machinic_loop_mechandplayer', 8.0, 8.0, 5000, 18, 0.0, false, false, false)
                freeDict()
                Wait(5000)
                if not isStillActive() then return end

                m:EmitServer('prisonerWorking')
            end
        end, function()
            CPlayer.SetPedPropIndex(0, 0, 0, true)
        end),
        stop = function(self)
            local playerPed = CPlayer().Ped
            local box = self.box

            if box then
                self.box = nil
                if DoesEntityExist(box) then
                    DeleteEntity(box)
                end
                StopAnimTask(playerPed, 'anim@heists@box_carry@', 'idle', -4.0)
            end

            CPlayer.SetPedPropIndex(0, -1, -1, false)
        end
    },
    ['factory'] = {
        start = makeBasicMissionStart(function(self, missionId, isStillActive)
            local Ped = CPlayer().Ped
            local Coords = CPlayer().Coords

            if missionId == `study` then
                TaskStartScenarioInPlace(Ped, "WORLD_HUMAN_CLIPBOARD", 0, false)
                Wait(8000)
                if isStillActive() then
                    ClearPedTasks(Ped)
                end
            elseif missionId == `take_materials` then
                local freeDict = GAME.RequestAnimDict('mini@repair')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(Ped, 'mini@repair', 'fixing_a_ped', 8.0, 8.0, 4000, 18, 0.0, false, false, false)
                freeDict()
                Wait(4000)
                if not isStillActive() then return end

                local box = GAME.SpawnObject(`hei_prop_heist_box`, Coords - vec3(0.0, 0.0, 10.0), false)
                if not isStillActive() then
                    if box and DoesEntityExist(box) then DeleteEntity(box) end
                    return
                end

                freeDict = GAME.RequestAnimDict('anim@heists@box_carry@')
                if not isStillActive() then
                    freeDict()
                    if box and DoesEntityExist(box) then DeleteEntity(box) end
                    return
                end
                TaskPlayAnim(Ped, 'anim@heists@box_carry@', 'idle', 8.0, 8.0, -1, 51, 0.0, false, false, false)
                freeDict()

                self.box = box
                AttachEntityToEntity(box, Ped, GetPedBoneIndex(Ped, 0xEB95), 0.025, 0.08, 0.255, -145.0, 290.0, 0.0, false, false, false, false, 1, true)
            elseif missionId == `craft` then
                local box = self.box

                self.box = nil
                if box and DoesEntityExist(box) then
                    DeleteEntity(box)
                end

                StopAnimTask(Ped, 'anim@heists@box_carry@', 'idle', -4.0)

                local freeDict = GAME.RequestAnimDict('anim@amb@clubhouse@tutorial@bkr_tut_ig3@')
                if not isStillActive() then freeDict(); return end
                TaskPlayAnim(Ped, 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', 'machinic_loop_mechandplayer', 8.0, 8.0, 5000, 18, 0.0, false, false, false)
                freeDict()

                m:EmitServer('prisonerWorking')
            end
        end, function()
            CPlayer.SetPedPropIndex(0, 0, 0, true)
        end),
        stop = function(self)
            local playerPed = CPlayer().Ped
            local box = self.box

            if box then
                self.box = nil
                if DoesEntityExist(box) then
                    DeleteEntity(box)
                end
                StopAnimTask(playerPed, 'anim@heists@box_carry@', 'idle', -4.0)
            end

            if IsPedUsingScenario(playerPed, "WORLD_HUMAN_CLIPBOARD") then
                ClearPedTasks(playerPed)
            end

            CPlayer.SetPedPropIndex(0, -1, -1, false)
        end
    }
}

local works = {}

local function buildWorks()
    for _, work in pairs(works) do
        if work.unload then
            work:unload()
        end
    end

    table.wipe(works)

    for _, workCfg in ipairs(CFG.Works or {}) do
        local actions = worksActions[workCfg.id]

        if not actions then
            IO.Warn(('Prison: unknown work "%s", it has no behaviour'):format(tostring(workCfg.id)))
            goto continue
        end

        do
            local bossCoords <const> = workCfg.bossCoords

            local work = {
                label = workCfg.label,
                dialogues = { ['work-info'] = workCfg.workInfo },
                boss = {
                    name = workCfg.bossName,
                    model = GetHashKey(workCfg.bossModel),
                    coords = vec3(bossCoords.x, bossCoords.y, bossCoords.z),
                    heading = bossCoords.w,
                    defaultComp = workCfg.bossDefaultComp,
                    scenarioName = workCfg.bossScenario ~= '' and workCfg.bossScenario or nil,
                    animDict = workCfg.bossAnimDict ~= '' and workCfg.bossAnimDict or nil,
                    animName = workCfg.bossAnimName,
                },
            }

            if #(workCfg.mudsCoords or {}) > 0 then
                local coords = {}

                for _, mud in ipairs(workCfg.mudsCoords) do
                    coords[#coords + 1] = mud.coords
                end

                work.mudsInfo = { respawnDelay = workCfg.mudsRespawnDelay, coords = coords }
            end

            if #(workCfg.missions or {}) > 0 then
                local missions = {}

                for _, mission in ipairs(workCfg.missions) do
                    missions[#missions + 1] = {
                        id = GetHashKey(mission.id),
                        text = mission.text,
                        helpText = mission.helpText,
                        coords = vec3(mission.coords.x, mission.coords.y, mission.coords.z),
                        heading = mission.coords.w,
                    }
                end

                work.missions = missions
            end

            for actionName, action in pairs(actions) do
                work[actionName] = action
            end

            works[workCfg.id] = work
        end

        :: continue ::
    end
end

m:On('settingsInit', function()
    buildWorks()
    settingsReady = true
end)

local function startWork(workName)
    local work = works[workName]
    if not work then return end

    m:EmitServer('prisonerStartWork', workName)

    prisonerState.work = workName
    work._workGen = (work._workGen or 0) + 1
    work.active = true
    work:start()
end

local function stopWork(workName)
    local work = works[workName]
    if not work then return end

    work._workGen = (work._workGen or 0) + 1
    work.active = nil
    if work.stop then work:stop() end
    prisonerState.work = nil

    m:EmitServer('prisonerEndWork')
end

function m.DisablePrison(disabled)
    prisonDisabled = disabled
end

function m.PauseEscapeCheck(toggle)
    isEscapeCheckPaused = toggle
    IO.Debug(('Escape check paused: %s'):format(toggle))
end

local PRISON_NPC_INTERACTION_DISTANCE <const> = 2.0

local function openWorkDialogue(data)
    local work = works[data.workName]
    local workDialogues

    if prisonerState.work then
        if prisonerState.work == data.workName then
            workDialogues = {
                {
                    id = 'intro',
                    text = ("~b~%s~s~: Tu souhaites arrêter ?"):format(work.boss.name),
                    answers = { { text = 'Oui', to = 'bye' }, { text = 'Non', exit = true } },
                },
                {
                    id = 'bye',
                    text = ("~b~%s~s~: Arrache toi maintenant."):format(work.boss.name),
                    answers = { { text = 'OK', exit = function()
                        stopWork(prisonerState.work)
                    end } },
                }
            }
        else
            workDialogues = {
                {
                    text = ("~b~%s~s~: Tu travailles déjà ailleurs, dégages !"):format(work.boss.name),
                    answers = { { text = 'OK', exit = true } },
                }
            }
        end
    else
        workDialogues = {
            {
                id = 'intro',
                text = ("~b~%s~s~: Yo man, je suis le chef des travaux de\n~y~%s~s~, tu souhaites travailler ici ?"):format(work.boss.name, work.label),
                answers = { { text = 'Oui', to = 'work-start' }, { text = 'Non', exit = true } },
            },
            {
                id = 'work-start',
                text = ("~b~%s~s~: %s"):format(work.boss.name, work.dialogues['work-info']),
                answers = { { text = 'OK', exit = function()
                    startWork(data.workName)
                end } },
            }
        }
    end

    rageMenu.DialogueUI(workDialogues):Start(data.entity)
end

local function openJailDialogue(data)
    local jailDialogues = {
        {
            id = 'intro',
            text = "~b~Jonas~s~: Bonjour, vous souhaitez placer une personne en détention ?",
            answers = { { text = 'Oui', to = function(d)
                if not canPutInPrison() then
                    return 'fail-authorization'
                end

                local player, distance = GAME.GetClosestPlayer()
                if distance == -1 and DEV then player, distance = PlayerId(), 1.0 end

                if distance ~= -1 and distance <= 3.0 then
                local playerServerId = GetPlayerServerId(player)
                d.vars.playerServerId = playerServerId

                local p = promise.new()

                m:TriggerServerCallback('getPlayerRpName', function(fullName)
                    local confirmTargetD = d.dialogues[2]
                    confirmTargetD.text = confirmTargetD.text:format(fullName)

                    local jailD = d.dialogues[5]
                    jailD.text = jailD.text:format(fullName)

                    p:resolve()
                end, playerServerId)

                Citizen.Await(p)

                return 'confirm-target'
                else
                    return 'fail-target'
                end
            end }, { text = 'Non, je ne suis pas là pour ça.', exit = true } }
        },
        {
            id = 'confirm-target',
            text = "~b~Jonas~s~: Le futur détenu s'appelle %s c'est bien ça ?",
            answers = { { text = 'Oui', to = 'jail' }, { text = 'Non', to = 'fail-target' } }
        },
        {
            id = 'fail-authorization',
            text = "~b~Jonas~s~: Vous devez être au minimum ~y~Lieutenant~s~ pour pouvoir\n placez une personne en détention.",
            answers = { { text = "OK", exit = true } }
        },
        {
            id = 'fail-target',
            text = "~b~Jonas~s~: Merci de me présenter la personne cible en face.",
            answers = { { text = "OK", exit = true } }
        },
        {
            id = 'jail',
            text = "~b~Jonas~s~: %s va être envoyé en détention dès maintenant !",
            answers = { { text = "Parfait, au revoir.", exit = function(d)
                local p = promise.new()
                local inputBox = SEED.Classes.InputBox("Nombre d'années de prison :", { type = "number", maxCharacters = 10, text = 5 })

                inputBox:on("confirmed", function(result)
                    inputBox:Close()

                    p:resolve(result)
                end)

                inputBox:on("cancelled", function()
                    p:resolve(nil)
                end)

                local years = tonumber(Citizen.Await(p))

                if not years then
                    GAME.Notification('Nombre entrée invalide !')
                    return
                end

                if years < 1 then
                    GAME.Notification('Vous ne pouvez pas appliquer moins de 1 an de prison !')
                    return
                end

                if years > 15 then
                    GAME.Notification('Vous ne pouvez pas appliquer plus de 15 ans de prison !')
                    return
                end

                m:EmitServer('sendInPrison', d.vars.playerServerId, years)
            end } }
        }
    }

    rageMenu.DialogueUI(jailDialogues):Start(data.entity)
end

local function openChefDialogue(data)
    local chefDialogues = {
        {
            id = 'intro',
            text = "~b~Kevin~s~: Bonjour, vous souhaitez prendre un plateau repas ?",
            answers = { { text = 'Oui', exit = function()
                m:EmitServer('getMeal')
            end }, { text = 'Non, merci.', exit = true } }
        }
    }

    rageMenu.DialogueUI(chefDialogues):Start(data.entity)
end

function m.GetPrisonPedInteractions(role)
    if role == 'jailer' then
        return {
            {
                icon = 'link',
                label = 'Placer en détention',
                onSelect = function(ctx)
                    openJailDialogue({ entity = ctx.entity })
                end,
                showWhen = function()
                    return not isPrisoner and isPrisonFriendly()
                end
            }
        }
    end

    if role == 'chef' then
        return {
            {
                icon = 'hamburger',
                label = 'Parler',
                onSelect = function(ctx)
                    openChefDialogue({ entity = ctx.entity })
                end,
                showWhen = function()
                    return isPrisoner
                end
            }
        }
    end

    return nil
end

local workBossNpcs = {}

local function spawnWorkBosses()
    for _, bossNpc in pairs(workBossNpcs) do
        bossNpc:Destroy()
    end

    table.wipe(workBossNpcs)

    for workName, work in pairs(works) do
        local boss = work.boss

        local bossNpc = npcs.CreateLocalNpc(boss.model, boss.coords, boss.heading, "Boss de prison", {
            {
                icon = 'message-circle-more',
                label = 'Parler',
                onSelect = function(ctx)
                    openWorkDialogue({ entity = ctx.entity, workName = workName })
                end,
                showWhen = function()
                    return isPrisoner
                end
            }
        }, PRISON_NPC_INTERACTION_DISTANCE)
        workBossNpcs[workName] = bossNpc

        bossNpc:on('streamedIn', function(ped)
            if boss.defaultComp then
                SetPedDefaultComponentVariation(ped)
            end

            FreezeEntityPosition(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
            SetEntityInvincible(ped, true)

            SetPedRelationshipGroupHash(ped, bolingbrokePrisonersGroupHash)

            boss.pedHandle = ped

            if boss.animDict then
                local freeDict = GAME.RequestAnimDict(boss.animDict)
                TaskPlayAnim(ped, boss.animDict, boss.animName, 8.0, 8.0, -1, 1, 0.0, false, false, false)
                freeDict()
            elseif boss.scenarioName then
                TaskStartScenarioInPlace(ped, boss.scenarioName, 0, false)
            end
        end)

        if work.load then
            work:load()
        end

        bossNpc:on('streamedOut', function()
            boss.pedHandle = nil
        end)
    end
end

m:On('settingsChanged', function(changed)
    if not m.bolingbrokeGuardsGroupHash then
        return
    end

    if worldEditorMod.HasSettingChanged(changed, 'Works') then
        if prisonerState.work then
            stopWork(prisonerState.work)
        end

        buildWorks()
        spawnWorkBosses()
    end
end)

m:Thread(function()
    do
        local _, groupHash = AddRelationshipGroup('BOLLINGBROKE_PRISONERS')
        bolingbrokePrisonersGroupHash = groupHash
    end

    do
        local _, groupHash = AddRelationshipGroup('BOLLINGBROKE_GUARDS')
        m.bolingbrokeGuardsGroupHash = groupHash
    end

    SetRelationshipBetweenGroups(3, `PLAYER`, bolingbrokePrisonersGroupHash)
    SetRelationshipBetweenGroups(3, bolingbrokePrisonersGroupHash, `PLAYER`)

    SetRelationshipBetweenGroups(4, `PLAYER`, m.bolingbrokeGuardsGroupHash)
    SetRelationshipBetweenGroups(4, m.bolingbrokeGuardsGroupHash, `PLAYER`)

    while not settingsReady do
        Wait(100)
    end

    spawnWorkBosses()
end)

local function getGuardNodes()
    local manager = worldEditorMod.GetNodeManager('prison-guards')
    return manager and manager:GetAllNodes() or {}
end

worldEditorMod.OnWorldNet(m, 'guardGotKilled', function(idx, elapsedMs)
    local guardNode = getGuardNodes()[idx]
    if not guardNode then return end

    local newDeadGt = GetGameTimer() - (tonumber(elapsedMs) or 0)
    if guardNode.deadGt and newDeadGt <= guardNode.deadGt + 1000 then
        return
    end

    guardNode.deadGt = newDeadGt

    if guardNode.pedHandle then
        SetPedArmour(guardNode.pedHandle, 0)
        SetEntityHealth(guardNode.pedHandle, 0)
    end
end)

local function isGuardFriendly()
    if isPrisonFriendly() then
        return true
    end

    local currentJobs = jobsbuilder.GetCurrentJobs()
    local ambulanceSchema = jobsbuilder.Schema('ambulance')

    for i = 1, #currentJobs do
        if ambulanceSchema:IsJobActive(currentJobs[i]) then
            return true
        end
    end

    return false
end

m:Thread(function()
    while true do
        local playersToGuardRelationship = GetRelationshipBetweenGroups(`PLAYER`, m.bolingbrokeGuardsGroupHash)
        if playersToGuardRelationship == 4 then
            if isGuardFriendly() then
                SetRelationshipBetweenGroups(0, `PLAYER`, m.bolingbrokeGuardsGroupHash)
                SetRelationshipBetweenGroups(0, m.bolingbrokeGuardsGroupHash, `PLAYER`)
            end
        else
            if not isGuardFriendly() then
                SetRelationshipBetweenGroups(4, `PLAYER`, m.bolingbrokeGuardsGroupHash)
                SetRelationshipBetweenGroups(4, m.bolingbrokeGuardsGroupHash, `PLAYER`)
            end
        end

        for guardId, guardNode in pairs(getGuardNodes()) do
            if not guardNode.deadGt then
                if guardNode.pedHandle then
                    if IsEntityDead(guardNode.pedHandle) then
                        guardNode.deadGt = GetGameTimer()

                        m:EmitServer('guardKilled', guardId)
                    end
                end
            else
                if GetGameTimer() - guardNode.deadGt >= CFG.GuardsRespawnDelay * 1000 then
                    guardNode:Respawn()
                end
            end
        end

        Wait(1000)
    end
end)

m:OnNet('setPrisoner', function(expiration)
    isPrisoner = true
    prisonerState.expiration = expiration
end)

SEED.On('playerSpawned', function()
    if isPrisoner then
        local skinPrison = CFG.PrisonerOutfit[CPlayer.IsPedMale() and 'male' or 'female']
        CPlayer.ApplyPartialSkin(skinPrison)
    end
end)

m:OnNet('updatePrisonerExpiration', function(expiration)
    prisonerState.expiration = expiration
end)

local activeIntroPrisonerNpc = nil

local function destroyIntroPrisonerNpc()
    if activeIntroPrisonerNpc then
        activeIntroPrisonerNpc:Destroy()
        activeIntroPrisonerNpc = nil
    end
end

AddEventHandler('onResourceStop', function(resName)
    if CURRENT_RESOURCE ~= resName then return end

    for _, work in pairs(works) do
        if work.unload then
            work:unload()
        end
    end

    if inPrisonerIntro then
        SetPlayerControl(CPlayer().ID, true, 1 << 8)
        doors.SetDoorsEnabled(true)
    end
end)

local function walkRoute(ped, origin, points, first, last)
    local isPlayer = ped == CPlayer().Ped
    local abortFn = isPlayer and function() return not inPrisonerIntro end or nil
    for i = first, last do
        if not ped or ped == 0 or not DoesEntityExist(ped) then return end
        if isPlayer and not inPrisonerIntro then return end

        local from, step = points[i - 1] or origin, points[i]

        taskGoToCoords(ped, step, GetHeadingFromVector_2d(step.x - from.x, step.y - from.y), abortFn)
    end
end

m:OnNet('newPrisoner', function(expiration)
    local PlayerID, playerPed = CPlayer().ID, CPlayer().Ped

    local manager = worldEditorMod.GetNodeManager('prison-intakes')
    local _, intake = next(manager and manager:GetAllNodes() or {})

    if not intake or not intake.route or #intake.route < 2 then
        intake = CFG.Intake
    end

    local route = intake.route
    local lockerStop = intake.lockerStop or #route

    inPrisonerIntro = true

    isPrisoner = true
    prisonerState.expiration = expiration

    SetPlayerControl(PlayerID, false, 1 << 8)
    GAME.Teleport(playerPed, route[1])
    SetEntityHeading(playerPed, GetHeadingFromVector_2d(route[2].x - route[1].x, route[2].y - route[1].y))
    doors.SetDoorsEnabled(false)

    local introPrisonerSpawnCoords, introPrisonerSpawnHeading = intake.guideCoords.xyz, intake.guideCoords.w

    destroyIntroPrisonerNpc()
    local prisonerNpc = npcs.CreateLocalNpc(GetHashKey(intake.guideModel), introPrisonerSpawnCoords, introPrisonerSpawnHeading, "Garde")
    activeIntroPrisonerNpc = prisonerNpc
    prisonerNpc:on('streamedIn', function(introPrisonerPed)
        SetPedDefaultComponentVariation(introPrisonerPed)

        SetPedRelationshipGroupHash(introPrisonerPed, bolingbrokePrisonersGroupHash)

        TaskStartScenarioInPlace(introPrisonerPed, 'WORLD_HUMAN_LEANING', 0, false)

        if not inPrisonerIntro then return end

        SEED.PlaySoundFile('prisoner_intro.ogg', E.SoundTypes.MUSIC, 0.5)

        walkRoute(playerPed, route[1], route, 2, lockerStop)

        if not inPrisonerIntro then return end

        local skinPrison = CFG.PrisonerOutfit[CPlayer.IsPedMale() and 'male' or 'female']
        CPlayer.ApplyPartialSkin(skinPrison)

        walkRoute(playerPed, route[1], route, lockerStop + 1, #route)

        if not inPrisonerIntro then return end

        do
            local cam = GAME.CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', vec3(1910.106201, 2590.505127, 247.168671), vec3(-50.790310, -0.0, 90.993637), GetFinalRenderedCamFov(), false, 2)
            SetCamActive(cam, true)
            RenderScriptCams(true, true, 3000, true, false, false)
            Wait(3000)

            do
                local endGT = GetGameTimer() + (3000 + 5000)
                local textColor <const> = { 255, 255, 255, 255 }

                while endGT > GetGameTimer() and inPrisonerIntro do
                    GAME.DrawText('Bienvenue au ~y~Pénitencier de Bolingbroke~s~',  vec2(0.5, 0.1), 1.2, 1, textColor, true)
                    Wait(0)
                end
            end

            RenderScriptCams(false, true, 3000, true, false, false)
            GAME.DestroyCam(cam)
        end

        if not inPrisonerIntro then return end

        local guideRoute = intake.guideRoute

        FreezeEntityPosition(introPrisonerPed, false)
        walkRoute(introPrisonerPed, introPrisonerSpawnCoords, guideRoute, 1, #guideRoute)
        TaskTurnPedToFaceEntity(introPrisonerPed, playerPed, -1)

        if inPrisonerIntro then
            local introDialogue = rageMenu.DialogueUI(INTRO_DIALOGUES):Start(introPrisonerPed)

            while introDialogue:InProgress() do
                if not inPrisonerIntro then
                    introDialogue:Stop()
                end

                Wait(0)
            end
        end

        if not inPrisonerIntro then return end

        m:Thread(function()
            local back = {}

            for i = #guideRoute - 1, 1, -1 do
                back[#back + 1] = guideRoute[i]
            end

            if DoesEntityExist(introPrisonerPed) then
                walkRoute(introPrisonerPed, guideRoute[#guideRoute], back, 1, #back)
                taskGoToCoords(introPrisonerPed, introPrisonerSpawnCoords, introPrisonerSpawnHeading)
            end
            if DoesEntityExist(introPrisonerPed) then
                TaskStartScenarioInPlace(introPrisonerPed, 'WORLD_HUMAN_LEANING', 0, false)
                FreezeEntityPosition(introPrisonerPed, true)
                Wait(1500)
            end
            if activeIntroPrisonerNpc == prisonerNpc then
                destroyIntroPrisonerNpc()
            end
        end)

        SetPlayerControl(PlayerID, true, 1 << 8)
        doors.SetDoorsEnabled(true)
        m:EmitServer('prisonerIntroFinished')

        inPrisonerIntro = false
    end)
end)

local function freePrisoner(escaped)
    local playerPed = CPlayer().Ped

    if inPrisonerIntro then
        inPrisonerIntro = false

        SetPlayerControl(CPlayer().ID, true, 1 << 8)
        doors.SetDoorsEnabled(true)
        ClearPedTasksImmediately(playerPed)
    end
    destroyIntroPrisonerNpc()

    if prisonerState.work then
        stopWork(prisonerState.work)
    end

    isPrisoner = false
    table.wipe(prisonerState)

    doors.SetDoorsEnabled(true)

    if not escaped then
        GAME.Teleport(playerPed, vec3(1850.14, 2585.98, 45.67), { noOffset = true })
        SetEntityHeading(playerPed, 270.0)

        local GM_DATA = CPlayer.Get("GM")
        if GM_DATA.character then
            CPlayer.ApplySkin(GM_DATA.character.skin, true)
        end
    end
end

m:OnNet('freePrisoner', function()
    freePrisoner(false)
end)

local bollingbroke

local function buildBollingbrokePerimeter()
    if bollingbroke then
        bollingbroke:destroy()
    end

    local perimeter = {}

    for _, point in ipairs(CFG.BolingbrokeArea or {}) do
        perimeter[#perimeter + 1] = vec2(point.x, point.y)
    end

    bollingbroke = polyzone.PolyZone:Create(perimeter, {
        name = 'bollingbroke',
        minZ = 41.0,
        maxZ = 250.0,
        gridDivisions = 200
    })
end

m:On('settingsChanged', function(changed)
    if not bollingbroke then
        return
    end

    if worldEditorMod.HasSettingChanged(changed, 'BolingbrokeArea') then
        buildBollingbrokePerimeter()
    end
end)

m:Thread(function()
    while not settingsReady do
        Wait(100)
    end

    buildBollingbrokePerimeter()

    while true do
        if bollingbroke then
            local _isInBollingbroke = bollingbroke:isPointInside(CPlayer().Coords)

            if _isInBollingbroke ~= isInBollingbroke then
                if isInBollingbroke ~= nil then
                    m:Emit(('%sBollingbroke'):format(_isInBollingbroke and 'entered' or 'exited'))
                end

                isInBollingbroke = _isInBollingbroke
            end
        end

        Wait(250)
    end
end)

local mirradorsAttacking = false
local exitedBollingbrokeGT = 0

local function stopMirradorsAttack()
    mirradorsAttacking = false

    for _, guardNode in pairs(getGuardNodes()) do
        if guardNode.pedHandle then
            ClearPedTasks(guardNode.pedHandle)

            if guardNode.grounded then
                TaskStartScenarioInPlace(guardNode.pedHandle, 'WORLD_HUMAN_COP_IDLES', 0, false)
            end
        end
    end
end

m:Thread(function()
    while true do
        if isInBollingbroke then
            if not mirradorsAttacking and not isGuardFriendly() then
                if CPlayer().InVehicle then
                    local vehModel = GetEntityModel(CPlayer().Vehicle)

                    if IsThisModelAHeli(vehModel) then
                        mirradorsAttacking = true
                        prisonerState.escaping = true

                        for _, guardNode in pairs(getGuardNodes()) do
                            if guardNode.pedHandle then
                                TaskCombatPed(guardNode.pedHandle, CPlayer().Ped, 0, 16)
                            end
                        end
                    end
                end
            end
        else
            if mirradorsAttacking and GetGameTimer() - exitedBollingbrokeGT >= 30000 then
                stopMirradorsAttack()
            end

            if isPrisoner and not prisonDisabled then
                if not prisonerState.escaping and not inPrisonerIntro and not isEscapeCheckPaused then
                    SetEntityCoords(CPlayer().Ped, 1761.22, 2552.44, 45.56, false, false, false, false)
                end
            end
        end

        Wait(500)
    end
end)

m:Thread(function()
    local textColor <const> = { 255, 255, 255, 255 }

    while true do
        if isPrisoner and not prisonDisabled then
            if not inPrisonerIntro then
                local timeLeft

                if prisonerState.expiration > 0 then
                    local timeLeftTs = prisonerState.expiration - GetCloudTimeAsInt()
                    timeLeft = SEED.SecondsToLocalizedString(timeLeftTs)
                else
                    timeLeft = 'Indéterminée'
                end

                GAME.DrawText(('Temps restant : %s'):format(timeLeft), vec2(0.5, 0.02), 0.7, 1, textColor, true)
            end

            Wait(0)
        else
            Wait(500)
        end
    end
end)

m:On('exitedBollingbroke', function()
    exitedBollingbrokeGT = GetGameTimer()

    if isPrisoner and not prisonDisabled and prisonerState.escaping then
        m:TriggerServerCallback("prisonerEscaped", function(escaped)
            if escaped then
                freePrisoner(true)
            end
        end)
    end
end)

SEED.On('playerDied', function()
    if mirradorsAttacking then
        prisonerState.escaping = nil
        stopMirradorsAttack()
    end
end)

m:OnStart(function()
    if settingsReady and not bollingbroke then
        buildBollingbrokePerimeter()
    end
    if settingsReady and m.bolingbrokeGuardsGroupHash and next(workBossNpcs) == nil then
        spawnWorkBosses()
    end
end)

m:OnStop(function()
    if prisonerState.work then
        stopWork(prisonerState.work)
    end

    for _, work in pairs(works) do
        if work.unload then
            work:unload()
        end
    end

    if inPrisonerIntro then
        inPrisonerIntro = false
        ClearPedTasksImmediately(CPlayer().Ped)
        SetPlayerControl(CPlayer().ID, true, 1 << 8)
        doors.SetDoorsEnabled(true)
    end

    destroyIntroPrisonerNpc()

    for _, bossNpc in pairs(workBossNpcs) do
        bossNpc:Destroy()
    end
    table.wipe(workBossNpcs)

    if bollingbroke then
        bollingbroke:destroy()
        bollingbroke = nil
    end
end)
