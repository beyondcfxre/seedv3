--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('bank-heists-gta5')

local inventory = Modules.Get('inventory')

local function createBag()
    local p = promise.new()

    m:TriggerServerCallback('createBagObject', function(objectNet)
        IO.Debug('objectNet', objectNet)
        local entity = GAME.GetEntityFromNetworkId(objectNet)
        p:resolve(entity)
    end)

    return Citizen.Await(p)
end

function m.StartCashGrabbing(heistId)
    local dict <const> = 'ANIM@SCRIPTED@PLAYER@MISSION@TUN_TABLE_GRAB@CASH@'

    local player = CPlayer()
    local playerPed = player.Ped

    local cashObject = GAME.GetEntityFromNetworkId(GlobalState.BankHeists[heistId].cashObjectNet)
    local bag = createBag()
    if bag == 0 then return end

    local p = promise.new()
    m:TriggerServerCallback('startedCashGrabbing', function(success)
        p:resolve(success)
    end, heistId)

    if not Citizen.Await(p) then
        return
    end

    inventory.SetInventoryOpenable(false)

    SetEntityCollision(bag, false, true)
    CPlayer.SetPedComponentVariation(5, 0, 0, 0, 0)

    local cashCoords = GetEntityCoords(cashObject)
    local cashHeading = GetEntityHeading(cashObject)

    local introScene = NetworkCreateSynchronisedScene(cashCoords.x, cashCoords.y, cashCoords.z, 0.0, 0.0, cashHeading, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, introScene, dict, 'enter', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, introScene, dict, 'enter_bag', 8.0, -8.0, 0)

    local grabScene = NetworkCreateSynchronisedScene(cashCoords.x, cashCoords.y, cashCoords.z, 0.0, 0.0, cashHeading, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, grabScene, dict, 'grab', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, grabScene, dict, 'grab_bag', 8.0, -8.0, 0)
    NetworkAddEntityToSynchronisedScene(cashObject, grabScene, dict, 'grab_cash', 8.0, -8.0, 0)

    local exitScene = NetworkCreateSynchronisedScene(cashCoords.x, cashCoords.y, cashCoords.z, 0.0, 0.0, cashHeading, 2, true, false, 1.0, 0.0, 1.0)
    NetworkAddPedToSynchronisedScene(playerPed, exitScene, dict, 'exit', 8.0, -8.0, 3341, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, exitScene, dict, 'exit_bag', 1000.0, -8.0, 0)

    NetworkStartSynchronisedScene(introScene)
    Wait(100)

    local localIntroScene = NetworkGetLocalSceneFromNetworkId(introScene)
    while DoesEntityExist(cashObject) and GetSynchronizedScenePhase(localIntroScene) < 0.99 do
        IO.Debug('Waiting for intro scene to be done', localIntroScene, GetSynchronizedScenePhase(localIntroScene))
        Wait(0)
    end

    NetworkStartSynchronisedScene(grabScene)
    Wait(0)

    local localGrabScene = NetworkGetLocalSceneFromNetworkId(grabScene)

    while DoesEntityExist(cashObject) and GetSynchronizedScenePhase(localGrabScene) < 0.99 do
        Wait(0)
    end

    m:EmitServer('stopCashGrabbing')
    inventory.SetInventoryOpenable(true)

    NetworkStartSynchronisedScene(exitScene)
    Wait(0)

    local localExitScene = NetworkGetLocalSceneFromNetworkId(exitScene)
    while GetSynchronizedScenePhase(localExitScene) < 0.99 do
        Wait(0)
    end

    CPlayer.SetPedComponentVariation(5, GAME.ResolveOutfitValue(CPlayer().Ped, false, 5, CPlayer.IsPedMale() and 'Male_Heist:5' or 'Female_Heist:5'), 0, 0, 0)
    NetworkStopSynchronisedScene(exitScene)
    m:EmitServer('deleteGrabbingBag')
end

function m.GetDoor(coords, baseModel)
    local vaultDoor = GetClosestObjectOfType(coords.x, coords.y, coords.z, 1.0, baseModel)
    local replacedModel <const> = `hei_prop_heist_sec_door`

    if not DoesEntityExist(vaultDoor) and baseModel ~= replacedModel then
        vaultDoor = GetClosestObjectOfType(coords.x, coords.y, coords.z, 1.0, replacedModel)
    end

    return vaultDoor
end
