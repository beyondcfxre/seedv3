--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vangelico-heist-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local PublicVangelicoBuyer = m.PublicVangelicoBuyer

function PublicVangelicoBuyer.New(baseNode, npc)
    local self = PublicVangelicoBuyer:Adopt(baseNode)
    self.npc = npc

    self:Spawn()

    return self
end

local PLAYER_VOICE_MALE <const> = "G_M_Y_BALLAORIG_01_BLACK_FULL_01"
local PLAYER_VOICE_FEMALE <const> = "A_F_Y_HIPSTER_01_WHITE_FULL_01"

local function sayAsPlayer(ped, speech)
    CreateNewScriptedConversation()
    AddPedToConversation(0, ped, IsPedMale(ped) and PLAYER_VOICE_MALE or PLAYER_VOICE_FEMALE)
    AddLineToConversation(0, speech, "", 0, 0, true, true, false, false, 0, false, false, false)
    StartScriptConversation(false, false, false, true)
end

local HAND_OVER_ANIM_DICT <const> = "mp_common"
local HAND_OVER_DURATION <const> = 2500
local HAND_OVER_SPEECH <const> = "GENERIC_THANKS"
local CASH_MODEL <const> = `prop_anim_cash_pile_01`
local CASH_GIVER_GRIP <const> = { offset = vector3(-0.02, -0.013, -0.02), rotation = vector3(90.0, 0.0, 0.0) }
local CASH_TAKER_GRIP <const> = { offset = vector3(0.0, -0.03, 0.0), rotation = vector3(180.0, 180.0, 270.0) }

local function attachCashToHand(cash, ped, grip)
    AttachEntityToEntity(
        cash, ped, GetPedBoneIndex(ped, rageE.PedBoneTag.PH_R_Hand),
        grip.offset.x, grip.offset.y, grip.offset.z,
        grip.rotation.x, grip.rotation.y, grip.rotation.z,
        true, true, false, false, rageE.EulerRotOrder.YXZ, true
    )
end

local function playHandOver(npc, playerPed)
    local buyerPed <const> = npc.pedHandle

    ClearPedTasksImmediately(buyerPed)
    FreezeEntityPosition(buyerPed, false)
    TaskTurnPedToFaceEntity(buyerPed, playerPed, 1000)
    TaskTurnPedToFaceEntity(playerPed, buyerPed, 1000)

    Wait(1000)

    local freeAnim <const> = GAME.RequestAnimDict(HAND_OVER_ANIM_DICT)
    local cash <const> = GAME.SpawnObject(CASH_MODEL, GetEntityCoords(buyerPed), false, false, false, true)

    attachCashToHand(cash, buyerPed, CASH_GIVER_GRIP)
    TaskPlayAnim(
        buyerPed, HAND_OVER_ANIM_DICT, "givetake1_a",
        8.0, -8.0, HAND_OVER_DURATION,
        rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY,
        0.0, false, false, false
    )
    npc:PlaySpeech(HAND_OVER_SPEECH, "SPEECH_PARAMS_FORCE_NORMAL")
    TaskPlayAnim(
        playerPed, HAND_OVER_ANIM_DICT, "givetake1_b",
        8.0, -8.0, HAND_OVER_DURATION,
        rageE.AnimationFlags.UPPERBODY | rageE.AnimationFlags.SECONDARY,
        0.0, false, false, false
    )

    Wait(HAND_OVER_DURATION // 2)

    DetachEntity(cash, false, false)
    attachCashToHand(cash, playerPed, CASH_TAKER_GRIP)
    sayAsPlayer(playerPed, HAND_OVER_SPEECH)

    Wait(HAND_OVER_DURATION // 2)

    DeleteEntity(cash)
    freeAnim()
end

local function waitUntil(condition, timeout)
    local deadline <const> = GetGameTimer() + timeout

    while not condition() and GetGameTimer() < deadline do
        Wait(100)
    end
end

local WALK_TO_BUYER_TIMEOUT <const> = 10000
local HAND_OVER_DISTANCE <const> = 0.95
local HAND_OVER_MAX_DISTANCE <const> = 1.5
local BUYER_SCENARIO <const> = "WORLD_HUMAN_GUARD_STAND_CLUBHOUSE"

local function sellJewels(npc)
    local playerPed <const> = CPlayer().Ped
    local buyerPed <const> = npc.pedHandle

    if not buyerPed then
        return
    end

    TaskGoToEntity(playerPed, buyerPed, WALK_TO_BUYER_TIMEOUT, HAND_OVER_DISTANCE, 1.0, 0, 0)

    waitUntil(function()
        return #(GetEntityCoords(playerPed) - GetEntityCoords(buyerPed)) <= HAND_OVER_DISTANCE + 0.1
    end, WALK_TO_BUYER_TIMEOUT)

    if #(GetEntityCoords(playerPed) - GetEntityCoords(buyerPed)) > HAND_OVER_MAX_DISTANCE then
        ClearPedTasks(playerPed)

        return
    end

    playHandOver(npc, playerPed)

    m:EmitServer("finishJewelsSale")

    if npc.pedHandle == buyerPed then
        SetEntityHeading(buyerPed, npc.heading)
        TaskStartScenarioInPlace(buyerPed, BUYER_SCENARIO)
    end
end

local selling = false

function PublicVangelicoBuyer:Spawn()
    self.npc.interactions = {
        {
            label = i18n('jewelry_buyer'),
            onSelect = function()
                selling = true

                m:EmitServerCb("sellAllJewels", function(accepted)
                    if not accepted then
                        selling = false

                        return
                    end

                    m:Thread(function()
                        sellJewels(self.npc)

                        selling = false
                    end)
                end)
            end,
            showWhen = function()
                return not selling and not CPlayer().InVehicle
            end
        }
    }

    self.npc:on('streamedIn', function(pedHandle)
        TaskStartScenarioInPlace(pedHandle, BUYER_SCENARIO)
    end)
end

function PublicVangelicoBuyer.ShouldDisplay(clData)
    return clData.npc ~= nil
end

function PublicVangelicoBuyer.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    return PublicVangelicoBuyer.New(baseNode, npc)
end

m.PublicVangelicoBuyer = PublicVangelicoBuyer