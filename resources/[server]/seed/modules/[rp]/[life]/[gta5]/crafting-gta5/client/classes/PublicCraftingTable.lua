--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('crafting-gta5')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local propertiesMod = Modules.Get('properties-gta5')

local PublicCraftingTable = m.PublicCraftingTable

function PublicCraftingTable.New(baseNode, name, coords, societies, linkedProperty)
    local self = PublicCraftingTable:Adopt(baseNode)
    self.name = name
    self.coords = coords
    self.societies = societies or {}
    self.linkedProperty = linkedProperty
    self.zone = nil

    self:RefreshVisibility()

    return self
end

function PublicCraftingTable:ShouldBeVisible()
    if not self.linkedProperty then
        return true
    end

    return propertiesMod.currentProperty ~= nil and propertiesMod.currentProperty.data.id == self.linkedProperty
end

function PublicCraftingTable:RefreshVisibility()
    local shouldBeVisible = self:ShouldBeVisible()

    if shouldBeVisible and not self.zone then
        self:Spawn()
    elseif not shouldBeVisible and self.zone then
        self:DestroyZone()
    end
end

function PublicCraftingTable:Spawn()
    self.zone = target.Circle({ coords = self.coords, radius = CFG.TableZoneRadius }, {
        mode = 'prompt',
        hintDistance = 4.0,
        promptOffset = vec3(0.0, 0.0, 0.0)
    })

    self.zone:AddOption('Table de craft'):on('select', function()
        if CPlayer().InVehicle then
            GAME.Notification('Vous ne pouvez pas utiliser une table de craft en vehicule')
            return
        end

        local hasAccess = #self.societies == 0
        if not hasAccess then
            for i = 1, #self.societies do
                if CPlayer().IsCharacterInSociety(self.societies[i]) then
                    hasAccess = true
                    break
                end
            end
        end

        if not hasAccess then
            GAME.Notification('Vous n\'avez pas la permission d\'ouvrir cette table de craft')
            return
        end

        m:EmitServerCb('openTable', function(success)
            if success then
                m.SetActiveTable(self.id)
            end
        end, self.id)
    end)

    self.zone:on('exited', function()
        m.OnTableExited(self.id)
    end)
end

function PublicCraftingTable:DestroyZone()
    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicCraftingTable:Destroy()
    PublicCraftingTable.Super.Destroy(self)
    self:DestroyZone()
end

function PublicCraftingTable.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local coords = clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    return PublicCraftingTable.New(baseNode, clData.name, coords, clData.societies, clData.linkedProperty)
end

m.PublicCraftingTable = PublicCraftingTable