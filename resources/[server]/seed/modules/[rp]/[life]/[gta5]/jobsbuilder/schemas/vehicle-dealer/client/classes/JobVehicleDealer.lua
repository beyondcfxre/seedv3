--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('vehicle-dealer')

local target = Modules.Get('target')

local JobVehicleDealer = m.JobVehicleDealer

function JobVehicleDealer.New(jobNode, salePoints, publicCatalog, vehiclePreview, vehicleExits, categories, turntables)
    local self = JobVehicleDealer:Adopt(jobNode)
    self.salePoints = salePoints or {}
    self.publicCatalog = publicCatalog
    self.vehiclePreview = vehiclePreview
    self.vehicleExits = vehicleExits or {}
    self.salePointZones = {}
    self.categories = categories
    self.turntables = turntables
    self.turntableEntities = {}
    self.turntableTargets = {}

    self:Spawn()

    return self
end

function JobVehicleDealer.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    return JobVehicleDealer.New(jobNode, memberData.salePoints, clData.publicCatalog, clData.vehiclePreview, memberData.vehicleExits, clData.categories, clData.turntables)
end

local TURNTABLE_TARGET_DISTANCE <const> = 6.0
local TURNTABLE_PROMPT_OFFSET <const> = vec3(0.0, 0.0, 1.5)

function JobVehicleDealer:Spawn()
    for i = 1, #self.salePoints do
        local zone, prompt = m.CreateBuilderZone(self.salePoints[i], {
            helpPrompt = { textLabel = 'access_veh_dealer_menu' }
        })

        prompt:on('select', function()
            s.OpenDealerMenu(self:GetSociety())
        end)

        self.salePointZones[i] = zone
    end

    if self.publicCatalog then
        local zone = target.Circle({ coords = self.publicCatalog - vec3(0.0, 0.0, 1.0), radius = 1.5 }, { mode = 'prompt' })

        local prompt = zone:AddOption(i18n('check_catalog'))

        prompt:on('select', function()
            s.OpenPublicCatalog(self.societyId)
        end)

        self.publicCatalogZone = zone
    end

    for i = 1, #self.turntables do
        local streamable <const> = s.SpawnTurntable(self.turntables[i])
        local turntableTarget <const> = target.Entity(streamable, {
            mode = 'prompt',
            distance = TURNTABLE_TARGET_DISTANCE,
            promptOffset = TURNTABLE_PROMPT_OFFSET
        })

        turntableTarget:AddOption(i18n('vehicle_dealer_turntable_choose_vehicle'), 'car')
            :ShowWhen(function()
                return s.CanManageSociety(self.societyId)
            end)
            :on('select', function()
                s.OpenTurntableMenu(self, i)
            end)

        self.turntableEntities[i] = streamable
        self.turntableTargets[i] = turntableTarget
    end
end

function JobVehicleDealer:Destroy()
    JobVehicleDealer.Super.Destroy(self)

    for i = 1, #self.salePointZones do
        self.salePointZones[i]:Destroy()
    end

    table.wipe(self.salePointZones)

    if self.publicCatalogZone then
        self.publicCatalogZone:Destroy()
        self.publicCatalogZone = nil
    end

    for i = 1, #self.turntableEntities do
        self.turntableTargets[i]:Destroy()
        self.turntableEntities[i]:Delete()
    end

    table.wipe(self.turntableTargets)
    table.wipe(self.turntableEntities)
end

function JobVehicleDealer:GetCategories()
    return self.categories or {}
end

function JobVehicleDealer:GetVehicleExits()
    return self.vehicleExits
end

function JobVehicleDealer:GetVehiclePreview()
    return self.vehiclePreview
end

m.JobVehicleDealer = JobVehicleDealer