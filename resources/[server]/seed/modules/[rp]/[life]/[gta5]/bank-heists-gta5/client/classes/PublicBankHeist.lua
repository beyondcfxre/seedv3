--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('bank-heists-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local heists = Modules.Get('heists-handler-gta5')

local PublicBankHeist = m.PublicBankHeist

function PublicBankHeist.New(baseNode, label, startPedCoords, cardCoords, grabCoords, cashCoords, doorModel, doorCoords)
    local self = PublicBankHeist:Adopt(baseNode)
    self.label = label
    self.startPedCoords = startPedCoords
    self.cardCoords = cardCoords
    self.grabCoords = grabCoords
    self.cashCoords = cashCoords
    self.doorModel = doorModel
    self.doorCoords = doorCoords

    self:RegisterHeist()
    self:SetupHeistEvents()

    return self
end

function PublicBankHeist.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    return PublicBankHeist.New(
        baseNode,
        clData.label,
        clData.startPedCoords and vector4(clData.startPedCoords.x, clData.startPedCoords.y, clData.startPedCoords.z, clData.startPedCoords.w or 0.0) or nil,
        clData.cardCoords and vector3(clData.cardCoords.x, clData.cardCoords.y, clData.cardCoords.z) or nil,
        clData.grabCoords and vector3(clData.grabCoords.x, clData.grabCoords.y, clData.grabCoords.z) or nil,
        clData.cashCoords and vector4(clData.cashCoords.x, clData.cashCoords.y, clData.cashCoords.z, clData.cashCoords.w or 0.0) or nil,
        clData.doorModel,
        clData.doorCoords and vector3(clData.doorCoords.x, clData.doorCoords.y, clData.doorCoords.z) or nil
    )
end

function PublicBankHeist:SetupHeistEvents()
    self.heist:on('heistStarted', function()
        local shared = GlobalState.BankHeists[self.id]

        if not shared or not shared.cardScanned then
            self:CreateCardZone()
        end

        if not shared or not shared.cashGrabbed then
            self:CreateGrabZone()
        end
    end)

    self.heist:on('heistLocallyStarted', function()
        GAME.MissionText(i18n('bank_heists_hack_door'), 5000)
    end)

    self.heist:on('shouldRegenerate', function()
        local vaultDoor = m.GetDoor(self.doorCoords, GetHashKey(self.doorModel))

        if DoesEntityExist(vaultDoor) and Entity(vaultDoor).state.opened then
            SetEntityHeading(vaultDoor, self.doorBaseHeading)
            FreezeEntityPosition(vaultDoor, true)
            Entity(vaultDoor).state.opened = nil
        end

        self:RemoveCardZone()
        self:RemoveGrabZone()

        self.vaultCountdown = nil
    end)

    if heists.IsHeistActive(self:GetHeistId()) then
        self.heist:emit('heistStarted')
    end
end

function PublicBankHeist:CreateCardZone()
    self.cardZone = target.Circle({ coords = self.cardCoords, radius = 1.0 }, { mode = 'prompt' })

    self.cardZone:AddOption(i18n('bank_heists_use_card')):on('select', function()
        m:TriggerServerCallback('scanCard', function(err)
            if err then
                if err == 0x2 then
                    GAME.Notification(i18n("bank_heists_no_card"))
                end

                return
            end

            local willFinishAt = GetGameTimer() + (CFG.VaultOpeningDelay * 1000)

            self.vaultCountdown = true

            while self.vaultCountdown do
                local remainingSeconds = Utils.Math.Round((willFinishAt - GetGameTimer()) / 1000)
                if remainingSeconds > 0 then
                    GAME.MissionText(remainingSeconds > 1 and i18n('bank_heists_vault_wait_plural', remainingSeconds) or i18n('bank_heists_vault_wait', remainingSeconds))
                end

                Wait(0)
            end
        end, self.id)
    end)
end

function PublicBankHeist:CreateGrabZone()
    self.grabZone = target.Circle({ coords = self.grabCoords, radius = 1.5 }, { mode = 'prompt' })

    self.grabZone:AddOption(i18n('grab_the_money')):on('select', function()
        m.StartCashGrabbing(self.id)
    end)
end

function PublicBankHeist:RemoveCardZone()
    if self.cardZone then
        self.cardZone:Destroy()
        self.cardZone = nil
    end
end

function PublicBankHeist:RemoveGrabZone()
    if self.grabZone then
        self.grabZone:Destroy()
        self.grabZone = nil
    end
end

function PublicBankHeist:OpenDoor(skipAnim)
    local dict <const> = 'anim@heists@fleeca_bank@bank_vault_door'
    local modelHash = GetHashKey(self.doorModel)
    local door = m.GetDoor(self.doorCoords, modelHash)

    if not DoesEntityExist(door) then
        IO.Debug('StartDoorAnim: cannot find door')
        return
    end

    Entity(door).state.opened = true

    local baseHeading = GetEntityHeading(door)
    self.doorBaseHeading = baseHeading

    if modelHash ~= `hei_prop_heist_sec_door` then
        CreateModelSwap(self.doorCoords.x, self.doorCoords.y, self.doorCoords.z, 1.0, modelHash, `hei_prop_heist_sec_door`, true)
    end

    if not skipAnim then
        local freeAnimDict = GAME.RequestAnimDict(dict)

        local audioBank <const> = 'vault_door'
        while not RequestScriptAudioBank(audioBank, false, -1) do
            IO.Debug('Waiting for audio bank to load ...')
            Wait(0)
        end

        PlayEntityAnim(door, 'bank_vault_door_opens', dict, 4.0, false, true, false, 0.0, 8)
        ForceEntityAiAndAnimationUpdate(door)
        PlaySoundFromCoord(-1, 'vault_unlock', self.doorCoords.x, self.doorCoords.y, self.doorCoords.z, 'dlc_heist_fleeca_bank_door_sounds', false, 0, false)

        while GetEntityAnimCurrentTime(door, dict, 'bank_vault_door_opens') < 1.0 do
            Wait(0)
        end

        StopEntityAnim(door, 'bank_vault_door_opens', dict, -1000.0)
        ReleaseNamedScriptAudioBank(audioBank)
        freeAnimDict()
    end

    SetEntityHeading(door, baseHeading - 80.0)
    FreezeEntityPosition(door, true)
end

function PublicBankHeist:Destroy()
    PublicBankHeist.Super.Destroy(self)

    self:RemoveCardZone()
    self:RemoveGrabZone()

    self.heist:Destroy()
end
