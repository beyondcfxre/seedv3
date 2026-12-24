--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('restaurant')

local worldEditorMod = Modules.Get('world-editor')

local netEventMod = Modules.Get('net-event')

local JobRestaurant = m.JobRestaurant

function JobRestaurant.New(jobNode, preset, drinkMachineCoords, trashCoords, cupCoords, steakZone, fryerZone, trayZone, fridge, offlineShop, trayDropCoords, burgerCoords)
    local self = JobRestaurant:Adopt(jobNode)
    self.preset = preset
    self.drinkMachineCoords = drinkMachineCoords
    self.trashCoords = trashCoords
    self.cupCoords = cupCoords or {}
    self.steakZone = steakZone
    self.fryerZone = fryerZone
    self.trayZone = trayZone
    self.fridge = fridge
    self.offlineShop = offlineShop
    self.trayDropCoords = trayDropCoords
    self.burgerCoords = burgerCoords

    local netEventId = ('restaurant_mapping_%s'):format(self.id)

    self.netEvent = netEventMod.NetEvent.List[netEventId]
    if not self.netEvent then
        self.netEvent = netEventMod.NetEvent(netEventId, self.drinkMachineCoords.xyz, 0, {
            fillingCups = {},
            cookingSteaks = {},
            buns = {},
            cookedFriesCount = 0,
            fridgeStock = {},
            placedMaterial = {},
            posters = {}
        }, 80.0)
    else
        self.netEvent.coords = self.drinkMachineCoords.xyz
    end

    self:Spawn()

    return self
end

function JobRestaurant.FromClientData(clData)
    local jobNode = m.WorldJob.FromClientData(clData)
    local memberData = m.WorldJob.MemberDataOf(clData)

    local cupCoords = {}
    for i = 1, #(clData.cupCoords or {}) do
        cupCoords[i] = clData.cupCoords[i] and vector3(clData.cupCoords[i].x, clData.cupCoords[i].y, clData.cupCoords[i].z) or nil
    end

    return JobRestaurant.New(
        jobNode,
        clData.preset,
        clData.drinkMachineCoords and vector4(clData.drinkMachineCoords.x, clData.drinkMachineCoords.y, clData.drinkMachineCoords.z, clData.drinkMachineCoords.w or 0.0) or nil,
        clData.trashCoords and vector4(clData.trashCoords.x, clData.trashCoords.y, clData.trashCoords.z, clData.trashCoords.w or 0.0) or nil,
        cupCoords,
        clData.steakZone and vector4(clData.steakZone.x, clData.steakZone.y, clData.steakZone.z, clData.steakZone.w or 0.0) or nil,
        clData.fryerZone and vector4(clData.fryerZone.x, clData.fryerZone.y, clData.fryerZone.z, clData.fryerZone.w or 0.0) or nil,
        memberData.trayZone and vector3(memberData.trayZone.x, memberData.trayZone.y, memberData.trayZone.z) or nil,
        memberData.fridge and vector3(memberData.fridge.x, memberData.fridge.y, memberData.fridge.z) or nil,
        clData.offlineShop and worldEditorMod.WorldObject.FromClientData(clData.offlineShop) or nil,
        memberData.trayDropCoords and vector3(memberData.trayDropCoords.x, memberData.trayDropCoords.y, memberData.trayDropCoords.z) or nil,
        memberData.burgerCoords and vector3(memberData.burgerCoords.x, memberData.burgerCoords.y, memberData.burgerCoords.z) or nil
    )
end

local ui = Modules.Get('ui')

function JobRestaurant:SpawnTrayZone()
    local zone, prompt = m.CreateBuilderZone(self.trayZone, {
        helpPrompt = { textLabel = 'get_material' },
    })
    self.trayZoneZone = zone

    prompt:on('select', function()
        self.materialRadialOpen = ui.OpenRadial({
            { id = m.MaterialTypes.TRAY, label = i18nU('tray'), icon = 'utensils' },
            { id = m.MaterialTypes.EMPTY_CUP, label = i18nU('cup'), icon = 'cup-soda' },
            { id = m.MaterialTypes.TAKE_AWAY_BAG, label = i18nU('takeout_bag'), icon = 'shopping-bag' }
        }, function(materialType)
            self.materialRadialOpen = false

            s.TakeMaterial(self.societyId, materialType)
        end, {
            onClosed = function()
                self.materialRadialOpen = false
            end
        })
    end)

    prompt:UnlockWhen(function()
        return m.currentCarriedMaterial == nil, i18n('restaurant_hands_busy')
    end)

    zone:on('exited', function()
        if self.materialRadialOpen then
            ui.CloseRadial()
        end
    end)
end

function JobRestaurant:SpawnFridgeZone()
    local zone, prompt = m.CreateBuilderZone(self.fridge, {
        helpPrompt = { textLabel = 'access_fridge' },
    })
    self.fridgeZone = zone

    prompt:on('select', function()
        s:emit('promptControlReleasedZone', m.GetCurrentJob(self.societyId), self.fridgeZone, 'Fridge')
    end)
end

function JobRestaurant:SpawnOfflineShop()
    self.offlineShop.interactions = {
        {
            icon = 'shopping-basket',
            label = i18n('open_shop'),
            onSelect = function()
                m.OpenOfflineShop(self.societyId)
            end,
            unlockWhen = function()
                return not (self.blipInfo and self.blipInfo.isOpened), i18n('restaurant_society_open')
            end
        },
        {
            icon = 'settings',
            label = i18n('configure_prices'),
            onSelect = function()
                m.OpenOfflineShopPrices(self.societyId)
            end,
            showWhen = function()
                return CPlayer.IsCharacterInSociety(self.societyId)
            end
        }
    }
end

function JobRestaurant:Spawn()
    if self.offlineShop then
        self:SpawnOfflineShop()
    end

    if self.trayZone then
        self:SpawnTrayZone()
    end

    if self.fridge then
        self:SpawnFridgeZone()
    end
end

function JobRestaurant:Destroy()
    JobRestaurant.Super.Destroy(self)

    if self.trayZoneZone then
        self.trayZoneZone:Destroy()
        self.trayZoneZone = nil
    end

    if self.fridgeZone then
        self.fridgeZone:Destroy()
        self.fridgeZone = nil
    end

    self.netEvent = nil
end

m.JobRestaurant = JobRestaurant