--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local armoriesMod = Modules.Get('armories-gta5')

local JobSecurity = m.JobSecurity

function JobSecurity.New(jobNode, armories, helicopterSpawn, helicopterSpawner, helicopterDeleter)
    local self = JobSecurity:Adopt(jobNode)
    self.armories = armories
    self.helicopterSpawn = helicopterSpawn
    self.helicopterSpawner = helicopterSpawner
    self.helicopterDeleter = helicopterDeleter

    self:BindArmoriesAccess()
    self:Spawn()

    return self
end

function JobSecurity.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)

    local armories = {}
    for i = 1, #(clData.armories or {}) do
        armories[i] = armoriesMod.PublicArmoryShop.FromClientData(clData.armories[i])
    end

    return JobSecurity.New(jobNode, armories, memberData.helicopterSpawn, memberData.helicopterSpawner, memberData.helicopterDeleter)
end

function JobSecurity:IsArmoryUser()
    return self.societyId ~= nil and CPlayer.IsCharacterInSociety(self.societyId)
end

function JobSecurity:SpawnHelicopterSpawnerZone()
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

        m:EmitServer('security:spawnHelicopter', self.societyId)
    end)
end

function JobSecurity:SpawnHelicopterDeleterZone()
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

function JobSecurity:Spawn()
    if self.helicopterSpawner then
        self:SpawnHelicopterSpawnerZone()
    end

    if self.helicopterDeleter then
        self:SpawnHelicopterDeleterZone()
    end
end

function JobSecurity:Destroy()
    JobSecurity.Super.Destroy(self)

    if self.spawnerZone then
        self.spawnerZone:Destroy()
        self.spawnerZone = nil
    end

    if self.deleterZone then
        self.deleterZone:Destroy()
        self.deleterZone = nil
    end
end

m.JobSecurity = JobSecurity