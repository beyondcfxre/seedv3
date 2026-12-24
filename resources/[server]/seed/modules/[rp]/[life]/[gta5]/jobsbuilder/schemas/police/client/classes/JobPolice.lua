--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

local armoriesMod = Modules.Get('armories-gta5')

local JobPolice = m.JobPolice

function JobPolice.New(jobNode, memberData, armories, casingsAnalyzeLab, helicopterSpawn, helicopterSpawner, helicopterDeleter, bodycamTerminals)
    local self = JobPolice:Adopt(jobNode)
    self.realPolice = memberData.realPolice
    self.prisonPower = memberData.prisonPower
    self.armories = armories
    self.casingsAnalyzeLab = casingsAnalyzeLab
    self.helicopterSpawn = helicopterSpawn
    self.helicopterSpawner = helicopterSpawner
    self.helicopterDeleter = helicopterDeleter
    self.bodycamTerminals = bodycamTerminals or {}

    self:BindArmoriesAccess()
    self:Spawn()

    return self
end

function JobPolice.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)

    local armories = {}
    for i = 1, #(clData.armories or {}) do
        armories[i] = armoriesMod.PublicArmoryShop.FromClientData(clData.armories[i])
    end

    return JobPolice.New(jobNode, memberData, armories, memberData.casingsAnalyzeLab, memberData.helicopterSpawn, memberData.helicopterSpawner, memberData.helicopterDeleter, memberData.bodycamTerminals)
end

function JobPolice:IsArmoryUser()
    return self.societyId ~= nil and CPlayer.IsCharacterInSociety(self.societyId)
end

function JobPolice:SpawnHelicopterSpawnerZone()
    self.spawnerZone = m.CreateBuilderZone(self.helicopterSpawner, {
        markerType = -1,
    })

    self.spawnerZone:on('entered', function()
        if not self.helicopterSpawn then
            return
        end

        if not GAME.IsSpawnPointClear(self.helicopterSpawn.xyz, 5.0) then
            GAME.Notification(i18nU('vehicle_out'))
            return
        end

        m:EmitServer('police:spawnHelicopter', self.societyId)
    end)
end

function JobPolice:SpawnHelicopterDeleterZone()
    self.deleterZone = m.CreateBuilderZone(self.helicopterDeleter, {
        helpText = 'store_vehicle_with_control',
        markerType = 1,
        markerScale = vec3(4.0, 4.0, 1.5),
        markerOnlyInVehicle = true,
        onUse = function()
            if not CPlayer().InVehicle then
                GAME.Notification(i18n('not_in_vehicle'))
            else
                m:EmitServer('deleteSocietyVehicle', self.societyId, NetworkGetNetworkIdFromEntity(CPlayer().Vehicle))
            end
        end,
    })
end

function JobPolice:SpawnCasingsAnalyzeLabZone()
    local zone, prompt = m.CreateBuilderZone(self.casingsAnalyzeLab, {
        helpPrompt = { textLabel = 'analyze_evidences' },
    })
    self.casingsAnalyzeLabZone = zone

    prompt:on('select', function()
        s:emit('promptControlReleasedZone', m.GetCurrentJob(self.societyId), self.casingsAnalyzeLabZone, 'CasingsAnalyzeLab')
    end)
end

function JobPolice:SpawnBodycamTerminalZones()
    self.bodycamTerminalZones = {}

    for i = 1, #self.bodycamTerminals do
        local zone, prompt = m.CreateBuilderZone(self.bodycamTerminals[i], {
            helpPrompt = { textLabel = 'police_bodycam_terminal_open' }
        })

        prompt:on('select', function()
            m.OpenPoliceBodycamReplays(self.societyId)
        end)

        zone:on('exited', function()
            m.ClosePoliceBodycamReplays(self.societyId)
        end)

        self.bodycamTerminalZones[i] = zone
    end
end

function JobPolice:Spawn()
    self:SpawnBodycamTerminalZones()

    if self.helicopterSpawner then
        self:SpawnHelicopterSpawnerZone()
    end

    if self.helicopterDeleter then
        self:SpawnHelicopterDeleterZone()
    end

    if self.casingsAnalyzeLab then
        self:SpawnCasingsAnalyzeLabZone()
    end
end

function JobPolice:Destroy()
    JobPolice.Super.Destroy(self)

    if self.spawnerZone then
        self.spawnerZone:Destroy()
        self.spawnerZone = nil
    end

    if self.deleterZone then
        self.deleterZone:Destroy()
        self.deleterZone = nil
    end

    if self.casingsAnalyzeLabZone then
        self.casingsAnalyzeLabZone:Destroy()
        self.casingsAnalyzeLabZone = nil
    end

    for i = 1, #(self.bodycamTerminalZones or {}) do
        self.bodycamTerminalZones[i]:Destroy()
    end

    self.bodycamTerminalZones = nil
    m.ClosePoliceBodycamReplays(self.societyId)
end

m.JobPolice = JobPolice