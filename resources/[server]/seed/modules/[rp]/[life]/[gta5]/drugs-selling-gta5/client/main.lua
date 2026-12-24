--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local CFG <const> = m:CFG()

local inventory <const> = Modules.Get("inventory")

local cnpc <const> = Modules.Get("npcs")

local jobsbuilder <const> = Modules.Get('jobsbuilder')

local isSelling = false
local anims = {
    preSample = {
        dict = "missfbi3_party_d",
        clip1 = "stand_talk_loop_b_male1",
        clip2 = "stand_talk_loop_a_male3",
    },
    sample = {
        dict = "mp_common",
        clip = "givetake1_a",
    },
    final = {
        dict = "mp_suicide",
        clip = "pill",
    }
}

local function canInteract(entity)
    if CPlayer.InVehicle then
        return false
    end

    if IsPedAPlayer(entity) or not rageE.RandomPopulation[GetEntityPopulationType(entity)] then
        return false
    end

    local pedType = GetPedType(entity)
    if pedType == 6 or pedType == 28 then
        return false
    end

    if IsPedDeadOrDying(entity, true) then
        return false
    end

    return true
end

local function giveSample(ped, itemName)
    if isSelling then
        return false
    end

    local components = {}
    isSelling = true

    for i = 0, 11 do
        local drawableId = GetPedDrawableVariation(ped, i)
        components[i] = {
            drawableId,
            GetPedTextureVariation(ped, i),
            GetPedPaletteVariation(ped, i),
        }
    end

    local p = promise:new()
    GAME.GetPedHeadshotBase64(ped, true, function(err, mugshot)
        if err then
            IO.Warn(err)
            p:resolve(nil)
            return
        end

        p:resolve(mugshot)
    end, 64, 64, 0.65)

    local mugshot = Citizen.Await(p)
    local accepted = promise:new()

    m:EmitServerCb("tryNewCustomer", function(success)
            if not success then
                isSelling = false
            end

            accepted:resolve(success)
        end,
        IsPedMale(ped),
        GetEntityModel(ped),
        mugshot,
        components,
        NetworkGetNetworkIdFromEntity(ped),
        itemName
    )

    if not Citizen.Await(accepted) then
        return false
    end

    inventory.ReleaseHandProp()

    local giveUpAt = GetGameTimer() + 20000
    while isSelling and GetGameTimer() < giveUpAt do
        Wait(100)
    end

    return true
end

local drugsMod <const> = Modules.Get('drugs-gta5')

m:OnStart(function()
    inventory.RegisterHandContext("drug-pooch", function(itemName, drugType)
        local drug = drugsMod.GetDrug(drugType)

        return {
            hold = false,
            label = i18n("drugs_selling_give_sample"),
            targets = "ped",
            distance = 2.5,
            canTarget = function(ped)
                return drug ~= nil and not isSelling and Entity(ped).state.drugselling == nil and canInteract(ped)
            end,
            onInteract = function(ped)
                if m.networkLevel < drug.minNetworkLevel then
                    GAME.Notification(i18n("drugs_selling_network_too_low"))
                    return false
                end

                return giveSample(ped, itemName)
            end,
            primaryLabel = drug and drug.consumption == "snort" and i18n("snort") or i18n("smoke"),
            onPrimary = function(session)
                inventory:EmitServer("item:action", "use", session.itemUid, session.inventoryId)

                return true
            end
        }
    end)
end)

m:OnNet("rotatePed", function(npcUid)
    local customer = cnpc.GetNpcFromUniqueId(npcUid)
    if not customer then return end

    local pedHandle = customer.pedHandle
    if not pedHandle or not DoesEntityExist(pedHandle) then return end

    FreezeEntityPosition(pedHandle, false)
    local desiredHeading = GetEntityHeading(pedHandle) + 180.0
    if desiredHeading > 360.0 then
        desiredHeading = desiredHeading - 360.0
    end
    SetPedDesiredHeading(pedHandle, desiredHeading)
end)

