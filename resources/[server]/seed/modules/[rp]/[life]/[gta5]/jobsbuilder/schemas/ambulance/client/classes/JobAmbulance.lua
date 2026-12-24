--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local npcsMod = Modules.Get('npcs')

m.Schema('ambulance').equipmentPoints = {}

local JobAmbulance = m.JobAmbulance

function JobAmbulance.New(jobNode, helicopterSpawn, helicopterSpawner, helicopterDeleter, equipmentPoint, healerNpc, pharmacyNpc)
    local self = JobAmbulance:Adopt(jobNode)
    self.helicopterSpawn = helicopterSpawn
    self.helicopterSpawner = helicopterSpawner
    self.helicopterDeleter = helicopterDeleter
    self.equipmentPoint = equipmentPoint
    self.healerNpc = healerNpc
    self.pharmacyNpc = pharmacyNpc

    self:Spawn()

    return self
end

function JobAmbulance.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    local healerNpc = clData.healerNpc and npcsMod.WorldNpc.FromClientData(clData.healerNpc) or nil
    local pharmacyNpc = clData.pharmacyNpc and npcsMod.WorldNpc.FromClientData(clData.pharmacyNpc) or nil

    return JobAmbulance.New(jobNode, memberData.helicopterSpawn, memberData.helicopterSpawner, memberData.helicopterDeleter, memberData.equipmentPoint, healerNpc, pharmacyNpc)
end

function JobAmbulance:SpawnHelicopterSpawnerZone()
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

        m:EmitServer('ambulance:spawnHelicopter', self.societyId)
    end)
end

function JobAmbulance:SpawnHelicopterDeleterZone()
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

local ui = Modules.Get('ui')

local EQUIPMENT_OPTIONS <const> = {
    STRETCHER = 'stretcher',
    WHEELCHAIR = 'wheelchair',
    STORE = 'store'
}

function JobAmbulance:SpawnEquipmentZone()
    local schema = m.Schema('ambulance')

    local zone, prompt = m.CreateBuilderZone(self.equipmentPoint.xyz, {
        helpPrompt = { textLabel = 'hospital_equipment' }
    })

    prompt:on('select', function()
        self.equipmentRadialOpen = ui.OpenRadial({
            { id = EQUIPMENT_OPTIONS.STRETCHER, label = i18n('take_stretcher'), icon = 'bed' },
            { id = EQUIPMENT_OPTIONS.WHEELCHAIR, label = i18n('take_wheelchair'), icon = 'accessibility' },
            { id = EQUIPMENT_OPTIONS.STORE, label = i18n('hospital_equipment_store'), icon = 'archive' }
        }, function(id)
            self.equipmentRadialOpen = false

            if id == EQUIPMENT_OPTIONS.STORE then
                schema.StoreHospitalEquipment(self.id)
            else
                schema.TakeHospitalEquipment(self.id, id == EQUIPMENT_OPTIONS.WHEELCHAIR)
            end
        end, {
            onClosed = function()
                self.equipmentRadialOpen = false
            end
        })
    end)

    zone:on('exited', function()
        if self.equipmentRadialOpen then
            ui.CloseRadial()
        end
    end)

    self.equipmentZone = zone
    schema.equipmentPoints[self.id] = self.equipmentPoint
end

function JobAmbulance:SpawnDeskNpcs()
    local schema = m.Schema('ambulance')

    if self.healerNpc then
        self.healerNpc:SetInteractions({
            {
                label = i18n('hospital_healer'),
                icon = 'stethoscope',
                onSelect = function()
                    schema.OpenHospitalHealerMenu(self)
                end
            }
        })
    end

    if self.pharmacyNpc then
        self.pharmacyNpc:SetInteractions({
            {
                label = i18n('hospital_pharmacy'),
                icon = 'pill',
                onSelect = function()
                    schema.OpenHospitalPharmacyMenu(self)
                end
            }
        })
    end
end

function JobAmbulance:Spawn()
    if self.helicopterSpawner then
        self:SpawnHelicopterSpawnerZone()
    end

    if self.helicopterDeleter then
        self:SpawnHelicopterDeleterZone()
    end

    if self.equipmentPoint then
        self:SpawnEquipmentZone()
    end

    self:SpawnDeskNpcs()
end

function JobAmbulance:Destroy()
    JobAmbulance.Super.Destroy(self)

    if self.spawnerZone then
        self.spawnerZone:Destroy()
        self.spawnerZone = nil
    end

    if self.deleterZone then
        self.deleterZone:Destroy()
        self.deleterZone = nil
    end

    if self.equipmentZone then
        self.equipmentZone:Destroy()
        self.equipmentZone = nil

        m.Schema('ambulance').equipmentPoints[self.id] = nil
    end
end

m.JobAmbulance = JobAmbulance
