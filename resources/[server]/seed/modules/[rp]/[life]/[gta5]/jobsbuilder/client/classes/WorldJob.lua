--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local worldEditor = Modules.Get('world-editor')

local clothesShops = Modules.Get('clothes-shops-gta5')

local WorldJob = m.WorldJob

function WorldJob.New(baseNode, societyId, blip, stocks, cloakrooms, ratingZone, blipInfo, canWash, jobName, stockInventoryId, lockerPoints)
    local self = WorldJob:Adopt(baseNode)
    self.societyId = societyId
    self.blip = blip
    self.stocks = stocks
    self.cloakrooms = cloakrooms
    self.ratingZone = ratingZone
    self.blipInfo = blipInfo
    self.canWash = canWash
    self.jobName = jobName
    self.stockInventoryId = stockInventoryId
    self.lockerPoints = lockerPoints

    self:SpawnStocks()
    self:SpawnCloakrooms()
    self.lockerZones = m.SpawnLockerZones(self.societyId, self.lockerPoints)
    self:SpawnRatingZone()
    self:ApplyBlipDetails()

    return self
end

function WorldJob:ApplyBlipDetails()
    if not self.blip or not self.blipInfo or not self.blipInfo.title then
        return
    end

    local rawBlip = self.blip.blip
    if not rawBlip then
        return
    end

    local info = self.blipInfo
    local schema = self.nodeType and m.SchemaManager:Get(self.nodeType) or nil
    local schemaLabel = schema and schema.label or i18n('company')

    local infos = {
        { type = 'header', leftText = schemaLabel, rightText = ('%s: %s'):format(i18nU('state'), info.isOpened and '~g~' .. i18nU('opened') or '~r~' .. i18nU('closed')) },
        { type = 'text', leftText = info.description }
    }

    if info.rating ~= nil then
        infos[#infos + 1] = { type = 'text', leftText = i18n('rating'), rightText = ('%s%.1f/5~s~ (%d)'):format(info.rating > 2 and '~g~' or '~r~', info.rating, info.ratingsCount) }
    end

    rawBlip:SetDetails(info.title, 'blip_infos', info.image, infos)

    rawBlip.Poi = {
        id = self.societyId,
        name = info.title,
        description = info.description,
        dict = 'blip_infos',
        tex = info.image,
        logo = info.logo,
        rating = info.rating,
        ratingsCount = info.ratingsCount,
        isOpened = info.isOpened,
        openingHours = info.openingHours
    }
end

function WorldJob:UpdateBlipValues(values)
    if not self.blipInfo then
        self.blipInfo = {}
    end

    for key, value in pairs(values) do
        self.blipInfo[key] = value
    end

    self:ApplyBlipDetails()
end

function WorldJob:SpawnRatingZone()
    if not self.ratingZone then
        return
    end

    self.ratingZone.interactions = {
        {
            icon = 'star',
            label = i18n('rate_business'),
            onSelect = function()
                m.OpenRatingPopup(self.societyId)
            end
        }
    }

    self.ratingZone:on('streamedIn', function()
        local ratingZone = self.ratingZone
        if not ratingZone or not ratingZone.streamableObject or ratingZone.streamableObject:GetHandle() == -1 then
            return
        end

        local renderTargetName <const> = 'tvscreen'

        RegisterNamedRendertarget(renderTargetName, false)
        LinkNamedRendertarget(GetHashKey(ratingZone.model))

        local renderId <const> = GetNamedRendertargetRenderId(renderTargetName)
        local freeTextureDict <const> = GAME.RequestStreamedTextureDict('society_rating')

        m:Thread(function()
            while self.ratingZone == ratingZone and ratingZone.streamableObject and ratingZone.streamableObject:GetHandle() ~= -1 do
                SetTextRenderId(renderId)
                SetScriptGfxDrawOrder(4)
                SetScriptGfxDrawBehindPausemenu(true)
                DrawSprite('society_rating', 'rating_preview', 0.5, 0.5, 1.0, 1.0, 0.0, 255, 255, 255, 255)
                SetTextRenderId(GetDefaultScriptRendertargetRenderId())
                SetScriptGfxDrawBehindPausemenu(false)

                Wait(0)
            end

            ReleaseNamedRendertarget(renderTargetName)
            freeTextureDict()
        end)
    end)
end

function WorldJob:JobAt(point)
    local society = self:GetSociety()
    if society then
        return society
    end

    if not point:IsGuest() then
        return nil
    end

    return {
        id = self.societyId,
        name = self.jobName,
        inventoryId = self.stockInventoryId,
        schema = m.SchemaManager:Get(self.nodeType),
        guest = true,
    }
end

function WorldJob:SpawnStocks()
    self.stockZones = {}

    for i = 1, #self.stocks do
        local point = self.stocks[i]

        if self:JobAt(point) then
            local zone, prompt = m.CreateBuilderZone(point.coords, {
                helpPrompt = { textLabel = 'open_stock' }
            })

            prompt:on('select', function()
                local job = self:JobAt(point)
                if not job then
                    return
                end

                if not job.guest then
                    m.CallSchemaDefinition('OpenStockMenu', job, zone, 'Stock')

                    return
                end

                zone:PauseHelp()

                m.CallSchemaDefinition('OpenStockInventory', job, zone, 'Stock', function()
                    zone:ResumeHelp()
                end)
            end)

            self.stockZones[#self.stockZones + 1] = zone

            if self:GetSociety() then
                m:Emit('stockZone', self, zone, prompt)
            end
        end
    end
end

function WorldJob:SpawnCloakrooms()
    self.cloakroomZones = {}

    if not clothesShops then
        return
    end

    for i = 1, #self.cloakrooms do
        local point = self.cloakrooms[i]

        if self:JobAt(point) then
            local zone, prompt = m.CreateBuilderZone(point.coords, {
                helpPrompt = { textLabel = 'open_cloakroom' }
            })

            prompt:on('select', function()
                local job = self:JobAt(point)
                if job then
                    m.CallSchemaDefinition('OpenCloakroomMenu', job, zone, 'Cloakroom')
                end
            end)

            self.cloakroomZones[#self.cloakroomZones + 1] = zone
        end
    end
end

function WorldJob:Destroy()
    WorldJob.Super.Destroy(self)

    for i = 1, #self.stockZones do
        self.stockZones[i]:Destroy()
    end

    self.stockZones = {}

    for i = 1, #self.cloakroomZones do
        self.cloakroomZones[i]:Destroy()
    end

    self.cloakroomZones = {}

    for i = 1, #self.lockerZones do
        self.lockerZones[i]:Destroy()
    end

    self.lockerZones = {}

    if self.blip then
        self.blip:emit('destroying')
        self.blip = nil
    end
end

function WorldJob:GetSociety()
    return CPlayer.GetCharacterSociety(self.societyId)
end

function WorldJob.MemberDataOf(clData)
    if clData.memberData and CPlayer.IsCharacterInSociety(clData.societyId) then
        return clData.memberData
    end

    return {}
end

local function accessPointsFrom(list)
    local points = {}

    for i = 1, #(list or {}) do
        points[i] = m.JobAccessPoint.FromClientData(list[i])
    end

    return points
end

function WorldJob.FromClientData(clData)
    local baseNode = worldEditor.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditor.WorldBlip.FromClientData(clData.blip) or nil
    local ratingZone = clData.ratingZone and worldEditor.WorldObject.FromClientData(clData.ratingZone) or nil
    local memberData = WorldJob.MemberDataOf(clData)

    return WorldJob.New(baseNode, clData.societyId, blip, accessPointsFrom(clData.stocks), accessPointsFrom(clData.cloakrooms), ratingZone, clData.blipInfo, memberData.canWash, clData.jobName, clData.stockInventoryId, memberData.lockerPoints or {})
end

m.WorldJob = WorldJob