AddStateBagChangeHandler("drugselling", nil, function(bagName, key, value)
    if value == nil then
        return
    end

    Wait(0)

    local ped = GetEntityFromStateBagName(bagName)
    if not ped or not DoesEntityExist(ped) then
        return
    end

    SetEntityAsMissionEntity(ped, true, true)

    if value == "step2" then
        ClearPedTasksImmediately(ped)
        FreezeEntityPosition(ped, true)
        local freeDict = GAME.RequestAnimDict(anims.preSample.dict)
        TaskPlayAnim(
            ped,
            anims.preSample.dict,
            anims.preSample.clip1,
            8.0, 8.0, 2000, 48, 0,
            false, false, false
        )
        freeDict()
    elseif value == "step3" then
        local freeDict = GAME.RequestAnimDict(anims.sample.dict)
        TaskPlayAnim(
            ped,
            anims.sample.dict,
            anims.sample.clip,
            8.0, 8.0, 2000, 48, 0,
            false, false, false
        )
        freeDict()
    elseif value == "step4" then
        local freeDict = GAME.RequestAnimDict(anims.final.dict)
        TaskPlayAnim(
            ped,
            anims.final.dict,
            anims.final.clip,
            8.0, 8.0, 2000, 48, 0,
            false, false, false
        )
        freeDict()
    elseif value == "step5" then
        FreezeEntityPosition(ped, false)
        TaskSetBlockingOfNonTemporaryEvents(ped, false)
        SetPedAsNoLongerNeeded(ped)
        SetPedConfigFlag(ped, 17, false)
    else
        if type(value) == "number" then
            if NetworkDoesEntityExistWithNetworkId(value) then
                local playerPed = NetworkGetEntityFromNetworkId(value)
                TaskTurnPedToFaceEntity(ped, playerPed, -1)

                local model = "xm3_prop_xm3_bag_coke_01a"
                local freeModel = GAME.RequestModel(model)
                local coords = GetEntityCoords(playerPed)
                local propId = GAME.SpawnObject(model, coords - vec3(0.0, 0.0, 10.0), false, true, true)
                local boneIndex = GetPedBoneIndex(playerPed, 0x188E)
                AttachEntityToEntity(propId, playerPed, boneIndex, 0.08, -0.06, -0.01, 96.0, 20.0, 180.0, true, true,
                    false,
                    true, 1, true)
                freeModel()
                SetEntityVisible(propId, false, false)

                m:Thread(function()
                    Wait(1000)
                    if propId and DoesEntityExist(propId) then
                        SetEntityVisible(propId, true, false)
                    end
                    Wait(3500)
                    if propId and DoesEntityExist(propId) then
                        DeleteEntity(propId)
                    end
                    propId = nil
                end)
            end
        else
            SetPedConfigFlag(ped, 17, true)
            TaskGoToCoordAnyMeans(ped, value.x, value.y, value.z, 1.0, 0, false, 786603, 0)
        end
    end
end)

m:OnNet("animationPlayer", function(step, pedNetId)
    local ped = 0
    if step ~= "selling" then
        if not NetworkDoesEntityExistWithNetworkId(pedNetId) then
            IO.Debug("Ped does not exist with network ID:", pedNetId)
            return
        end

        ped = NetworkGetEntityFromNetworkId(pedNetId)
        if not ped or not DoesEntityExist(ped) then
            IO.Debug("Ped does not exist:", pedNetId)
            return
        end
    end

    local playerPed = PlayerPedId()

    ClearPedTasksImmediately(playerPed)

    if step == "step1" then
        TaskTurnPedToFaceEntity(playerPed, ped, -1)
    elseif step == "step2" then
        FreezeEntityPosition(playerPed, true)
        local freeDict = GAME.RequestAnimDict(anims.preSample.dict)
        TaskPlayAnim(
            playerPed,
            anims.preSample.dict,
            anims.preSample.clip2,
            8.0, 8.0, 2000, 48, 0,
            false, false, false
        )
        freeDict()
    elseif step == "step3" then
        local freeDict = GAME.RequestAnimDict(anims.sample.dict)
        TaskPlayAnim(
            playerPed,
            anims.sample.dict,
            anims.sample.clip,
            8.0, 8.0, 2000, 48, 0,
            false, false, false
        )
        freeDict()
    elseif step == "step4" then
        isSelling = false
        ClearPedTasksImmediately(playerPed)
        FreezeEntityPosition(playerPed, false)
    elseif step == "selling" then
        local freeDict = GAME.RequestAnimDict(anims.sample.dict)
        TaskPlayAnim(
            playerPed,
            anims.sample.dict,
            anims.sample.clip,
            8.0, 8.0, -1, 48, 0,
            false, false, false
        )
        freeDict()
    end
end)

m:OnNet('drugSaleAlert', function(coords)
    local policeSchema = jobsbuilder.Schema('police')
    if policeSchema and policeSchema.IsNotificationDeactivated(policeSchema.NotificationsTypes.DRUG_SALES) then
        return
    end

    local blip = GAME.RegisterBlip(coords)
    blip:SetSprite(161)
    blip:SetColour(7)
    blip:Pulse()
    blip:Init()

    SEED.SetTimeout(CFG.drugSaleAlertDuration, function()
        blip:Remove()
    end)

    local streetHash = GAME.GetStreetNameAtCoord(coords)
    local streetName = GAME.GetStreetNameFromHashKey(streetHash)

    GAME.ChoiceNotification(
        i18n('drug_sale'),
        streetName,
        i18n('drugs_selling_alert_witness'),
        'DIA_POLICE',
        nil,
        function()
            SetNewWaypoint(coords.x, coords.y)
        end
    )

    PlaySoundFrontend(-1, 'Start_Squelch', 'CB_RADIO_SFX')
end)
