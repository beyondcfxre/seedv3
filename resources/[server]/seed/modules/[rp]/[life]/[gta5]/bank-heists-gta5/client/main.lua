--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('bank-heists-gta5')

local worldEditorMod = Modules.Get('world-editor')

local function getHeistNode(nodeId)
    local manager = worldEditorMod.GetNodeManager('bank-heists')
    return manager and manager:GetNode(nodeId) or nil
end

m:OnNet('openDoor', function(heistId)
    local heist = getHeistNode(heistId)
    if heist then
        heist:OpenDoor(false)
    end
end)

local cachedBankHeists = GlobalState.BankHeists

AddStateBagChangeHandler('BankHeists', 'global', function(bagName, key, value)
    cachedBankHeists = value
    if not value then return end

    for nodeId, data in pairs(value) do
        local heist = getHeistNode(nodeId)
        if heist then
            if data.cardScanned then
                heist:RemoveCardZone()
            end

            if data.cashGrabbed then
                heist:RemoveGrabZone()
            end
        end
    end
end)

m:OnStart(function()
    while true do
        Wait(7500)

        local bankHeists = cachedBankHeists
        local manager = bankHeists and worldEditorMod.GetNodeManager('bank-heists')

        if manager then
            for nodeId, heist in pairs(manager:GetAllNodes()) do
                local sharedHeistData = bankHeists[nodeId]

                if sharedHeistData and heist.doorCoords then
                    local doorDistance = #(CPlayer().Coords - heist.doorCoords)

                    if doorDistance <= 50.0 then
                        local vaultDoor = m.GetDoor(heist.doorCoords, GetHashKey(heist.doorModel))

                        if DoesEntityExist(vaultDoor) and sharedHeistData.doorOpened and not Entity(vaultDoor).state.opened then
                            heist:OpenDoor(true)
                        end
                    end
                end
            end
        end
    end
end)