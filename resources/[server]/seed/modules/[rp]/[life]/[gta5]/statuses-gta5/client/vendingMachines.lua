--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statuses-gta5')
local CFG = m:CFG()

local paymentGateway = Modules.Get('payment-gateway-gta5')

local eco = Modules.Get('economy')

local target = Modules.Get('target')

local CONTROL_FLAGS <const> = (1 << 8) + (1 << 9)
local SODA_DRINK_DICT <const> = 'mini@sprunk'
local CAN_MODELS <const> = {
    [`prop_vend_soda_02`] = `prop_ld_can_01b`,
    [`prop_vend_soda_01`] = `prop_ecola_can`
}
local MACHINE_MODELS <const> = { `prop_vend_soda_01`, `prop_vend_soda_02` }

local PROMPT_OFFSET <const> = vec3(0.404, -0.395, -0.017)
local PROMPT_REACH <const> = 1.5

local currentMachine, canObject
local vendingTarget, vendingOption

local function loadAudioBank()
    while not RequestAmbientAudioBank('VENDING_MACHINE', false) do
        Wait(100)
    end
end

local function startSodaAnim()
    local freeAnimDict = GAME.RequestAnimDict(SODA_DRINK_DICT)

    local playerPed = CPlayer().Ped
    GAME.StartPedSequenceTask(playerPed, function(sequenceId)
        TaskPlayAnim(sequenceId, SODA_DRINK_DICT, 'plyr_buy_drink_pt1', 2.0, -4.0, -1, 1048576, 0.0, false, false, false)
        TaskPlayAnim(sequenceId, SODA_DRINK_DICT, 'plyr_buy_drink_pt2', 4.0, -1000.0, -1, 1048576, 0.0, false, false, false)
        TaskPlayAnim(sequenceId, SODA_DRINK_DICT, 'plyr_buy_drink_pt3', 1000.0, -4.0, -1, 1048624, 0.0, false, false, false)
    end)

    RemoveAnimDict(SODA_DRINK_DICT)

    local needDisableControls = true
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, true)

    m:ThreadNow(function()
        while needDisableControls do
            DisableAllControlActions(0)
            DisableAllControlActions(1)
            DisableAllControlActions(2)
            GAME.DisableAllAddonControlActions()

            EnableControlAction(0, 1, true)
            EnableControlAction(0, 2, true)
            Wait(0)
        end
    end)

    GAME.WaitAnimationOverTime(playerPed, SODA_DRINK_DICT, 'plyr_buy_drink_pt1', 0.3, 5000)

    canObject = GAME.SpawnObject(CAN_MODELS[GetEntityModel(currentMachine)], CPlayer().Coords)
    AttachEntityToEntity(canObject, playerPed, GetPedBoneIndex(playerPed, 28422), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, false, 2, true)

    GAME.WaitAnimationOverTime(playerPed, SODA_DRINK_DICT, 'plyr_buy_drink_pt3', 0.3, 10000)

    needDisableControls = false

    DetachEntity(canObject, true, true)
    ApplyForceToEntity(canObject, 1, 6.0, 10.0, 2.0, 0.0, 0.0, 0.0, 0, true, true, false, false, true)
    SetEntityAsNoLongerNeeded(canObject)
    ReleaseAmbientAudioBank()
    SetPlayerControl(CPlayer().ID, true, CONTROL_FLAGS)

    m:EmitServer('doneUsingVendingMachine')

    canObject = nil
    currentMachine = nil
    CPlayer.SetFlag(E.PlayerFlags.BlockAnimations, nil)
    freeAnimDict()
    CPlayer.SetFlag(E.PlayerFlags.IsUsingVendingMachine, nil)
end

local function setupPlayer()
    local playerPed = CPlayer().Ped
    local machineOffsetCoords = GetOffsetFromEntityInWorldCoords(currentMachine, 0.0, -0.97, 0.05)

    CPlayer.SetFlag(E.PlayerFlags.IsUsingVendingMachine, true)
    SetPlayerControl(CPlayer().ID, false, CONTROL_FLAGS)
    SetPedUsingActionMode(playerPed, false, -1, 'DEFAULT_ACTION')
    SetCurrentPedWeapon(playerPed, `weapon_unarmed`, true)
    TaskLookAtEntity(playerPed, currentMachine, 2000, 2048, 2)
    TaskGoStraightToCoord(playerPed, machineOffsetCoords.x, machineOffsetCoords.y, machineOffsetCoords.z, 1.0, 20000, GetEntityHeading(currentMachine), 0.1)

    while GetScriptTaskStatus(playerPed, 2106541073) ~= 7 do
        Wait(100)
    end
end

local function buySoda(machineEntity)
    if currentMachine then return end

    local price = eco.SA(CFG.VendingMachineSodaPrice, eco.AT.LIFE_COSTS)
    paymentGateway.OpenPaymentMenu(price, true, nil, function(paymentMethod)
        if not paymentMethod then
            return
        end

        local machineCoords = GetEntityCoords(machineEntity)
        local id = Utils.CoordsToUniqueId(machineCoords.x, machineCoords.y, machineCoords.z)
        m:TriggerServerCallback('canUseVendingMachine', function(canUse, reason)
            if not canUse then
                if reason then
                    GAME.Notification(i18n(reason))
                end

                return
            end

            currentMachine = machineEntity
            loadAudioBank()
            setupPlayer()
            startSodaAnim()
        end, paymentMethod, id)
    end, true)
end

local function formatSodaLabel()
    return i18n('buy_soda', eco.SLA(CFG.VendingMachineSodaPrice, eco.AT.LIFE_COSTS, 'cash', true))
end

local function refreshLabel()
    if vendingOption then
        vendingOption:SetLabel(formatSodaLabel())
    end
end

m:OnStart(function()
    vendingTarget = target.Model(MACHINE_MODELS, {
        distance = PROMPT_REACH,
        mode = 'prompt',
        promptOffset = PROMPT_OFFSET,
    })

    vendingTarget:ShowWhen(function()
        return not currentMachine and CPlayer().OnFoot
    end)

    vendingOption = vendingTarget:AddOption(formatSodaLabel(), 'cup-soda')
    vendingOption:on('select', function(ctx)
        buySoda(ctx.entity)
    end)
end)

m:On('settingsInit', refreshLabel)
m:On('settingsChanged', refreshLabel)

m:OnStop(function()
    if vendingTarget then
        vendingTarget:Destroy()
        vendingTarget = nil
        vendingOption = nil
    end
end)
