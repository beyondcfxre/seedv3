--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pets-gta5")
local CFG <const> = m:CFG()

local UPKEEP_INTERVAL <const> = 1000

local targetMod = Modules.Get("target")
local paymentGateway = Modules.Get("payment-gateway-gta5")
local personalMenu = Modules.Get("personalmenu")
local emotes = Modules.Get("emotes-gta5")
local petsShop = Modules.Get("pets-shop-gta5")

local worldEditorMod = Modules.Get("world-editor")

local FACE_ENTITY_TIMEOUT <const> = 3000
local FACE_BOTH_ENTITIES_TIMEOUT <const> = 2000
local FEED_ANIMATION_DURATION <const> = 4000

local BALL_THROW_DICT <const> = "weapons@first_person@aim_rng@generic@projectile@grenade_str"
local BALL_THROW_ANIM <const> = "throw_m_fb_right"
local BALL_THROW_DURATION <const> = 1200
local BALL_HAND_BONE <const> = 28422
local BALL_PICKUP_DICT <const> = "random@domestic"
local BALL_PICKUP_ANIM <const> = "pickup_low"

local ERRORS <const> = {
    [0x1] = 'generic_error',
    [0x3] = 'pet_needs_veterinary',
    [0x4] = 'not_enough_money_for_veterinary',
    [0x5] = 'pet_does_not_need_veterinary',
    [0x6] = 'pet_needs_name',
}

local function getErrorMessage(errorCode)
    if errorCode == 0x2 then
        return i18n('cannot_call_more_pets', CFG.MaxAlivePetsPerCharacter)
    end

    local localeKey = ERRORS[errorCode]

    return localeKey and i18n(localeKey) or nil
end

local isAnimationBusy = false
local isLocalPetsThreadRunning = false


local ballTarget = nil
local openPetMenu

local lastAttackerReportedAt = 0

local localPets = {}

