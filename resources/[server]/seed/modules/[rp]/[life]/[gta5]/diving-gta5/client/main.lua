--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if CHECK_SERVER_ID("hurricane") then
    return
end

local m = iAm("diving-gta5")
local target = Modules.Get("target")
local ui = Modules.Get("ui")

local inventoryMod = Modules.Get("inventory")
local CFG = m:CFG()

local isSearching = false
local searchingThreads = {}

local foundRewards = {}
local markedByEntity = {}
local rewardNetIds = {}

m.currentZoneIdx = nil

local function markRewardEntity(entity)
    if entity == 0 or markedByEntity[entity] or not DoesEntityExist(entity) then
        return
    end

    if GetBlipFromEntity(entity) == 0 then
        GAME.RegisterBlip(entity)
            :SetSprite(66)
            :SetColour(1)
            :SetName("Objet inconnu")
            :SetAsShortRange(false)
            :Init()
    end

    local rewardTarget = target.Entity(entity, { distance = 4.0, mode = "prompt" })

    rewardTarget:AddOption("Récupérer Trésor", "gem")
        :UnlockWhen(function()
            return m.currentZoneIdx ~= nil, 'Hors zone de plongée'
        end)
        :on("select", function(ctx)
            m.TakeReward(ctx.entity)
        end)

    markedByEntity[entity] = rewardTarget
    foundRewards[#foundRewards + 1] = { entity, rewardTarget }
end

local function unmarkRewards()
    for i = 1, #foundRewards do
        local reward = foundRewards[i]
        local entity = reward[1]

        reward[2]:Destroy()
        markedByEntity[entity] = nil

        if DoesEntityExist(entity) then
            local entityBlip = GetBlipFromEntity(entity)
            if entityBlip ~= 0 then
                RemoveBlip(entityBlip)
            end
        end
    end

    table.wipe(foundRewards)
    table.wipe(markedByEntity)
end

local function syncStreamedRewards()
    for netId in pairs(rewardNetIds) do
        if NetworkDoesEntityExistWithNetworkId(netId) then
            local entity = NetworkGetEntityFromNetworkId(netId)
            if entity ~= 0 and not markedByEntity[entity] then
                markRewardEntity(entity)
            end
        end
    end
end

AddStateBagChangeHandler('diving_reward', '', function(bagName, _, value)
    local netId = GAME.GetEntityNetIdFromStateBagName(bagName)
    if not netId or netId == 0 then
        return
    end

    if value then
        rewardNetIds[netId] = true
        if isSearching and NetworkDoesEntityExistWithNetworkId(netId) then
            markRewardEntity(NetworkGetEntityFromNetworkId(netId))
        end
    else
        rewardNetIds[netId] = nil
    end
end)

m:OnStart(function()
    if type(FindFirstObject) == 'function' then
        local handle, obj = FindFirstObject()
        if handle ~= -1 then
            local ok = true
            repeat
                if obj ~= 0 and NetworkGetEntityIsNetworked(obj) and Entity(obj).state.diving_reward then
                    local netId = NetworkGetNetworkIdFromEntity(obj)
                    if netId and netId ~= 0 then
                        rewardNetIds[netId] = true
                    end
                end
                ok, obj = FindNextObject(handle)
            until not ok
            EndFindObject(handle)
        end
    end
end)

function m.StartDivingThread()
    local use <const> = GAME.GetControl('context_primary')

    m:Thread(function()
        while m.currentZoneIdx do
            Wait(0)

            local pressed <const> = use:JustPressed()

            if not isSearching then
                GAME.HelpText("Appuyez sur ~INPUT_context_primary~ pour chercher des objets")

                if pressed then
                    isSearching = true
                    m.StartSearchingThread()
                end
            else
                GAME.HelpText("Appuyez sur ~INPUT_VEH_DUCK~ pour arrêter")

                if IsControlJustPressed(0, 73) then
                    isSearching = false
                    unmarkRewards()
                    GAME.Notification("Vous avez arrêté de faire de la plongée !")
                end
            end
        end

        if isSearching then
            isSearching = false
            unmarkRewards()
        end
    end)
end

function m.StartSearchingThread()
    if not searchingThreads[1] then
        searchingThreads[1] = true

        m:ThreadNow(function()
            while isSearching do
                syncStreamedRewards()
                Wait(1000)
            end

            searchingThreads[1] = nil
        end)
    end

    if not searchingThreads[2] then
        searchingThreads[2] = true

        m:ThreadNow(function()
            while isSearching do
                local foundRewardsLen = #foundRewards

                if foundRewardsLen > 0 then
                    local rewardsDeleted = 0

                    for i = foundRewardsLen, 1, -1 do
                        local reward = foundRewards[i]
                        if not DoesEntityExist(reward[1]) then
                            reward[2]:Destroy()
                            markedByEntity[reward[1]] = nil
                            rewardsDeleted = rewardsDeleted + 1
                            table.remove(foundRewards, i)
                        end
                    end

                    foundRewardsLen = foundRewardsLen - rewardsDeleted
                end

                if foundRewardsLen > 0 then
                    for i = foundRewardsLen, 1, -1 do
                        local reward = foundRewards[i]
                        local objectCoords = GetEntityCoords(reward[1])

                        DrawGlowSphere(objectCoords.x, objectCoords.y, objectCoords.z, 1.0, 255, 255, 255, 0.3, false, true)
                        DrawSpotLight(objectCoords.x, objectCoords.y, objectCoords.z + 5.0, 0.0, 0.0, objectCoords.z, 255, 255, 255, 40.0, 20.0, 0.0, 10.0, 1.0)
                    end

                    GAME.MissionText("Des objets ont été repérés ! Rends-toi sur place.")
                else
                    GAME.MissionText("Recherche d'objets dans les alentours ...")
                end

                Wait(0)
            end

            searchingThreads[2] = nil
        end)
    end
end

do
    local function maxTank()
        return CFG.DivingMaskTankDuration * 10
    end

    local divingMaskOn, tankRemaining = false, 0

    local isThreadActive = false

    local function initDivingMaskThread()
        if isThreadActive then return end
        isThreadActive = true

        m:ThreadNow(function()
            local notifyPercents = { [50.0] = true, [25.0] = true, [10.0] = true, [5.0] = true, [2.0] = true, [1.0] = true }

            while divingMaskOn do
                Wait(100)

                if divingMaskOn and IsPedSwimmingUnderWater(CPlayer().Ped) then
                    tankRemaining = tankRemaining - 1
                    local tankPercent = (tankRemaining / maxTank()) * 100

                    ui.SetOxygenTank(tankPercent)

                    if notifyPercents[tankPercent] then
                        GAME.Notification(("Oxygène restant : %i%%"):format(tankPercent))
                    end

                    if tankRemaining <= 0 then
                        m.UnequipDivingMask()
                        GAME.Notification("Votre réservoir d'air est vide !")
                    end
                end
            end

            isThreadActive = false
        end)
    end

    m:OnNet("putMask", function(time)
        local playerPed = CPlayer().Ped

        if false and IsEntityInWater(playerPed) then
            GAME.Notification("Vous devez être hors de l\'eau pour vous équiper !")
            return
        end

        SetPedDiesInWater(playerPed, false)
        SetEnableScuba(playerPed, true)
        SetEnableScubaGearLight(playerPed, true)

        divingMaskOn = true
        tankRemaining = maxTank()
        ui.SetOxygenTank(100)

        inventoryMod.SendUiMessage("divingMaskWorn", { worn = true })

        initDivingMaskThread()
    end)

    function m.UnequipDivingMask()
        if not divingMaskOn then
            GAME.Notification('~r~Action impossible~s~ : Vous n\'avez pas de masque de plongée')
            return
        end

        m:EmitServer('unequipDivingMask')

        local PlayerPed = CPlayer().Ped

        SetPedDiesInWater(PlayerPed, true)
        SetEnableScuba(PlayerPed, false)
        SetEnableScubaGearLight(PlayerPed, false)

        divingMaskOn = false
        tankRemaining = 0
        ui.SetOxygenTank(nil)

        inventoryMod.SendUiMessage("divingMaskWorn", { worn = false })
    end
end

function m.TakeReward(entity)
    m.PlayDivingAnim(CPlayer().Ped, "pickup_object", "pickup_low", 100, 0)

    Wait(1000)

    ClearPedTasks(CPlayer().Ped)

    local objectNetId = NetworkGetNetworkIdFromEntity(entity)
    if objectNetId <= 0 then return end

    m:TriggerServerCallback("claimReward", function(err)
        if err then
            GAME.Notification(type(err) == 'string' and err or "Une erreur est survenue.")
            return
        end

        rewardNetIds[objectNetId] = nil
        GAME.Notification("Vous avez récupéré le trésor !")
    end, m.currentZoneIdx, objectNetId)
end

SEED.On('netAttachedEntityCreated', function(netAttachedEntity)
    if netAttachedEntity.group ~= `diving_mask_item` then
        return
    end

    SetEntityCompletelyDisableCollision(netAttachedEntity.handle, false, true)
end)

m:OnStop(function()
    unmarkRewards()
end)
