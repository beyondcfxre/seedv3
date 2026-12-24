--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('tattoo')
local CFG = s:Get('cfg')

local target = Modules.Get('target')
local tattoosMod = Modules.Get('tattoos-gta5')

local currentChairId = nil
local lastClothes = nil
local lastCoords = nil
local isHandledByTattooist = false
local currentCam = nil

m.tattooChairsById = {}
m.tattooBusyChairs = {}

s.chairAnims = {
    front = { dict = 'amb@world_human_sunbathe@male@front@idle_a', anim = 'idle_a' },
    back = { dict = 'amb@world_human_sunbathe@male@back@idle_a', anim = 'idle_a' }
}

local function leaveChair(force)
    if not currentChairId then
        return
    end

    local chair = m.tattooChairsById[currentChairId]
    currentChairId = nil

    local playerPed = CPlayer().Ped

    ClearPedTasks(playerPed)
    SetPedCanLegIk(playerPed, true)
    SetPedLegIkMode(playerPed, 2)

    if lastClothes then
        CPlayer.ApplyPartialSkin(lastClothes, true)
        lastClothes = nil
    end

    if lastCoords then
        SetEntityCoordsNoOffset(playerPed, lastCoords.x, lastCoords.y, lastCoords.z, false, false, false)
        lastCoords = nil
    end

    if currentCam then
        s.DestroyCam(currentCam)
        currentCam = nil
    end

    if chair and chair.customerZone then
        chair.customerZone:ResumeHelp()
    end

    isHandledByTattooist = false

    if not force then
        m:EmitServer('tattoo:leftChair')
    end
end

local function tryToEnterChair(chairId)
    if currentChairId then
        return
    end

    local chair = m.tattooChairsById[chairId]
    if not chair then
        return
    end

    local coords = chair.coords

    local canEnterPromise = promise.new()
    m:TriggerServerCallback('tattoo:canEnterChair', function(canEnter)
        canEnterPromise:resolve(canEnter)
    end, chairId)

    if not Citizen.Await(canEnterPromise) then
        GAME.Notification(i18n('tattoo_cannot_sit_here'))
        return
    end

    currentChairId = chairId
    chair.customerZone:PauseHelp()

    lastClothes = tattoosMod.GetClothes()
    tattoosMod.RemoveClothes()

    lastCoords = CPlayer().Coords

    local playerPed <const> = CPlayer().Ped
    SetPedCanLegIk(playerPed, false)
    SetPedLegIkMode(playerPed, 0)

    local freeBackAnimDict = GAME.RequestAnimDict(s.chairAnims.back.dict)
    local freeFrontAnimDict = GAME.RequestAnimDict(s.chairAnims.front.dict)
    local animFlags <const> = rageE.AF.TURN_OFF_COLLISION | rageE.AF.LOOPING | rageE.AF.NOT_INTERRUPTABLE | rageE.AF.HIDE_WEAPON
    TaskPlayAnimAdvanced(playerPed, s.chairAnims.back.dict, 'idle_a', coords.x, coords.y, coords.z + 1.0, 0.0, 0.0, Utils.Math.GetOppositeHeading(coords.w), 8.0, -8.0, -1, animFlags)

    m:ThreadNow(function()
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

        while currentChairId do
            GAME.DisableAllAddonControlActions(E.AddonControlGroups.DEFAULT)

            if not isHandledByTattooist then
                GAME.HelpText(i18n('tattoo_wait_for_artist'))

                if IsControlJustPressed(0, 194) then
                    leaveChair(false)
                end
            else
                GAME.HelpText(i18n('tattoo_taking_care_of_you'))
            end

            Wait(0)
        end

        freeFrontAnimDict()
        freeBackAnimDict()
        CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    end)
end

function s.IsChairFree(chairId)
    return m.tattooBusyChairs[chairId] == nil
end

function s.RegisterChair(societyId, index, coords)
    local chairId = societyId .. ':' .. index
    local chair = { coords = coords, societyId = societyId, index = index }
    m.tattooChairsById[chairId] = chair

    local zoneCoords = coords.xyz - vec3(0.0, 0.0, 0.5)

    local customerZone = target.Circle({ coords = zoneCoords, radius = 1.0 }, { mode = 'prompt' })
    local customerPrompt = customerZone:AddOption(i18n('tattoo_wait_option'))

    customerPrompt:on('select', function()
        tryToEnterChair(chairId)
    end)

    chair.customerZone = customerZone

    local employeeZone = target.Circle({ coords = zoneCoords, radius = 1.5 }, {
        mode = 'prompt',
        promptControl = rageE.Controls.INPUT_ARREST,
        promptOffset = coords.xyz + vec3(0.0, 0.0, 0.7) - zoneCoords
    })

    employeeZone:ShowWhen(function()
        return CPlayer.GetCharacterSociety(societyId) ~= nil
    end)

    local employeePrompt = employeeZone:AddOption(i18n('tattoo_take_customer'))

    employeePrompt:on('select', function()
        if s.IsChairFree(chairId) then
            GAME.Notification(i18n('tattoo_no_customer_on_chair'))
            return
        end

        s.HandleCustomer(chairId, function()
            employeeZone:PauseHelp()

            m:Once('tattooSessionLeft', function()
                employeeZone:ResumeHelp()
            end)
        end)
    end)

    chair.employeeZone = employeeZone
end

function s.UnregisterChairs(societyId)
    for chairId, chair in pairs(m.tattooChairsById) do
        if chair.societyId == societyId then
            if chair.customerZone then
                chair.customerZone:Destroy()
            end

            if chair.employeeZone then
                chair.employeeZone:Destroy()
            end

            m.tattooChairsById[chairId] = nil
            m.tattooBusyChairs[chairId] = nil
        end
    end
end

m:OnNet('tattoo:setPlayerAsHandled', function()
    isHandledByTattooist = true
end)

m:OnNet('tattoo:leaveChair', function()
    leaveChair(true)
end)