local function playWhistleAnimation()
    isAnimationBusy = true
    local freeAnimDict = GAME.RequestAnimDict("rcmnigel1c")
    TaskPlayAnim(CPlayer().Ped, "rcmnigel1c", "hailing_whistle_waive_a", 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
    freeAnimDict()
    Wait(2000)
    isAnimationBusy = false
end

local function createPetBlip(petDbId)
    local pet <const> = localPets[petDbId]
    if not pet then
        return
    end

    GAME.RegisterBlip(pet.ped)
        :SetSprite(463)
        :SetColour(0)
        :SetName(pet.name)
        :Init()
end

local function createPetInteraction(petDbId, ped, name, clPet)
    clPet.target = targetMod.Entity(ped, { distance = 2.0, mode = 'prompt' })
    clPet.target:AddOption(i18n('open_menu', name), "paw-print"):on('select', function()
        openPetMenu(petDbId)
    end)
end

local function invokePet(petDbId, cb)
    m:TriggerServerCallback("invokePet", function(errorCode, petNetId, petStatuses)
        isAnimationBusy = false

        if errorCode then
            GAME.Notification(getErrorMessage(errorCode))
            return
        end

        if not petNetId then return end
        cb(petNetId, petStatuses)
    end, petDbId)
end

local function dismissPet(petDbId, cb)
    m:TriggerServerCallback("dismissPet", function(errorCode)
        isAnimationBusy = false

        if errorCode then
            GAME.Notification(getErrorMessage(errorCode))
            return
        end

        cb()
    end, petDbId)
end

local function invokeLocalPetsThread()
    if isLocalPetsThreadRunning then return end
    isLocalPetsThreadRunning = true
    IO.Debug("Starting local pets thread")

    m:ThreadNow(function()
        local petTagTextColor <const> = {240, 240, 240, 255}
        local deadPetTagTextColor <const> = {224, 50, 50, 255}

        while isLocalPetsThreadRunning do
            for petDbId, localPet in pairs(localPets) do
                if not DoesEntityExist(localPet.ped) then
                    localPets[petDbId] = nil
                    localPet.target:Destroy()

                    m:EmitServer("petTooFar", petDbId)
                    goto continue
                end

                if not localPet.isDead and IsEntityDead(localPet.ped) then
                    localPet.isDead = true
                    GAME.Notification(i18n('pet_is_dead', localPet.name))
                end

                if (GetGameTimer() - (localPet.upkeptAt or 0)) > UPKEEP_INTERVAL then
                    localPet.upkeptAt = GetGameTimer()

                    local entityOwner <const> = NetworkGetEntityOwner(localPet.ped)
                    local hasMigrated <const> = localPet.entityOwner ~= nil and localPet.entityOwner ~= entityOwner
                    localPet.entityOwner = entityOwner

                    if hasMigrated and not localPet.isDead then
                        m:EmitServer("petLost", petDbId)
                    end
                end

                if not IsPauseMenuActive() then
                    local renderCoords = GetEntityCoords(localPet.ped, false) + vec3(0.0, 0.0, 1.0)
                    GAME.DrawText3D(localPet.name, renderCoords, 0.6, 0, localPet.isDead and deadPetTagTextColor or petTagTextColor)
                end

                :: continue ::
            end

            Wait(0)
        end

        IO.Debug("Stopping local pets thread")
    end)
end

function m.CreatePetsMenu(pets, parentMenu)
    local menu <const> = SEED.Classes.xMenu("pets_menu", i18n('animals'), i18n('pets'))

    if #pets == 0 then
        menu:AddButton(i18n('no_pets'), i18n('can_buy_pets')):SetIcon('info')

        if parentMenu then
            parentMenu:SwitchTo(menu)
        else
            menu:Show(true)
        end

        return
    end

    for i = 1, #pets do
        local pet <const> = pets[i]
        local petMenu <const> = SEED.Classes.xMenu(("pets_menu_%s"):format(pet.name:lower()), pet.name, i18n('available_actions'))
        local subMenuBtn <const> = menu:AddSubmenu(petMenu):SetIcon('paw-print')
        subMenuBtn:SetRightText(pet.petTypeLabel)

        local localPet <const> = localPets[pet.dbId]

        if pet.namePending then
            petMenu:AddButton(i18n('choose_pet_name')):SetIcon('pencil'):on("buttonPress", function()
                petMenu:Show(false, true)

                petsShop.NamePet(pet.dbId, pet.petTypeLabel, function(petName)
                    GAME.Notification(i18n('pet_named', pet.petTypeLabel, petName))
                end)
            end)
        elseif localPet then
            petMenu:AddButton(i18n('send_back_pet')):SetIcon('house'):on("buttonPress", function()
                if isAnimationBusy then return end

                if pet.isDead or localPet.isDead then
                    GAME.Notification(i18n('cannot_send_back_pet', pet.name))
                    return
                end

                playWhistleAnimation()

                dismissPet(pet.dbId, function()
                    localPets[pet.dbId] = nil
                    petMenu:Show(false, true)
                    GAME.Notification(i18n('pet_dismissed'))
                    localPet.target:Destroy()

                    if Utils.Table.Length(localPets) == 0 then
                        isLocalPetsThreadRunning = false
                    end
                end)
            end)
        else
            petMenu:AddButton(i18n('call_pet')):SetIcon('megaphone'):on("buttonPress", function()
                if isAnimationBusy then return end

                playWhistleAnimation()

                invokePet(pet.dbId, function(petNetId, petStatuses)
                    local petPed <const> = GAME.GetEntityFromNetworkId(petNetId)
                    local clPet = { ped = petPed, name = pet.name, statuses = petStatuses }
                    localPets[pet.dbId] = clPet
                    petMenu:Show(false, true)
                    GAME.Notification(i18n('pet_called'))
                    createPetBlip(pet.dbId)
                    createPetInteraction(pet.dbId, petPed, pet.name, clPet)
                    invokeLocalPetsThread()
                end)
            end)
        end

        if pet.isDead and not pet.isAtVeterinary then
            local veterinaryBtn <const> = petMenu:AddButton(i18n('send_pet_to_veterinary')):SetIcon('stethoscope')
            local veterinaryPrice <const> = m.GetPetTypeVeterinaryPrice(pet.petType)
            local veterinaryPriceStr <const> = SEED.LocalizeCurrency(veterinaryPrice, "cash", true)
            veterinaryBtn:SetRightText(veterinaryPriceStr)

            veterinaryBtn:on("buttonPress", function()
                paymentGateway.OpenPaymentMenu(veterinaryPrice, true, petMenu, function(paymentMethod)
                    if not paymentMethod then
                        return
                    end

                    m:TriggerServerCallback("sendPetToVeterinary", function(errorCode, recoveredDateStr)
                        if errorCode then
                            GAME.Notification(getErrorMessage(errorCode))
                            return
                        end

                        localPets[pet.dbId] = nil
                        GAME.Notification(i18n('pet_sent_to_veterinary', pet.name, recoveredDateStr))
                        petMenu:Show(false, true)

                        if localPet then
                            localPet.target:Destroy()
                        end

                        if Utils.Table.Length(localPets) == 0 then
                            isLocalPetsThreadRunning = false
                        end
                    end, pet.dbId, paymentMethod)
                end)
            end)
        end
    end

    if parentMenu then
        parentMenu:SwitchTo(menu)
    else
        menu:Show(true)
    end
end

local function openPetInteractionMenu(pet, petDbId, foods)
    local menu <const> = SEED.Classes.xMenu("pet_interaction_menu", pet.name, i18n('available_actions'), true, true)
    local statsMenu <const> = SEED.Classes.xMenu("pet_interaction_menu", i18nU('stats'), i18nU('stats'), true, true)

    local displayedStatuses <const> = m.GetDisplayedStatuses()

    for i = 1, #displayedStatuses do
        local statusCfg <const> = displayedStatuses[i]
        if not pet.statuses[statusCfg.type] then
            goto continue
        end
        local status <const> = pet.statuses[statusCfg.type]
        statsMenu:AddButton(("%s: %i%%"):format(statusCfg.label, status.amount), statusCfg.desc):SetIcon('activity')
        :: continue ::
    end

    menu:AddButton(i18n('pet_pet')):SetIcon('hand-heart'):on("buttonPress", function()
        if isAnimationBusy then return end

        menu:Show(false, true)
        isAnimationBusy = true

        local petPed <const> = pet.ped
        if not petPed then return end

        local animDict <const> = "creatures@rottweiler@tricks@"
        local freeAnimDict = GAME.RequestAnimDict(animDict)
        ClearPedTasks(CPlayer().Ped)

        TaskTurnPedToFaceEntity(CPlayer().Ped, petPed)

        local startTime = GetGameTimer()
        while
            GetScriptTaskStatus(CPlayer().Ped, `SCRIPT_TASK_TURN_PED_TO_FACE_ENTITY`) ~= rageE.ScriptTaskStatus.FINISHED_TASK and
            (GetGameTimer() - startTime) < FACE_ENTITY_TIMEOUT
        do
            Wait(0)
        end

        ClearPedTasks(petPed)

        local offset = GetOffsetFromEntityInWorldCoords(CPlayer().Ped, 0.0, 1.0, 1.0)
        local foundGround, offsetZ = GetGroundZFor_3dCoord(offset.x, offset.y, offset.z, false)
        if foundGround then
            offset = vec3(offset.x, offset.y, offsetZ)
        end

        if #(offset - GetEntityCoords(petPed)) > 0.3 then
            TaskFollowNavMeshToCoord(petPed, offset.x, offset.y, offset.z, 1.0, 5000)

            startTime = GetGameTimer()

            while
                GetScriptTaskStatus(petPed, `SCRIPT_TASK_FOLLOW_NAV_MESH_TO_COORD`) ~= rageE.ScriptTaskStatus.FINISHED_TASK
                and (GetGameTimer() - startTime) < FACE_ENTITY_TIMEOUT
            do
                Wait(0)
            end
        end

        local petAlreadyFacingPlayer = false
        local playerAlreadyFacingPet = false

        if not IsPedFacingPed(petPed, CPlayer().Ped, 15.0) then
            TaskTurnPedToFaceEntity(petPed, CPlayer().Ped)
        else
            petAlreadyFacingPlayer = true
        end

        if not IsPedFacingPed(CPlayer().Ped, petPed, 15.0) then
            TaskTurnPedToFaceEntity(CPlayer().Ped, petPed)
        else
            playerAlreadyFacingPet = true
        end

        startTime = GetGameTimer()
        while
            ((not petAlreadyFacingPlayer and GetScriptTaskStatus(petPed, `SCRIPT_TASK_TURN_PED_TO_FACE_ENTITY`) ~= rageE.ScriptTaskStatus.FINISHED_TASK) or
            (not playerAlreadyFacingPet and GetScriptTaskStatus(CPlayer().Ped, `SCRIPT_TASK_TURN_PED_TO_FACE_ENTITY`) ~= rageE.ScriptTaskStatus.FINISHED_TASK))
            and (GetGameTimer() - startTime) < FACE_BOTH_ENTITIES_TIMEOUT
        do
            Wait(0)
        end

        if GetEntityModel(petPed) == `a_c_rottweiler` then
            TaskPlayAnim(petPed, animDict, "petting_chop", 8.0, -8.0, -1, 8, 0.0, false, false, false)
        end

        TaskPlayAnim(CPlayer().Ped, animDict, "petting_franklin", 8.0, -8.0, -1, 8, 0.0, false, false, false)

        PlayAnimalVocalization(petPed, rageE.AudAnimalType.DOG_ROTTWEILER, "PLAYFUL")

        freeAnimDict()

        TaskFollowToOffsetOfEntity(petPed, CPlayer().Ped, 0.0, 0.0, 0.0, 3.0, -1, 3.0, true)

        SetTimeout(5000, function()
            isAnimationBusy = false
            m:EmitServer("petHasBeenPetted", petDbId)
        end)
    end)

    for i = 1, #foods do
        local food <const> = foods[i]
        local feedBtn <const> = menu:AddButton(i18n('pet_give_food', food.label)):SetIcon('bone')
        feedBtn:SetRightText(('x%d'):format(food.amount))

        feedBtn:on("buttonPress", function()
            if isAnimationBusy then
                return
            end

            menu:Show(false, true)

            m:EmitServerCb("feedPet", function(errorCode)
                local message <const> = errorCode and getErrorMessage(errorCode)

                if message then
                    GAME.Notification(message)
                end
            end, petDbId, food.name)
        end)
    end

    menu:AddSubmenu(statsMenu):SetIcon('chart-column')
    menu:Show(true)
end

m:OnStart(function()
    local _, groupHash = AddRelationshipGroup('pet')
    SetRelationshipBetweenGroups(0, groupHash, `PLAYER`)
    SetRelationshipBetweenGroups(0, `PLAYER`, groupHash)

    local _, hunterGroupHash = AddRelationshipGroup('pet_hunter')
    SetRelationshipBetweenGroups(5, hunterGroupHash, `PLAYER`)

    personalMenu.GetPersonalMenu(function(pm)
        local petsBtn = pm:AddButton(i18n('animals')):SetRightText('➤'):SetIcon('dog')

        petsBtn:on('buttonPress', function()
            m.OpenPetsMenu(pm)
        end)
    end)
end)

m:OnNet("petFed", function(petNetId, itemLabel, petName)
    local emote <const> = emotes.GetEmote('petting')
    if not emote then
        return
    end

    local petPed <const> = GAME.GetEntityFromNetworkId(petNetId)
    if petPed and DoesEntityExist(petPed) then
        TaskTurnPedToFaceEntity(CPlayer().Ped, petPed)

        local startTime = GetGameTimer()
        while GetScriptTaskStatus(CPlayer().Ped, `SCRIPT_TASK_TURN_PED_TO_FACE_ENTITY`) ~= rageE.ScriptTaskStatus.FINISHED_TASK and (GetGameTimer() - startTime) < FACE_ENTITY_TIMEOUT do
            Wait(0)
        end
    end

    emotes.PlayEmote(CPlayer().Ped, emote, 'petting')
    GAME.Notification(i18n('gave_item_to_pet', itemLabel, petName))

    SetTimeout(FEED_ANIMATION_DURATION, function()
        emotes.CancelEmote()
    end)
end)

local function getBallLandingCoords()
    local ped <const> = CPlayer().Ped
    local target <const> = GetOffsetFromEntityInWorldCoords(ped, 0.0, CFG.Ball.throwDistance, 0.0)
    local foundGround, groundZ = GetGroundZFor_3dCoord(target.x, target.y, target.z + 1.0, false)
    return foundGround and vec3(target.x, target.y, groundZ) or target
end

local function toModelHash(model)
    return type(model) == 'number' and model or GetHashKey(model)
end

local function createBallInHand(ped)
    local ballCfg <const> = CFG.Ball
    local model <const> = toModelHash(ballCfg.model)
    if not IsModelValid(model) then
        return nil
    end

    local freeModel = GAME.RequestModel(model)
    local coords <const> = GetEntityCoords(ped)
    local ball <const> = CreateObject(model, coords.x, coords.y, coords.z, false, false, false)
    freeModel()

    if not DoesEntityExist(ball) then
        return nil
    end

    SetEntityCollision(ball, false, false)

    local offset <const> = ballCfg.handOffset
    AttachEntityToEntity(ball, ped, GetPedBoneIndex(ped, BALL_HAND_BONE), offset.x, offset.y, offset.z, 0.0, 0.0, 0.0, false, false, false, false, 2, true)

    return ball
end

local function flyBall(ball, to)
    local ballCfg <const> = CFG.Ball
    local from <const> = GetEntityCoords(ball)
    local startTime <const> = GetGameTimer()

    DetachEntity(ball, true, false)
    FreezeEntityPosition(ball, true)

    while true do
        local progress <const> = (GetGameTimer() - startTime) / ballCfg.flightDuration
        if progress >= 1.0 then
            break
        end

        local coords <const> = from + (to - from) * progress
        local height <const> = math.sin(progress * math.pi) * ballCfg.flightHeight

        SetEntityCoordsNoOffset(ball, coords.x, coords.y, coords.z + height, false, false, false)
        Wait(0)
    end
end

m:OnNet("petPlayBall", function()
    if isAnimationBusy then
        return
    end

    isAnimationBusy = true

    local ped <const> = CPlayer().Ped

    local ball <const> = createBallInHand(ped)
    local landingCoords <const> = getBallLandingCoords()

    local freeAnimDict = GAME.RequestAnimDict(BALL_THROW_DICT)
    TaskPlayAnim(ped, BALL_THROW_DICT, BALL_THROW_ANIM, 8.0, -8.0, BALL_THROW_DURATION, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
    freeAnimDict()

    if not ball then
        Wait(BALL_THROW_DURATION)
        isAnimationBusy = false

        m:EmitServer("ballLanded", landingCoords)
        return
    end

    Wait(CFG.Ball.throwReleaseDelay)
    flyBall(ball, landingCoords)

    GAME.DeleteEntity(ball)
    isAnimationBusy = false

    m:EmitServer("ballLanded", landingCoords)
end)

local function playBallPickupAnimation()
    local freeAnimDict <const> = GAME.RequestAnimDict(BALL_PICKUP_DICT)
    TaskPlayAnim(CPlayer().Ped, BALL_PICKUP_DICT, BALL_PICKUP_ANIM, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
    freeAnimDict()
end

local function pickUpBall(entity)
    m:EmitServerCb("pickUpBall", function(errorCode)
        if not errorCode then
            playBallPickupAnimation()
            return
        end

        local message <const> = getErrorMessage(errorCode)

        if message then
            GAME.Notification(message)
        end
    end, NetworkGetNetworkIdFromEntity(entity))
end

m:OnNet("petStatusUpdated", function(petDbId, statusType, amount)
    local pet <const> = localPets[petDbId]
    if not pet then return end

    local status <const> = pet.statuses[statusType]
    if not status then return end

    status.amount = amount
end)

SEED.On('playerTookDamage', function(data)
    if Utils.Table.Length(localPets) == 0 then
        return
    end

    if (GetGameTimer() - lastAttackerReportedAt) < CFG.Combat.attackerReportCooldown then
        return
    end

    local damagerPed <const> = data.damagerId
    if not damagerPed or damagerPed <= 0 or damagerPed == CPlayer().Ped then
        return
    end

    if not DoesEntityExist(damagerPed) or not IsEntityAPed(damagerPed) then
        return
    end

    local attackerPlayer <const> = NetworkGetPlayerIndexFromPed(damagerPed)
    if attackerPlayer == -1 or attackerPlayer == PlayerId() then
        return
    end

    lastAttackerReportedAt = GetGameTimer()
    m:EmitServer('ownerAttacked', GetPlayerServerId(attackerPlayer))
end)

local function getOwnedFoods()
    local inventory <const> = CPlayer.GetCharacterInventory()
    local foods = {}

    if not inventory then
        return foods
    end

    for _, food in ipairs(CFG.Items or {}) do
        local invItem <const> = inventory:GetItem(food.name)

        if invItem then
            foods[#foods + 1] = { name = food.name, label = food.label, amount = invItem.amount }
        end
    end

    return foods
end

openPetMenu = function(petDbId)
    local pet <const> = localPets[petDbId]
    if not pet then
        return
    end

    openPetInteractionMenu(pet, petDbId, getOwnedFoods())
end

local function refreshBallSettings()
    local ballCfg <const> = CFG.Ball or {}

    if ballTarget then
        ballTarget:Destroy()
        ballTarget = nil
    end

    if not ballCfg.model then
        return
    end

    ballTarget = targetMod.Model(toModelHash(ballCfg.model), { distance = ballCfg.pickupDistance })
    ballTarget:AddOption(i18nU('pet_ball_pickup'), "hand")
        :ShowWhen(function(ctx)
            return NetworkGetEntityIsNetworked(ctx.entity)
        end)
        :on('select', function(ctx)
            pickUpBall(ctx.entity)
        end)
end

m:On('settingsInit', refreshBallSettings)

m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Ball') then
        refreshBallSettings()
    end
end)
