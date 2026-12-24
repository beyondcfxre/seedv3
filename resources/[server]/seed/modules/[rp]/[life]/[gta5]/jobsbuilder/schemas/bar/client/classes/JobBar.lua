--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('bar')

local JobBar = m.JobBar

function JobBar.New(jobNode, barMenu, djMenu, fridge, cocktails, privateBooths, privatePoles)
    local self = JobBar:Adopt(jobNode)
    self.barMenu = barMenu
    self.djMenu = djMenu
    self.fridge = fridge
    self.cocktails = cocktails
    self.privateBooths = privateBooths or {}
    self.privatePoles = privatePoles or {}

    self:Spawn()

    return self
end

local function privateBoothsFrom(clData)
    local booths = {}

    if not s.PublicPrivateBooth then
        return booths
    end

    for i = 1, #(clData.privateBooths or {}) do
        booths[i] = s.PublicPrivateBooth.FromClientData(clData.privateBooths[i], clData.societyId)
    end

    return booths
end

local function privatePolesFrom(clData)
    local poles = {}

    if not s.PublicPrivatePole then
        return poles
    end

    for i = 1, #(clData.privatePoles or {}) do
        poles[i] = s.PublicPrivatePole.FromClientData(clData.privatePoles[i], clData.societyId)
    end

    return poles
end

function JobBar.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)
    return JobBar.New(jobNode, memberData.barMenu, memberData.djMenu, memberData.fridge, memberData.cocktails, privateBoothsFrom(clData), privatePolesFrom(clData))
end

function JobBar:SpawnBarMenuZone()
    local zone, prompt = m.CreateBuilderZone(self.barMenu, {
        helpPrompt = { textLabel = 'access_bar_menu' }
    })
    self.barMenuZone = zone

    prompt:on('select', function()
        s.OpenBarRecipesMenu(self)
    end)

    zone:on('exited', function()
        s.OnBarRecipesZoneExited(self)
    end)
end

function JobBar:SpawnDjMenuZone()
    local zone, prompt = m.CreateBuilderZone(self.djMenu, {
        helpPrompt = { textLabel = 'access_dj_menu' }
    })
    self.djMenuZone = zone

    prompt:on('select', function()
        s.OpenDjMenu(self)
    end)
end

function JobBar:SpawnFridgeZone()
    local zone, prompt = m.CreateBuilderZone(self.fridge, {
        helpPrompt = { textLabel = 'access_fridge' }
    })
    self.fridgeZone = zone

    prompt:on('select', function()
        s.OpenFridge(self)
    end)
end

function JobBar:Spawn()
    if self.barMenu then
        self:SpawnBarMenuZone()
    end

    if self.djMenu then
        self:SpawnDjMenuZone()
    end

    if self.fridge then
        self:SpawnFridgeZone()
    end
end

function JobBar:Destroy()
    JobBar.Super.Destroy(self)

    if self.barMenuZone then
        self.barMenuZone:Destroy()
        self.barMenuZone = nil
    end

    if self.djMenuZone then
        self.djMenuZone:Destroy()
        self.djMenuZone = nil
    end

    if self.fridgeZone then
        self.fridgeZone:Destroy()
        self.fridgeZone = nil
    end
end

m.JobBar = JobBar