--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pets-shop-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local eco = Modules.Get('economy')

local EXPOSITION_PED_FOCUS_TTL <const> = 8500

local PublicPetsShopVendor = m.PublicPetsShopVendor

function PublicPetsShopVendor.New(baseNode, npc, petsToSell, blip)
    local self = PublicPetsShopVendor:Adopt(baseNode)
    self.npc = npc
    self.petsToSell = petsToSell or {}
    self.blip = blip

    self:Spawn()

    return self
end

function PublicPetsShopVendor:SpawnExpositionPed(entry, petNode)
    if not entry.coords then
        return nil
    end

    local expositionNpc = npcsMod.CreateLocalNpc(petNode.model, entry.coords.xyz, entry.coords.w, petNode.label, function(npc)
        if m.isFocusedOnExpositionPed then
            return
        end

        m.isFocusedOnExpositionPed = true

        m:Thread(function()
            while m.isFocusedOnExpositionPed do
                local petCoords = GetEntityCoords(npc.pedHandle) + vec3(0, 0, 0.70)
                DrawMarker(0, petCoords.x, petCoords.y, petCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.20, 0.20, 0.20, 245, 230, 66, 180, true)
                Wait(0)
            end
        end)

        PlaySound(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET")
        if petNode.interactingScenario then
            TaskStartScenarioInPlace(npc.pedHandle, petNode.interactingScenario, 0, true)
        end

        GAME.MissionText(("%s ~y~<b>%s</b> ~s~est disponible à la vente pour ~g~<b>%s</b>"):format(petNode.female and "Cette" or "Ce", petNode.label, eco.SLA(petNode.price, eco.AT.LIFE_COSTS, "cash", true)), EXPOSITION_PED_FOCUS_TTL)

        SetTimeout(EXPOSITION_PED_FOCUS_TTL, function()
            if petNode.idlingScenario then
                ClearPedTasks(npc.pedHandle)
                local coords = entry.coords.xyz
                SetEntityCoords(npc.pedHandle, coords.x, coords.y, coords.z)
                TaskStartScenarioInPlace(npc.pedHandle, petNode.idlingScenario, 0, false)
            end

            m.isFocusedOnExpositionPed = false
        end)
    end)

    if petNode.idlingScenario then
        expositionNpc:on('streamedIn', function(pedHandle)
            TaskStartScenarioInPlace(pedHandle, petNode.idlingScenario)
        end)
    end

    return expositionNpc
end

function PublicPetsShopVendor:SpawnPetToSell(entry)
    local manager = worldEditorMod.GetNodeManager('pets-shop-pets')
    if not manager then
        return
    end

    local petNode = manager:GetNode(entry.pet)
    if petNode then
        local expositionNpc = self:SpawnExpositionPed(entry, petNode)
        if expositionNpc then
            self.expositionNpcs[#self.expositionNpcs + 1] = expositionNpc
        end
        return
    end

    local function onPetCreated(node)
        if node.id ~= entry.pet then
            return
        end

        manager:removeListener('created', onPetCreated)
        self.pendingPetListeners[onPetCreated] = nil

        if not self.expositionNpcs then
            return
        end

        local expositionNpc = self:SpawnExpositionPed(entry, node)
        if expositionNpc then
            self.expositionNpcs[#self.expositionNpcs + 1] = expositionNpc
        end
    end

    self.pendingPetListeners[onPetCreated] = manager
    manager:on('created', onPetCreated)
end

function PublicPetsShopVendor:Spawn()
    self.npc.interactions = {
        {
            label = "Éleveur",
            onSelect = function()
                m.OpenPetShopMenu(self.npc, self.petsToSell)
            end
        }
    }

    self.expositionNpcs = {}
    self.pendingPetListeners = {}

    for i = 1, #self.petsToSell do
        self:SpawnPetToSell(self.petsToSell[i])
    end
end

function PublicPetsShopVendor:Destroy()
    PublicPetsShopVendor.Super.Destroy(self)

    for fn, manager in pairs(self.pendingPetListeners or {}) do
        manager:removeListener('created', fn)
    end

    self.pendingPetListeners = nil

    for i = 1, #(self.expositionNpcs or {}) do
        self.expositionNpcs[i]:Destroy()
    end

    self.expositionNpcs = nil
end

function PublicPetsShopVendor.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)

    local petsToSell = {}
    for i = 1, #(clData.petsToSell or {}) do
        local entry = clData.petsToSell[i]
        petsToSell[i] = {
            pet = entry.pet,
            coords = entry.coords and vector4(entry.coords.x, entry.coords.y, entry.coords.z, entry.coords.w or 0.0) or nil,
        }
    end

    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicPetsShopVendor.New(baseNode, npc, petsToSell, blip)
end
