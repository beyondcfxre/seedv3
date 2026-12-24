--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("illegal-events-gta5")
local npcs = Modules.Get("npcs")
local target = Modules.Get("target")

local event = m.GetEventFactory(m.AutoEventType.GO_FAST)

local STEPS <const> = {
    i18n("illegal_events_go_fast_step_criminal"),
    i18n("illegal_events_go_fast_step_vehicle"),
    i18n("illegal_events_go_fast_step_deliver"),
}

event:on("started", function()
    local data <const> = event:GetCurrentEventData()
    m.SetMissionText(i18n("illegal_events_go_fast_see_criminal"), false, STEPS, 1)
    m.SetObjectiveBlip(data.from.xyz, 280, 1, i18nU("criminal"), true)
end)

event:OnClient("receiveVehicleCoords", function(npcUid)
    local data <const> = event:GetCurrentEventData()
    local npc <const> = npcs.GetNpcFromUniqueId(npcUid)
    if not npc then
        return
    end
    npc:PlaySpeech("GENERIC_HI", "SPEECH_PARAMS_FORCE")
    npc:SendNotification(i18n("illegal_events_go_fast_npc_order"))
    m.SetMissionText(i18n("illegal_events_go_fast_get_vehicle"), false, STEPS, 2)
    m.SetObjectiveBlip(data.to.xyz, 326, 1, i18n("vehicle"), true)

    local zone = target.Circle({ coords = data.to.xyz, radius = 1.5 }, { helpText = i18n("illegal_events_press_collect_vehicle"), marker = {} })
    m.SetMissionZone(1, zone, function()
        m.ClearMissionZone(1)
        event:EmitServer("claimVehicle")
    end)
end)

event:OnClient("vehicleClaimed", function(vehicleNet)
    local data <const> = event:GetCurrentEventData()
    local vehicle = GAME.GetEntityFromNetworkId(vehicleNet)
    GAME.TaskWarpPedIntoVehicle(CPlayer().Ped, vehicle, -1)
    m.SetMissionText(i18n("illegal_events_go_fast_deliver"), false, STEPS, 3)
    m.SetObjectiveBlip(data.from.xyz, 280, 1, i18nU("criminal"), true)

    local zone = target.Circle({ coords = data.from.xyz, radius = data.giveBackDistance }, { helpText = i18n("illegal_events_press_return_vehicle"), marker = {} })
    m.SetMissionZone(1, zone, function()
        if CPlayer().InVehicle and CPlayer().IsDriver then
            event:EmitServer("giveVehicle", NetworkGetNetworkIdFromEntity(CPlayer().Vehicle))
        end
    end)
end)